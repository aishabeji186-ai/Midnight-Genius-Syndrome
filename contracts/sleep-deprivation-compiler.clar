;; title: sleep-deprivation-compiler
;; version: 1.0.0
;; summary: Accepts caffeinated code submissions and converts them into tracked technical debt
;; description: This contract manages late-night coding submissions, tracking caffeine levels,
;;              confidence scores, and technical debt accumulation. It provides a reputation
;;              system for developers and quality assessment mechanisms.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-caffeine (err u103))
(define-constant err-invalid-confidence (err u104))
(define-constant err-invalid-quality (err u105))
(define-constant err-unauthorized (err u106))

(define-constant max-caffeine-level u2000) ;; maximum mg of caffeine
(define-constant min-caffeine-level u0)
(define-constant max-confidence u100)
(define-constant midnight-start u22) ;; 10 PM in 24hr format
(define-constant midnight-end u6) ;; 6 AM in 24hr format

;; data variables
(define-data-var submission-counter uint u0)
(define-data-var total-technical-debt uint u0)
(define-data-var contract-paused bool false)

;; data maps
(define-map submissions
  uint
  {
    developer: principal,
    code-hash: (string-ascii 64),
    caffeine-level: uint,
    confidence-level: uint,
    submission-time: uint,
    block-height: uint,
    technical-debt-score: uint,
    quality-rating: (optional uint),
    is-reviewed: bool,
    is-reverted: bool
  }
)

(define-map developer-stats
  principal
  {
    total-submissions: uint,
    total-caffeine: uint,
    avg-confidence: uint,
    reputation-score: uint,
    successful-submissions: uint,
    reverted-submissions: uint,
    total-debt-generated: uint
  }
)

(define-map submission-history
  principal
  (list 100 uint)
)

(define-map quality-assessments
  uint
  {
    reviewer: principal,
    quality-score: uint,
    review-time: uint,
    comments: (string-utf8 256)
  }
)

;; private functions
(define-private (is-midnight-hour (hour uint))
  (or (>= hour midnight-start) (<= hour midnight-end))
)

(define-private (calculate-technical-debt (caffeine uint) (confidence uint))
  (let
    (
      (caffeine-factor (/ (* caffeine u100) max-caffeine-level))
      (confidence-penalty (- u100 confidence))
      (base-debt (+ caffeine-factor confidence-penalty))
    )
    (if (> caffeine u1000)
      (* base-debt u2) ;; double debt for excessive caffeine
      base-debt
    )
  )
)

(define-private (update-developer-stats-on-submission (developer principal) (caffeine uint) (confidence uint) (debt uint))
  (let
    (
      (current-stats (default-to
        {total-submissions: u0, total-caffeine: u0, avg-confidence: u0, reputation-score: u100, successful-submissions: u0, reverted-submissions: u0, total-debt-generated: u0}
        (map-get? developer-stats developer)
      ))
      (new-total-submissions (+ (get total-submissions current-stats) u1))
      (new-total-caffeine (+ (get total-caffeine current-stats) caffeine))
      (new-avg-confidence (/ (+ (* (get avg-confidence current-stats) (get total-submissions current-stats)) confidence) new-total-submissions))
      (new-total-debt (+ (get total-debt-generated current-stats) debt))
    )
    (map-set developer-stats developer
      (merge current-stats {
        total-submissions: new-total-submissions,
        total-caffeine: new-total-caffeine,
        avg-confidence: new-avg-confidence,
        total-debt-generated: new-total-debt
      })
    )
  )
)

(define-private (add-to-submission-history (developer principal) (submission-id uint))
  (let
    (
      (current-history (default-to (list) (map-get? submission-history developer)))
      (new-history (unwrap-panic (as-max-len? (append current-history submission-id) u100)))
    )
    (map-set submission-history developer new-history)
  )
)

;; public functions
(define-public (submit-code (code-hash (string-ascii 64)) (caffeine-level uint) (confidence-level uint))
  (let
    (
      (submission-id (+ (var-get submission-counter) u1))
      (debt-score (calculate-technical-debt caffeine-level confidence-level))
    )
    (asserts! (not (var-get contract-paused)) (err u107))
    (asserts! (and (>= caffeine-level min-caffeine-level) (<= caffeine-level max-caffeine-level)) err-invalid-caffeine)
    (asserts! (<= confidence-level max-confidence) err-invalid-confidence)
    
    ;; Store submission
    (map-set submissions submission-id
      {
        developer: tx-sender,
        code-hash: code-hash,
        caffeine-level: caffeine-level,
        confidence-level: confidence-level,
        submission-time: stacks-block-height,
        block-height: stacks-block-height,
        technical-debt-score: debt-score,
        quality-rating: none,
        is-reviewed: false,
        is-reverted: false
      }
    )
    
    ;; Update counters and stats
    (var-set submission-counter submission-id)
    (var-set total-technical-debt (+ (var-get total-technical-debt) debt-score))
    (update-developer-stats-on-submission tx-sender caffeine-level confidence-level debt-score)
    (add-to-submission-history tx-sender submission-id)
    
    (ok submission-id)
  )
)

(define-public (assess-quality (submission-id uint) (quality-score uint) (comments (string-utf8 256)))
  (let
    (
      (submission (unwrap! (map-get? submissions submission-id) err-not-found))
      (developer (get developer submission))
    )
    (asserts! (<= quality-score u100) err-invalid-quality)
    
    ;; Record quality assessment
    (map-set quality-assessments submission-id
      {
        reviewer: tx-sender,
        quality-score: quality-score,
        review-time: stacks-block-height,
        comments: comments
      }
    )
    
    ;; Update submission with quality rating
    (map-set submissions submission-id
      (merge submission {
        quality-rating: (some quality-score),
        is-reviewed: true
      })
    )
    
    ;; Update developer reputation based on quality
    (let
      (
        (current-stats (unwrap! (map-get? developer-stats developer) err-not-found))
        (reputation-adjustment (if (>= quality-score u70) u5 u0))
        (reputation-penalty (if (< quality-score u40) u10 u0))
        (new-reputation (if (> reputation-adjustment u0)
          (+ (get reputation-score current-stats) reputation-adjustment)
          (if (> (get reputation-score current-stats) reputation-penalty)
            (- (get reputation-score current-stats) reputation-penalty)
            u0
          )
        ))
        (successful-count (if (>= quality-score u70)
          (+ (get successful-submissions current-stats) u1)
          (get successful-submissions current-stats)
        ))
      )
      (map-set developer-stats developer
        (merge current-stats {
          reputation-score: new-reputation,
          successful-submissions: successful-count
        })
      )
    )
    
    (ok true)
  )
)

(define-public (mark-as-reverted (submission-id uint))
  (let
    (
      (submission (unwrap! (map-get? submissions submission-id) err-not-found))
      (developer (get developer submission))
    )
    (asserts! (or (is-eq tx-sender developer) (is-eq tx-sender contract-owner)) err-unauthorized)
    
    ;; Update submission status
    (map-set submissions submission-id
      (merge submission {is-reverted: true})
    )
    
    ;; Update developer stats
    (let
      (
        (current-stats (unwrap! (map-get? developer-stats developer) err-not-found))
        (new-reverted-count (+ (get reverted-submissions current-stats) u1))
      )
      (map-set developer-stats developer
        (merge current-stats {
          reverted-submissions: new-reverted-count
        })
      )
    )
    
    (ok true)
  )
)

(define-public (toggle-pause)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused (not (var-get contract-paused)))
    (ok (var-get contract-paused))
  )
)

;; read-only functions
(define-read-only (get-submission (submission-id uint))
  (map-get? submissions submission-id)
)

(define-read-only (get-developer-stats (developer principal))
  (map-get? developer-stats developer)
)

(define-read-only (get-submission-history (developer principal))
  (map-get? submission-history developer)
)

(define-read-only (get-quality-assessment (submission-id uint))
  (map-get? quality-assessments submission-id)
)

(define-read-only (get-total-submissions)
  (ok (var-get submission-counter))
)

(define-read-only (get-total-technical-debt)
  (ok (var-get total-technical-debt))
)

(define-read-only (is-contract-paused)
  (ok (var-get contract-paused))
)

(define-read-only (get-developer-reputation (developer principal))
  (ok (get reputation-score (default-to
    {total-submissions: u0, total-caffeine: u0, avg-confidence: u0, reputation-score: u100, successful-submissions: u0, reverted-submissions: u0, total-debt-generated: u0}
    (map-get? developer-stats developer)
  )))
)

