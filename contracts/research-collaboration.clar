(define-constant ERR-UNAUTHORIZED (err u200))
(define-constant ERR-NOT-FOUND (err u201))
(define-constant ERR-ALREADY-EXISTS (err u202))
(define-constant ERR-INVALID-INPUT (err u203))
(define-constant ERR-MIN-REPUTATION (err u204))

(define-data-var next-request-id uint u1)

(define-map researcher-profiles
  { researcher: principal }
  {
    expertise: (string-ascii 100),
    bio: (string-ascii 200),
    availability: bool,
    min-reputation: uint,
    collaboration-count: uint
  }
)

(define-map collaboration-requests
  { request-id: uint }
  {
    requester: principal,
    title: (string-ascii 80),
    description: (string-ascii 300),
    expertise-needed: (string-ascii 100),
    created-height: uint,
    is-active: bool
  }
)

(define-map collaboration-matches
  { request-id: uint, collaborator: principal }
  { matched-height: uint, status: (string-ascii 20) }
)

(define-public (create-profile (expertise (string-ascii 100)) (bio (string-ascii 200)) (min-reputation uint))
  (begin
    (asserts! (> (len expertise) u0) ERR-INVALID-INPUT)
    (asserts! (> (len bio) u0) ERR-INVALID-INPUT)
    (map-set researcher-profiles
      { researcher: tx-sender }
      {
        expertise: expertise,
        bio: bio,
        availability: true,
        min-reputation: min-reputation,
        collaboration-count: u0
      }
    )
    (ok true)
  )
)

(define-public (update-availability (available bool))
  (let
    (
      (profile (unwrap! (map-get? researcher-profiles { researcher: tx-sender }) ERR-NOT-FOUND))
    )
    (map-set researcher-profiles
      { researcher: tx-sender }
      (merge profile { availability: available })
    )
    (ok true)
  )
)

(define-public (create-collaboration-request (title (string-ascii 80)) (description (string-ascii 300)) (expertise-needed (string-ascii 100)))
  (let
    (
      (request-id (var-get next-request-id))
    )
    (asserts! (> (len title) u0) ERR-INVALID-INPUT)
    (asserts! (> (len description) u0) ERR-INVALID-INPUT)
    (asserts! (> (len expertise-needed) u0) ERR-INVALID-INPUT)
    (map-set collaboration-requests
      { request-id: request-id }
      {
        requester: tx-sender,
        title: title,
        description: description,
        expertise-needed: expertise-needed,
        created-height: stacks-block-height,
        is-active: true
      }
    )
    (var-set next-request-id (+ request-id u1))
    (ok request-id)
  )
)

(define-public (express-interest (request-id uint))
  (let
    (
      (request (unwrap! (map-get? collaboration-requests { request-id: request-id }) ERR-NOT-FOUND))
      (profile (unwrap! (map-get? researcher-profiles { researcher: tx-sender }) ERR-NOT-FOUND))
    )
    (asserts! (get is-active request) ERR-NOT-FOUND)
    (asserts! (not (is-eq (get requester request) tx-sender)) ERR-UNAUTHORIZED)
    (asserts! (get availability profile) ERR-UNAUTHORIZED)
    (asserts! (is-none (map-get? collaboration-matches { request-id: request-id, collaborator: tx-sender })) ERR-ALREADY-EXISTS)
    (map-set collaboration-matches
      { request-id: request-id, collaborator: tx-sender }
      { matched-height: stacks-block-height, status: "interested" }
    )
    (ok true)
  )
)

(define-public (close-request (request-id uint))
  (let
    (
      (request (unwrap! (map-get? collaboration-requests { request-id: request-id }) ERR-NOT-FOUND))
    )
    (asserts! (is-eq (get requester request) tx-sender) ERR-UNAUTHORIZED)
    (map-set collaboration-requests
      { request-id: request-id }
      (merge request { is-active: false })
    )
    (ok true)
  )
)

(define-read-only (get-profile (researcher principal))
  (map-get? researcher-profiles { researcher: researcher })
)

(define-read-only (get-collaboration-request (request-id uint))
  (map-get? collaboration-requests { request-id: request-id })
)

(define-read-only (get-match (request-id uint) (collaborator principal))
  (map-get? collaboration-matches { request-id: request-id, collaborator: collaborator })
)

(define-read-only (get-next-request-id)
  (var-get next-request-id)
)
