;; Tequila Confidence Level Detector
;; Measures correlation between shots and terrible decisions

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-level (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-unauthorized (err u104))

;; Confidence level thresholds
(define-constant confidence-sober u100)
(define-constant confidence-tipsy u75)
(define-constant confidence-drunk u50)
(define-constant confidence-wasted u25)
(define-constant confidence-blackout u0)

;; Risk level constants
(define-constant risk-safe u0)
(define-constant risk-low u1)
(define-constant risk-medium u2)
(define-constant risk-high u3)
(define-constant risk-critical u4)

;; Data Variables
(define-data-var total-measurements uint u0)
(define-data-var total-poor-decisions uint u0)
(define-data-var system-enabled bool true)

;; Data Maps
(define-map user-confidence-scores
    { user: principal }
    {
        current-level: uint,
        last-updated: uint,
        total-recordings: uint,
        poor-decision-count: uint,
        highest-confidence: uint,
        lowest-confidence: uint
    }
)

(define-map confidence-history
    { user: principal, recording-id: uint }
    {
        confidence-level: uint,
        timestamp: uint,
        decision-made: bool,
        was-poor-decision: bool
    }
)

(define-map decision-patterns
    { user: principal, pattern-id: uint }
    {
        avg-confidence: uint,
        decision-count: uint,
        poor-decision-rate: uint,
        last-analyzed: uint
    }
)

(define-map user-recording-counters
    { user: principal }
    { count: uint }
)

;; Private Functions

(define-private (calculate-risk-from-level (confidence-level uint))
    (if (>= confidence-level confidence-tipsy)
        risk-safe
        (if (>= confidence-level confidence-drunk)
            risk-low
            (if (>= confidence-level confidence-wasted)
                risk-medium
                (if (> confidence-level confidence-blackout)
                    risk-high
                    risk-critical
                )
            )
        )
    )
)

(define-private (get-user-recording-count (user principal))
    (default-to 
        { count: u0 }
        (map-get? user-recording-counters { user: user })
    )
)

(define-private (increment-recording-count (user principal))
    (let
        (
            (current-count (get count (get-user-recording-count user)))
        )
        (map-set user-recording-counters
            { user: user }
            { count: (+ current-count u1) }
        )
        (+ current-count u1)
    )
)

(define-private (update-pattern-analysis (user principal) (new-confidence uint) (was-poor bool))
    (let
        (
            (pattern-id u0)
            (existing-pattern (map-get? decision-patterns { user: user, pattern-id: pattern-id }))
        )
        (match existing-pattern
            pattern
            (map-set decision-patterns
                { user: user, pattern-id: pattern-id }
                {
                    avg-confidence: (/ (+ (* (get avg-confidence pattern) (get decision-count pattern)) new-confidence) 
                                      (+ (get decision-count pattern) u1)),
                    decision-count: (+ (get decision-count pattern) u1),
                    poor-decision-rate: (if was-poor 
                                           (+ (get poor-decision-rate pattern) u1)
                                           (get poor-decision-rate pattern)),
                    last-analyzed: stacks-block-height
                }
            )
            (map-set decision-patterns
                { user: user, pattern-id: pattern-id }
                {
                    avg-confidence: new-confidence,
                    decision-count: u1,
                    poor-decision-rate: (if was-poor u1 u0),
                    last-analyzed: stacks-block-height
                }
            )
        )
    )
)

;; Public Functions

(define-public (record-confidence-level (confidence-level uint))
    (begin
        (asserts! (var-get system-enabled) err-unauthorized)
        (asserts! (<= confidence-level u100) err-invalid-level)
        
        (let
            (
                (user tx-sender)
                (recording-id (increment-recording-count user))
                (existing-score (map-get? user-confidence-scores { user: user }))
            )
            (map-set confidence-history
                { user: user, recording-id: recording-id }
                {
                    confidence-level: confidence-level,
                    timestamp: stacks-block-height,
                    decision-made: false,
                    was-poor-decision: false
                }
            )
            
            (match existing-score
                score
                (map-set user-confidence-scores
                    { user: user }
                    {
                        current-level: confidence-level,
                        last-updated: stacks-block-height,
                        total-recordings: (+ (get total-recordings score) u1),
                        poor-decision-count: (get poor-decision-count score),
                        highest-confidence: (if (> confidence-level (get highest-confidence score))
                                               confidence-level
                                               (get highest-confidence score)),
                        lowest-confidence: (if (< confidence-level (get lowest-confidence score))
                                              confidence-level
                                              (get lowest-confidence score))
                    }
                )
                (map-set user-confidence-scores
                    { user: user }
                    {
                        current-level: confidence-level,
                        last-updated: stacks-block-height,
                        total-recordings: u1,
                        poor-decision-count: u0,
                        highest-confidence: confidence-level,
                        lowest-confidence: confidence-level
                    }
                )
            )
            
            (var-set total-measurements (+ (var-get total-measurements) u1))
            (ok recording-id)
        )
    )
)

(define-public (mark-decision (recording-id uint) (was-poor-decision bool))
    (let
        (
            (user tx-sender)
            (history-entry (map-get? confidence-history { user: user, recording-id: recording-id }))
        )
        (asserts! (is-some history-entry) err-not-found)
        
        (let
            (
                (entry (unwrap-panic history-entry))
                (user-score (unwrap! (map-get? user-confidence-scores { user: user }) err-not-found))
            )
            (map-set confidence-history
                { user: user, recording-id: recording-id }
                (merge entry { decision-made: true, was-poor-decision: was-poor-decision })
            )
            
            (if was-poor-decision
                (begin
                    (map-set user-confidence-scores
                        { user: user }
                        (merge user-score { poor-decision-count: (+ (get poor-decision-count user-score) u1) })
                    )
                    (var-set total-poor-decisions (+ (var-get total-poor-decisions) u1))
                )
                true
            )
            
            (update-pattern-analysis user (get confidence-level entry) was-poor-decision)
            (ok true)
        )
    )
)

;; Read-only functions

(define-read-only (get-user-confidence (user principal))
    (ok (map-get? user-confidence-scores { user: user }))
)

(define-read-only (get-confidence-history (user principal) (recording-id uint))
    (ok (map-get? confidence-history { user: user, recording-id: recording-id }))
)

(define-read-only (calculate-risk-level (user principal))
    (let
        (
            (user-score (map-get? user-confidence-scores { user: user }))
        )
        (match user-score
            score
            (ok (calculate-risk-from-level (get current-level score)))
            (ok risk-safe)
        )
    )
)

(define-read-only (get-decision-pattern (user principal) (pattern-id uint))
    (ok (map-get? decision-patterns { user: user, pattern-id: pattern-id }))
)

(define-read-only (get-poor-decision-rate (user principal))
    (let
        (
            (user-score (map-get? user-confidence-scores { user: user }))
        )
        (match user-score
            score
            (if (> (get total-recordings score) u0)
                (ok (/ (* (get poor-decision-count score) u100) (get total-recordings score)))
                (ok u0)
            )
            (ok u0)
        )
    )
)

(define-read-only (get-system-stats)
    (ok {
        total-measurements: (var-get total-measurements),
        total-poor-decisions: (var-get total-poor-decisions),
        system-enabled: (var-get system-enabled)
    })
)

(define-read-only (is-safe-to-text (user principal))
    (let
        (
            (risk-result (unwrap! (calculate-risk-level user) (ok false)))
        )
        (ok (<= risk-result risk-low))
    )
)

;; Admin functions

(define-public (toggle-system)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set system-enabled (not (var-get system-enabled)))
        (ok (var-get system-enabled))
    )
)

(define-public (reset-user-stats (user principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-delete user-confidence-scores { user: user })
        (ok true)
    )
)

