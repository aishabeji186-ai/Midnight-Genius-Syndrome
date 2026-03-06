;; title: morning-regret-reverter
;; version: 1.0.0
;; summary: Auto-generates apology commits for yesterday's innovations
;; description: This contract manages the aftermath of midnight coding sessions by providing
;;              apology generation, reversal mechanisms, refactoring proposals, and community
;;              voting on whether to keep or revert midnight innovations.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-status (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-already-voted (err u205))
(define-constant err-voting-closed (err u206))
(define-constant err-invalid-vote (err u207))

(define-constant apology-status-pending u1)
(define-constant apology-status-approved u2)
(define-constant apology-status-rejected u3)
(define-constant apology-status-implemented u4)

(define-constant action-revert u1)
(define-constant action-refactor u2)
(define-constant action-keep u3)

(define-constant min-votes-required u3)
(define-constant voting-period u144) ;; approximately 24 hours in blocks

;; data variables
(define-data-var apology-counter uint u0)
(define-data-var total-apologies uint u0)
(define-data-var total-reverts uint u0)
(define-data-var total-refactors uint u0)
(define-data-var contract-paused bool false)

;; data maps
(define-map apology-requests
  uint
  {
    requester: principal,
    submission-id: uint,
    reason: (string-utf8 256),
    apology-message: (string-utf8 512),
    proposed-action: uint,
    status: uint,
    request-time: uint,
    resolution-time: (optional uint),
    votes-for: uint,
    votes-against: uint,
    is-active: bool
  }
)

(define-map apology-templates
  uint
  (string-utf8 512)
)

(define-map reversal-records
  uint
  {
    apology-id: uint,
    original-submission: uint,
    reverter: principal,
    revert-time: uint,
    new-code-hash: (optional (string-ascii 64)),
    team-notified: bool,
    refactor-applied: bool
  }
)

(define-map user-apology-history
  principal
  (list 50 uint)
)

(define-map voting-records
  {apology-id: uint, voter: principal}
  {
    vote: bool,
    vote-time: uint,
    comment: (optional (string-utf8 128))
  }
)

(define-map apology-statistics
  principal
  {
    total-apologies-requested: uint,
    total-apologies-approved: uint,
    total-reverts-performed: uint,
    total-refactors-completed: uint,
    reputation-impact: int
  }
)

;; private functions
(define-private (generate-apology-message (template-id uint) (reason (string-utf8 256)))
  (default-to u"I sincerely apologize for the midnight code commit. Upon review, I recognize this needs attention."
    (map-get? apology-templates template-id)
  )
)

(define-private (calculate-reputation-impact (action uint) (votes-for uint) (votes-against uint))
  (let
    (
      (vote-ratio (if (> votes-against u0)
        (/ (* votes-for u100) (+ votes-for votes-against))
        u100
      ))
    )
    (if (is-eq action action-revert)
      (- 0 10) ;; reverting reduces reputation
      (if (is-eq action action-refactor)
        (if (>= vote-ratio u70) 5 (- 0 2)) ;; refactor with approval increases reputation
        (if (>= vote-ratio u80) 10 0) ;; keeping with strong approval increases reputation
      )
    )
  )
)

(define-private (update-apology-statistics (user principal) (action uint) (approved bool))
  (let
    (
      (current-stats (default-to
        {total-apologies-requested: u0, total-apologies-approved: u0, total-reverts-performed: u0, total-refactors-completed: u0, reputation-impact: 0}
        (map-get? apology-statistics user)
      ))
      (new-total-requested (+ (get total-apologies-requested current-stats) u1))
      (new-total-approved (if approved (+ (get total-apologies-approved current-stats) u1) (get total-apologies-approved current-stats)))
      (new-reverts (if (is-eq action action-revert) (+ (get total-reverts-performed current-stats) u1) (get total-reverts-performed current-stats)))
      (new-refactors (if (is-eq action action-refactor) (+ (get total-refactors-completed current-stats) u1) (get total-refactors-completed current-stats)))
    )
    (map-set apology-statistics user
      (merge current-stats {
        total-apologies-requested: new-total-requested,
        total-apologies-approved: new-total-approved,
        total-reverts-performed: new-reverts,
        total-refactors-completed: new-refactors
      })
    )
  )
)

(define-private (add-to-apology-history (user principal) (apology-id uint))
  (let
    (
      (current-history (default-to (list) (map-get? user-apology-history user)))
      (new-history (unwrap-panic (as-max-len? (append current-history apology-id) u50)))
    )
    (map-set user-apology-history user new-history)
  )
)

(define-private (is-voting-open (request-time uint))
  (< (- stacks-block-height request-time) voting-period)
)

;; public functions
(define-public (request-apology (submission-id uint) (reason (string-utf8 256)) (proposed-action uint))
  (let
    (
      (apology-id (+ (var-get apology-counter) u1))
      (apology-msg (generate-apology-message u1 reason))
    )
    (asserts! (not (var-get contract-paused)) (err u208))
    (asserts! (or (is-eq proposed-action action-revert) (is-eq proposed-action action-refactor) (is-eq proposed-action action-keep)) err-invalid-status)
    
    ;; Create apology request
    (map-set apology-requests apology-id
      {
        requester: tx-sender,
        submission-id: submission-id,
        reason: reason,
        apology-message: apology-msg,
        proposed-action: proposed-action,
        status: apology-status-pending,
        request-time: stacks-block-height,
        resolution-time: none,
        votes-for: u0,
        votes-against: u0,
        is-active: true
      }
    )
    
    ;; Update counters
    (var-set apology-counter apology-id)
    (var-set total-apologies (+ (var-get total-apologies) u1))
    (update-apology-statistics tx-sender proposed-action false)
    (add-to-apology-history tx-sender apology-id)
    
    (ok apology-id)
  )
)

(define-public (vote-on-apology (apology-id uint) (vote-for bool) (comment (optional (string-utf8 128))))
  (let
    (
      (apology (unwrap! (map-get? apology-requests apology-id) err-not-found))
      (vote-key {apology-id: apology-id, voter: tx-sender})
    )
    (asserts! (get is-active apology) err-voting-closed)
    (asserts! (is-voting-open (get request-time apology)) err-voting-closed)
    (asserts! (is-none (map-get? voting-records vote-key)) err-already-voted)
    (asserts! (not (is-eq tx-sender (get requester apology))) err-unauthorized)
    
    ;; Record vote
    (map-set voting-records vote-key
      {
        vote: vote-for,
        vote-time: stacks-block-height,
        comment: comment
      }
    )
    
    ;; Update vote counts
    (map-set apology-requests apology-id
      (merge apology {
        votes-for: (if vote-for (+ (get votes-for apology) u1) (get votes-for apology)),
        votes-against: (if vote-for (get votes-against apology) (+ (get votes-against apology) u1))
      })
    )
    
    (ok true)
  )
)

(define-public (finalize-apology (apology-id uint))
  (let
    (
      (apology (unwrap! (map-get? apology-requests apology-id) err-not-found))
      (votes-for (get votes-for apology))
      (votes-against (get votes-against apology))
      (total-votes (+ votes-for votes-against))
      (is-approved (and (>= total-votes min-votes-required) (> votes-for votes-against)))
    )
    (asserts! (get is-active apology) err-voting-closed)
    (asserts! (or (not (is-voting-open (get request-time apology))) (>= total-votes (* min-votes-required u2))) err-voting-closed)
    
    ;; Update apology status
    (map-set apology-requests apology-id
      (merge apology {
        status: (if is-approved apology-status-approved apology-status-rejected),
        resolution-time: (some stacks-block-height),
        is-active: false
      })
    )
    
    ;; Update statistics
    (update-apology-statistics (get requester apology) (get proposed-action apology) is-approved)
    
    ;; Update reputation impact
    (let
      (
        (current-stats (unwrap! (map-get? apology-statistics (get requester apology)) err-not-found))
        (reputation-change (calculate-reputation-impact (get proposed-action apology) votes-for votes-against))
      )
      (map-set apology-statistics (get requester apology)
        (merge current-stats {
          reputation-impact: (+ (get reputation-impact current-stats) reputation-change)
        })
      )
    )
    
    (ok is-approved)
  )
)

(define-public (implement-reversal (apology-id uint) (new-code-hash (optional (string-ascii 64))))
  (let
    (
      (apology (unwrap! (map-get? apology-requests apology-id) err-not-found))
    )
    (asserts! (is-eq (get status apology) apology-status-approved) err-invalid-status)
    (asserts! (is-eq tx-sender (get requester apology)) err-unauthorized)
    
    ;; Create reversal record
    (map-set reversal-records apology-id
      {
        apology-id: apology-id,
        original-submission: (get submission-id apology),
        reverter: tx-sender,
        revert-time: stacks-block-height,
        new-code-hash: new-code-hash,
        team-notified: true,
        refactor-applied: (is-eq (get proposed-action apology) action-refactor)
      }
    )
    
    ;; Update apology status
    (map-set apology-requests apology-id
      (merge apology {status: apology-status-implemented})
    )
    
    ;; Update global counters
    (if (is-eq (get proposed-action apology) action-revert)
      (var-set total-reverts (+ (var-get total-reverts) u1))
      (if (is-eq (get proposed-action apology) action-refactor)
        (var-set total-refactors (+ (var-get total-refactors) u1))
        true
      )
    )
    
    (ok true)
  )
)

(define-public (add-apology-template (template-id uint) (template (string-utf8 512)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set apology-templates template-id template)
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
(define-read-only (get-apology-request (apology-id uint))
  (map-get? apology-requests apology-id)
)

(define-read-only (get-reversal-record (apology-id uint))
  (map-get? reversal-records apology-id)
)

(define-read-only (get-user-apology-history (user principal))
  (map-get? user-apology-history user)
)

(define-read-only (get-apology-statistics (user principal))
  (map-get? apology-statistics user)
)

(define-read-only (get-vote (apology-id uint) (voter principal))
  (map-get? voting-records {apology-id: apology-id, voter: voter})
)

(define-read-only (get-total-apologies)
  (ok (var-get total-apologies))
)

(define-read-only (get-total-reverts)
  (ok (var-get total-reverts))
)

(define-read-only (get-total-refactors)
  (ok (var-get total-refactors))
)

(define-read-only (is-contract-paused)
  (ok (var-get contract-paused))
)

(define-read-only (get-apology-template (template-id uint))
  (map-get? apology-templates template-id)
)

