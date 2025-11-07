(define-constant ERR-UNAUTHORIZED (err u500))
(define-constant ERR-NOT-FOUND (err u501))
(define-constant ERR-ALREADY-EXISTS (err u502))
(define-constant ERR-INVALID-INPUT (err u503))
(define-constant ERR-DISPUTE-CLOSED (err u504))
(define-constant ERR-ALREADY-VOTED (err u505))

(define-data-var next-dispute-id uint u1)
(define-data-var dispute-period uint u144)

(define-map disputes
  { dispute-id: uint }
  {
    disputer: principal,
    target-paper-id: uint,
    dispute-type: (string-ascii 30),
    description: (string-ascii 300),
    evidence-hash: (string-ascii 64),
    created-height: uint,
    voting-deadline: uint,
    votes-for: uint,
    votes-against: uint,
    weighted-for: uint,
    weighted-against: uint,
    status: (string-ascii 20),
    resolution: (string-ascii 200)
  }
)

(define-map dispute-votes
  { dispute-id: uint, voter: principal }
  { support: bool, reputation-weight: uint, vote-height: uint }
)

(define-map dispute-history
  { paper-id: uint }
  { total-disputes: uint, upheld-disputes: uint }
)

(define-public (raise-dispute (paper-id uint) (dispute-type (string-ascii 30)) (description (string-ascii 300)) (evidence-hash (string-ascii 64)))
  (let
    (
      (dispute-id (var-get next-dispute-id))
      (deadline (+ stacks-block-height (var-get dispute-period)))
    )
    (asserts! (> (len description) u10) ERR-INVALID-INPUT)
    (asserts! (> (len evidence-hash) u0) ERR-INVALID-INPUT)
    (map-set disputes
      { dispute-id: dispute-id }
      {
        disputer: tx-sender,
        target-paper-id: paper-id,
        dispute-type: dispute-type,
        description: description,
        evidence-hash: evidence-hash,
        created-height: stacks-block-height,
        voting-deadline: deadline,
        votes-for: u0,
        votes-against: u0,
        weighted-for: u0,
        weighted-against: u0,
        status: "open",
        resolution: ""
      }
    )
    (var-set next-dispute-id (+ dispute-id u1))
    (ok dispute-id)
  )
)

(define-public (vote-on-dispute (dispute-id uint) (support bool) (reputation uint))
  (let
    (
      (dispute (unwrap! (map-get? disputes { dispute-id: dispute-id }) ERR-NOT-FOUND))
    )
    (asserts! (< stacks-block-height (get voting-deadline dispute)) ERR-DISPUTE-CLOSED)
    (asserts! (is-eq (get status dispute) "open") ERR-DISPUTE-CLOSED)
    (asserts! (is-none (map-get? dispute-votes { dispute-id: dispute-id, voter: tx-sender })) ERR-ALREADY-VOTED)
    (map-set dispute-votes
      { dispute-id: dispute-id, voter: tx-sender }
      { support: support, reputation-weight: reputation, vote-height: stacks-block-height }
    )
    (if support
      (map-set disputes
        { dispute-id: dispute-id }
        (merge dispute {
          votes-for: (+ (get votes-for dispute) u1),
          weighted-for: (+ (get weighted-for dispute) reputation)
        })
      )
      (map-set disputes
        { dispute-id: dispute-id }
        (merge dispute {
          votes-against: (+ (get votes-against dispute) u1),
          weighted-against: (+ (get weighted-against dispute) reputation)
        })
      )
    )
    (ok true)
  )
)

(define-public (resolve-dispute (dispute-id uint) (resolution (string-ascii 200)))
  (let
    (
      (dispute (unwrap! (map-get? disputes { dispute-id: dispute-id }) ERR-NOT-FOUND))
      (paper-id (get target-paper-id dispute))
      (history (default-to { total-disputes: u0, upheld-disputes: u0 }
        (map-get? dispute-history { paper-id: paper-id })))
    )
    (asserts! (>= stacks-block-height (get voting-deadline dispute)) ERR-DISPUTE-CLOSED)
    (asserts! (is-eq (get status dispute) "open") ERR-ALREADY-EXISTS)
    (if (> (get weighted-for dispute) (get weighted-against dispute))
      (begin
        (map-set disputes
          { dispute-id: dispute-id }
          (merge dispute { status: "upheld", resolution: resolution })
        )
        (map-set dispute-history
          { paper-id: paper-id }
          {
            total-disputes: (+ (get total-disputes history) u1),
            upheld-disputes: (+ (get upheld-disputes history) u1)
          }
        )
        (ok "upheld")
      )
      (begin
        (map-set disputes
          { dispute-id: dispute-id }
          (merge dispute { status: "dismissed", resolution: resolution })
        )
        (map-set dispute-history
          { paper-id: paper-id }
          (merge history { total-disputes: (+ (get total-disputes history) u1) })
        )
        (ok "dismissed")
      )
    )
  )
)

(define-read-only (get-dispute (dispute-id uint))
  (map-get? disputes { dispute-id: dispute-id })
)

(define-read-only (get-dispute-vote (dispute-id uint) (voter principal))
  (map-get? dispute-votes { dispute-id: dispute-id, voter: voter })
)

(define-read-only (get-paper-dispute-history (paper-id uint))
  (map-get? dispute-history { paper-id: paper-id })
)

(define-read-only (get-next-dispute-id)
  (var-get next-dispute-id)
)
