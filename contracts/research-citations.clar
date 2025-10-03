(define-constant ERR-UNAUTHORIZED (err u300))
(define-constant ERR-NOT-FOUND (err u301))
(define-constant ERR-ALREADY-EXISTS (err u302))
(define-constant ERR-SELF-CITATION (err u303))

(define-map paper-citations
  { citing-paper: uint, cited-paper: uint }
  { citation-height: uint, context: (string-ascii 200) }
)

(define-map citation-counts
  { paper-id: uint }
  { total-citations: uint, h-index: uint }
)

(define-map author-metrics
  { author: principal }
  { total-citations: uint, papers-cited: uint }
)

(define-public (register-citation (citing-paper uint) (cited-paper uint) (context (string-ascii 200)))
  (let
    (
      (cited-count (default-to { total-citations: u0, h-index: u0 } 
        (map-get? citation-counts { paper-id: cited-paper })))
      (citing-author tx-sender)
    )
    (asserts! (not (is-eq citing-paper cited-paper)) ERR-SELF-CITATION)
    (asserts! (is-none (map-get? paper-citations { citing-paper: citing-paper, cited-paper: cited-paper })) ERR-ALREADY-EXISTS)
    (map-set paper-citations
      { citing-paper: citing-paper, cited-paper: cited-paper }
      { citation-height: stacks-block-height, context: context }
    )
    (map-set citation-counts
      { paper-id: cited-paper }
      { total-citations: (+ (get total-citations cited-count) u1), h-index: (get h-index cited-count) }
    )
    (let
      (
        (author-stats (default-to { total-citations: u0, papers-cited: u0 } 
          (map-get? author-metrics { author: citing-author })))
      )
      (map-set author-metrics
        { author: citing-author }
        {
          total-citations: (+ (get total-citations author-stats) u1),
          papers-cited: (+ (get papers-cited author-stats) u1)
        }
      )
    )
    (ok true)
  )
)

(define-public (update-h-index (paper-id uint) (new-h-index uint))
  (let
    (
      (counts (unwrap! (map-get? citation-counts { paper-id: paper-id }) ERR-NOT-FOUND))
    )
    (map-set citation-counts
      { paper-id: paper-id }
      (merge counts { h-index: new-h-index })
    )
    (ok true)
  )
)

(define-read-only (get-citation (citing-paper uint) (cited-paper uint))
  (map-get? paper-citations { citing-paper: citing-paper, cited-paper: cited-paper })
)

(define-read-only (get-citation-count (paper-id uint))
  (map-get? citation-counts { paper-id: paper-id })
)

(define-read-only (get-author-metrics (author principal))
  (map-get? author-metrics { author: author })
)

(define-read-only (calculate-impact-score (paper-id uint))
  (let
    (
      (counts (default-to { total-citations: u0, h-index: u0 } 
        (map-get? citation-counts { paper-id: paper-id })))
    )
    (+ (get total-citations counts) (* (get h-index counts) u2))
  )
)
