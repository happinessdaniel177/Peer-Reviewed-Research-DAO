(define-constant ERR-UNAUTHORIZED (err u400))
(define-constant ERR-NOT-FOUND (err u401))
(define-constant ERR-ALREADY-EXISTS (err u402))
(define-constant ERR-INVALID-INPUT (err u403))
(define-constant ERR-INSUFFICIENT-FUNDS (err u404))
(define-constant ERR-MILESTONE-INCOMPLETE (err u405))

(define-data-var next-escrow-id uint u1)

(define-map escrow-contracts
  { escrow-id: uint }
  {
    paper-id: uint,
    researcher: principal,
    total-amount: uint,
    released-amount: uint,
    milestone-count: uint,
    created-height: uint,
    is-active: bool
  }
)

(define-map milestones
  { escrow-id: uint, milestone-id: uint }
  {
    description: (string-ascii 200),
    amount: uint,
    deadline: uint,
    is-completed: bool,
    completion-height: uint,
    approvals: uint,
    rejections: uint
  }
)

(define-map milestone-reviews
  { escrow-id: uint, milestone-id: uint, reviewer: principal }
  { approved: bool, review-height: uint }
)

(define-map escrow-balances
  { escrow-id: uint }
  { balance: uint }
)

(define-public (create-escrow (paper-id uint) (total-amount uint))
  (let
    (
      (escrow-id (var-get next-escrow-id))
    )
    (asserts! (> total-amount u0) ERR-INVALID-INPUT)
    (map-set escrow-contracts
      { escrow-id: escrow-id }
      {
        paper-id: paper-id,
        researcher: tx-sender,
        total-amount: total-amount,
        released-amount: u0,
        milestone-count: u0,
        created-height: stacks-block-height,
        is-active: true
      }
    )
    (map-set escrow-balances { escrow-id: escrow-id } { balance: u0 })
    (var-set next-escrow-id (+ escrow-id u1))
    (ok escrow-id)
  )
)

(define-public (fund-escrow (escrow-id uint) (amount uint))
  (let
    (
      (escrow (unwrap! (map-get? escrow-contracts { escrow-id: escrow-id }) ERR-NOT-FOUND))
      (current-balance (default-to u0 (get balance (map-get? escrow-balances { escrow-id: escrow-id }))))
    )
    (asserts! (> amount u0) ERR-INVALID-INPUT)
    (map-set escrow-balances
      { escrow-id: escrow-id }
      { balance: (+ current-balance amount) }
    )
    (ok true)
  )
)

(define-public (create-milestone (escrow-id uint) (description (string-ascii 200)) (amount uint) (deadline uint))
  (let
    (
      (escrow (unwrap! (map-get? escrow-contracts { escrow-id: escrow-id }) ERR-NOT-FOUND))
      (milestone-id (get milestone-count escrow))
    )
    (asserts! (is-eq (get researcher escrow) tx-sender) ERR-UNAUTHORIZED)
    (asserts! (get is-active escrow) ERR-UNAUTHORIZED)
    (asserts! (> amount u0) ERR-INVALID-INPUT)
    (asserts! (> deadline stacks-block-height) ERR-INVALID-INPUT)
    (map-set milestones
      { escrow-id: escrow-id, milestone-id: milestone-id }
      {
        description: description,
        amount: amount,
        deadline: deadline,
        is-completed: false,
        completion-height: u0,
        approvals: u0,
        rejections: u0
      }
    )
    (map-set escrow-contracts
      { escrow-id: escrow-id }
      (merge escrow { milestone-count: (+ milestone-id u1) })
    )
    (ok milestone-id)
  )
)

(define-public (review-milestone (escrow-id uint) (milestone-id uint) (approve bool))
  (let
    (
      (escrow (unwrap! (map-get? escrow-contracts { escrow-id: escrow-id }) ERR-NOT-FOUND))
      (milestone (unwrap! (map-get? milestones { escrow-id: escrow-id, milestone-id: milestone-id }) ERR-NOT-FOUND))
    )
    (asserts! (not (is-eq (get researcher escrow) tx-sender)) ERR-UNAUTHORIZED)
    (asserts! (not (get is-completed milestone)) ERR-ALREADY-EXISTS)
    (asserts! (is-none (map-get? milestone-reviews { escrow-id: escrow-id, milestone-id: milestone-id, reviewer: tx-sender })) ERR-ALREADY-EXISTS)
    (map-set milestone-reviews
      { escrow-id: escrow-id, milestone-id: milestone-id, reviewer: tx-sender }
      { approved: approve, review-height: stacks-block-height }
    )
    (if approve
      (map-set milestones
        { escrow-id: escrow-id, milestone-id: milestone-id }
        (merge milestone { approvals: (+ (get approvals milestone) u1) })
      )
      (map-set milestones
        { escrow-id: escrow-id, milestone-id: milestone-id }
        (merge milestone { rejections: (+ (get rejections milestone) u1) })
      )
    )
    (ok true)
  )
)

(define-public (release-milestone-funds (escrow-id uint) (milestone-id uint))
  (let
    (
      (escrow (unwrap! (map-get? escrow-contracts { escrow-id: escrow-id }) ERR-NOT-FOUND))
      (milestone (unwrap! (map-get? milestones { escrow-id: escrow-id, milestone-id: milestone-id }) ERR-NOT-FOUND))
      (escrow-balance (default-to u0 (get balance (map-get? escrow-balances { escrow-id: escrow-id }))))
      (milestone-amount (get amount milestone))
    )
    (asserts! (>= (get approvals milestone) u3) ERR-MILESTONE-INCOMPLETE)
    (asserts! (not (get is-completed milestone)) ERR-ALREADY-EXISTS)
    (asserts! (>= escrow-balance milestone-amount) ERR-INSUFFICIENT-FUNDS)
    (map-set milestones
      { escrow-id: escrow-id, milestone-id: milestone-id }
      (merge milestone { is-completed: true, completion-height: stacks-block-height })
    )
    (map-set escrow-balances
      { escrow-id: escrow-id }
      { balance: (- escrow-balance milestone-amount) }
    )
    (map-set escrow-contracts
      { escrow-id: escrow-id }
      (merge escrow { released-amount: (+ (get released-amount escrow) milestone-amount) })
    )
    (ok true)
  )
)

(define-read-only (get-escrow (escrow-id uint))
  (map-get? escrow-contracts { escrow-id: escrow-id })
)

(define-read-only (get-milestone (escrow-id uint) (milestone-id uint))
  (map-get? milestones { escrow-id: escrow-id, milestone-id: milestone-id })
)

(define-read-only (get-milestone-review (escrow-id uint) (milestone-id uint) (reviewer principal))
  (map-get? milestone-reviews { escrow-id: escrow-id, milestone-id: milestone-id, reviewer: reviewer })
)

(define-read-only (get-escrow-balance (escrow-id uint))
  (map-get? escrow-balances { escrow-id: escrow-id })
)