(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-INSUFFICIENT-BALANCE (err u104))
(define-constant ERR-ALREADY-REVIEWED (err u105))
(define-constant ERR-CANNOT-REVIEW-OWN (err u106))
(define-constant ERR-VOTING-CLOSED (err u107))

(define-data-var next-paper-id uint u1)
(define-data-var total-supply uint u1000000)
(define-data-var dao-treasury uint u100000)

(define-map papers
  { paper-id: uint }
  {
    author: principal,
    title: (string-ascii 100),
    content-hash: (string-ascii 64),
    submission-height: uint,
    funding-requested: uint,
    votes-for: uint,
    votes-against: uint,
    review-deadline: uint,
    status: (string-ascii 20)
  }
)

(define-map reviews
  { paper-id: uint, reviewer: principal }
  {
    score: uint,
    feedback: (string-ascii 500),
    review-height: uint
  }
)

(define-map balances
  { owner: principal }
  { balance: uint }
)

(define-map votes
  { paper-id: uint, voter: principal }
  { vote: bool, amount: uint }
)

(define-map reviewer-reputation
  { reviewer: principal }
  { reputation: uint, reviews-count: uint }
)

(define-private (get-balance (account principal))
  (default-to u0 (get balance (map-get? balances { owner: account })))
)

(define-private (set-balance (account principal) (amount uint))
  (map-set balances { owner: account } { balance: amount })
)

(define-public (submit-paper (title (string-ascii 100)) (content-hash (string-ascii 64)) (funding-requested uint))
  (let
    (
      (paper-id (var-get next-paper-id))
      (deadline (+ stacks-block-height u1008))
    )
    (asserts! (> funding-requested u0) ERR-INVALID-AMOUNT)
    (asserts! (<= funding-requested (var-get dao-treasury)) ERR-INSUFFICIENT-BALANCE)
    (map-set papers
      { paper-id: paper-id }
      {
        author: tx-sender,
        title: title,
        content-hash: content-hash,
        submission-height: stacks-block-height,
        funding-requested: funding-requested,
        votes-for: u0,
        votes-against: u0,
        review-deadline: deadline,
        status: "submitted"
      }
    )
    (var-set next-paper-id (+ paper-id u1))
    (ok paper-id)
  )
)

(define-public (review-paper (paper-id uint) (score uint) (feedback (string-ascii 500)))
  (let
    (
      (paper (unwrap! (map-get? papers { paper-id: paper-id }) ERR-NOT-FOUND))
      (reviewer-rep (default-to { reputation: u0, reviews-count: u0 } 
        (map-get? reviewer-reputation { reviewer: tx-sender })))
    )
    (asserts! (not (is-eq (get author paper) tx-sender)) ERR-CANNOT-REVIEW-OWN)
    (asserts! (is-none (map-get? reviews { paper-id: paper-id, reviewer: tx-sender })) ERR-ALREADY-REVIEWED)
    (asserts! (< stacks-block-height (get review-deadline paper)) ERR-VOTING-CLOSED)
    (asserts! (and (>= score u1) (<= score u10)) ERR-INVALID-AMOUNT)
    (map-set reviews
      { paper-id: paper-id, reviewer: tx-sender }
      {
        score: score,
        feedback: feedback,
        review-height: stacks-block-height
      }
    )
    (map-set reviewer-reputation
      { reviewer: tx-sender }
      {
        reputation: (+ (get reputation reviewer-rep) u10),
        reviews-count: (+ (get reviews-count reviewer-rep) u1)
      }
    )
    (set-balance tx-sender (+ (get-balance tx-sender) u100))
    (ok true)
  )
)

(define-public (vote-paper (paper-id uint) (vote-for bool) (amount uint))
  (let
    (
      (paper (unwrap! (map-get? papers { paper-id: paper-id }) ERR-NOT-FOUND))
      (voter-balance (get-balance tx-sender))
    )
    (asserts! (>= voter-balance amount) ERR-INSUFFICIENT-BALANCE)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (< stacks-block-height (get review-deadline paper)) ERR-VOTING-CLOSED)
    (asserts! (is-none (map-get? votes { paper-id: paper-id, voter: tx-sender })) ERR-ALREADY-EXISTS)
    (map-set votes
      { paper-id: paper-id, voter: tx-sender }
      { vote: vote-for, amount: amount }
    )
    (if vote-for
      (map-set papers
        { paper-id: paper-id }
        (merge paper { votes-for: (+ (get votes-for paper) amount) })
      )
      (map-set papers
        { paper-id: paper-id }
        (merge paper { votes-against: (+ (get votes-against paper) amount) })
      )
    )
    (set-balance tx-sender (- voter-balance amount))
    (ok true)
  )
)

(define-public (finalize-paper (paper-id uint))
  (let
    (
      (paper (unwrap! (map-get? papers { paper-id: paper-id }) ERR-NOT-FOUND))
      (total-votes (+ (get votes-for paper) (get votes-against paper)))
      (approval-threshold (/ total-votes u2))
    )
    (asserts! (>= stacks-block-height (get review-deadline paper)) ERR-VOTING-CLOSED)
    (asserts! (is-eq (get status paper) "submitted") ERR-ALREADY-EXISTS)
    (if (> (get votes-for paper) approval-threshold)
      (begin
        (map-set papers
          { paper-id: paper-id }
          (merge paper { status: "approved" })
        )
        (set-balance (get author paper) 
          (+ (get-balance (get author paper)) (get funding-requested paper)))
        (var-set dao-treasury (- (var-get dao-treasury) (get funding-requested paper)))
        (ok "approved")
      )
      (begin
        (map-set papers
          { paper-id: paper-id }
          (merge paper { status: "rejected" })
        )
        (ok "rejected")
      )
    )
  )
)

(define-public (mint-tokens (recipient principal) (amount uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (set-balance recipient (+ (get-balance recipient) amount))
    (var-set total-supply (+ (var-get total-supply) amount))
    (ok true)
  )
)

(define-read-only (get-paper (paper-id uint))
  (map-get? papers { paper-id: paper-id })
)

(define-read-only (get-review (paper-id uint) (reviewer principal))
  (map-get? reviews { paper-id: paper-id, reviewer: reviewer })
)

(define-read-only (get-balance-of (account principal))
  (get-balance account)
)

(define-read-only (get-reputation (reviewer principal))
  (map-get? reviewer-reputation { reviewer: reviewer })
)

(define-read-only (get-vote (paper-id uint) (voter principal))
  (map-get? votes { paper-id: paper-id, voter: voter })
)

(define-read-only (get-total-supply)
  (var-get total-supply)
)

(define-read-only (get-dao-treasury)
  (var-get dao-treasury)
)

(define-read-only (get-next-paper-id)
  (var-get next-paper-id)
)

(set-balance CONTRACT-OWNER u50000)
