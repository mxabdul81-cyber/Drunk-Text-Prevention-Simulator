;; Damage Control Apology Composer
;; Pre-drafts morning-after explanations for 2am messages

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-severity (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-template-exists (err u204))
(define-constant err-max-reached (err u205))

;; Severity levels
(define-constant severity-minimal u1)
(define-constant severity-mild u2)
(define-constant severity-moderate u3)
(define-constant severity-severe u4)
(define-constant severity-catastrophic u5)

;; Template types
(define-constant template-generic u0)
(define-constant template-professional u1)
(define-constant template-romantic u2)
(define-constant template-family u3)
(define-constant template-friendship u4)

;; Data Variables
(define-data-var total-apologies-created uint u0)
(define-data-var total-templates-used uint u0)
(define-data-var system-active bool true)
(define-data-var max-apologies-per-user uint u100)

;; Data Maps
(define-map apology-templates
    { template-id: uint }
    {
        template-type: uint,
        severity-level: uint,
        message-prefix: (string-ascii 100),
        created-at: uint,
        times-used: uint,
        is-active: bool
    }
)

(define-map user-apologies
    { user: principal, apology-id: uint }
    {
        template-id: uint,
        severity: uint,
        created-at: uint,
        scheduled-for: uint,
        was-sent: bool,
        recipient-type: uint
    }
)

(define-map user-apology-counters
    { user: principal }
    { count: uint }
)

(define-map template-metadata
    { template-id: uint }
    {
        success-rate: uint,
        total-uses: uint,
        avg-severity: uint,
        last-updated: uint
    }
)

(define-map user-statistics
    { user: principal }
    {
        total-apologies: uint,
        apologies-sent: uint,
        avg-severity: uint,
        last-apology-time: uint,
        worst-severity: uint
    }
)

(define-map template-counter
    { counter: (string-ascii 10) }
    { value: uint }
)

;; Private Functions

(define-private (get-next-template-id)
    (let
        (
            (current-id (default-to { value: u0 } (map-get? template-counter { counter: "templates" })))
        )
        (let
            (
                (next-id (+ (get value current-id) u1))
            )
            (map-set template-counter { counter: "templates" } { value: next-id })
            next-id
        )
    )
)

(define-private (get-user-apology-count (user principal))
    (default-to 
        { count: u0 }
        (map-get? user-apology-counters { user: user })
    )
)

(define-private (increment-apology-count (user principal))
    (let
        (
            (current-count (get count (get-user-apology-count user)))
        )
        (map-set user-apology-counters
            { user: user }
            { count: (+ current-count u1) }
        )
        (+ current-count u1)
    )
)

(define-private (validate-severity (severity uint))
    (and 
        (>= severity severity-minimal)
        (<= severity severity-catastrophic)
    )
)

(define-private (calculate-schedule-time (severity uint))
    (let
        (
            (base-delay u6)
            (severity-multiplier severity)
        )
        (+ stacks-block-height (* base-delay severity-multiplier))
    )
)

(define-private (update-user-stats (user principal) (severity uint))
    (let
        (
            (existing-stats (map-get? user-statistics { user: user }))
        )
        (match existing-stats
            stats
            (map-set user-statistics
                { user: user }
                {
                    total-apologies: (+ (get total-apologies stats) u1),
                    apologies-sent: (get apologies-sent stats),
                    avg-severity: (/ (+ (* (get avg-severity stats) (get total-apologies stats)) severity)
                                    (+ (get total-apologies stats) u1)),
                    last-apology-time: stacks-block-height,
                    worst-severity: (if (> severity (get worst-severity stats))
                                       severity
                                       (get worst-severity stats))
                }
            )
            (map-set user-statistics
                { user: user }
                {
                    total-apologies: u1,
                    apologies-sent: u0,
                    avg-severity: severity,
                    last-apology-time: stacks-block-height,
                    worst-severity: severity
                }
            )
        )
    )
)

(define-private (update-template-usage (template-id uint))
    (let
        (
            (template (map-get? apology-templates { template-id: template-id }))
        )
        (match template
            tmpl
            (begin
                (map-set apology-templates
                    { template-id: template-id }
                    (merge tmpl { times-used: (+ (get times-used tmpl) u1) })
                )
                true
            )
            false
        )
    )
)

;; Public Functions

(define-public (create-apology-template (template-type uint) (severity uint) (message-prefix (string-ascii 100)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (validate-severity severity) err-invalid-severity)
        
        (let
            (
                (template-id (get-next-template-id))
            )
            (map-set apology-templates
                { template-id: template-id }
                {
                    template-type: template-type,
                    severity-level: severity,
                    message-prefix: message-prefix,
                    created-at: stacks-block-height,
                    times-used: u0,
                    is-active: true
                }
            )
            
            (map-set template-metadata
                { template-id: template-id }
                {
                    success-rate: u0,
                    total-uses: u0,
                    avg-severity: severity,
                    last-updated: stacks-block-height
                }
            )
            
            (ok template-id)
        )
    )
)

(define-public (generate-apology (template-id uint) (severity uint) (recipient-type uint))
    (begin
        (asserts! (var-get system-active) err-unauthorized)
        (asserts! (validate-severity severity) err-invalid-severity)
        
        (let
            (
                (user tx-sender)
                (apology-id (increment-apology-count user))
                (user-count (get count (get-user-apology-count user)))
                (template (unwrap! (map-get? apology-templates { template-id: template-id }) err-not-found))
            )
            (asserts! (<= user-count (var-get max-apologies-per-user)) err-max-reached)
            (asserts! (get is-active template) err-not-found)
            
            (map-set user-apologies
                { user: user, apology-id: apology-id }
                {
                    template-id: template-id,
                    severity: severity,
                    created-at: stacks-block-height,
                    scheduled-for: (calculate-schedule-time severity),
                    was-sent: false,
                    recipient-type: recipient-type
                }
            )
            
            (update-user-stats user severity)
            (update-template-usage template-id)
            (var-set total-apologies-created (+ (var-get total-apologies-created) u1))
            
            (ok apology-id)
        )
    )
)

(define-public (mark-apology-sent (apology-id uint))
    (let
        (
            (user tx-sender)
            (apology (unwrap! (map-get? user-apologies { user: user, apology-id: apology-id }) err-not-found))
        )
        (map-set user-apologies
            { user: user, apology-id: apology-id }
            (merge apology { was-sent: true })
        )
        
        (let
            (
                (user-stats (unwrap! (map-get? user-statistics { user: user }) err-not-found))
            )
            (map-set user-statistics
                { user: user }
                (merge user-stats { apologies-sent: (+ (get apologies-sent user-stats) u1) })
            )
        )
        
        (var-set total-templates-used (+ (var-get total-templates-used) u1))
        (ok true)
    )
)

(define-public (update-template-severity (template-id uint) (new-severity uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (validate-severity new-severity) err-invalid-severity)
        
        (let
            (
                (template (unwrap! (map-get? apology-templates { template-id: template-id }) err-not-found))
            )
            (map-set apology-templates
                { template-id: template-id }
                (merge template { severity-level: new-severity })
            )
            (ok true)
        )
    )
)

(define-public (toggle-template-status (template-id uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (let
            (
                (template (unwrap! (map-get? apology-templates { template-id: template-id }) err-not-found))
            )
            (map-set apology-templates
                { template-id: template-id }
                (merge template { is-active: (not (get is-active template)) })
            )
            (ok (not (get is-active template)))
        )
    )
)

;; Read-only Functions

(define-read-only (get-apology-template (template-id uint))
    (ok (map-get? apology-templates { template-id: template-id }))
)

(define-read-only (get-user-apology (user principal) (apology-id uint))
    (ok (map-get? user-apologies { user: user, apology-id: apology-id }))
)

(define-read-only (get-user-statistics (user principal))
    (ok (map-get? user-statistics { user: user }))
)

(define-read-only (get-template-metadata (template-id uint))
    (ok (map-get? template-metadata { template-id: template-id }))
)

(define-read-only (get-system-stats)
    (ok {
        total-apologies: (var-get total-apologies-created),
        total-sent: (var-get total-templates-used),
        system-active: (var-get system-active),
        max-per-user: (var-get max-apologies-per-user)
    })
)

(define-read-only (is-apology-ready (user principal) (apology-id uint))
    (let
        (
            (apology (map-get? user-apologies { user: user, apology-id: apology-id }))
        )
        (match apology
            apo
            (ok (>= stacks-block-height (get scheduled-for apo)))
            (ok false)
        )
    )
)

(define-read-only (get-user-apology-count-info (user principal))
    (ok (get-user-apology-count user))
)

(define-read-only (calculate-embarrassment-level (severity uint) (time-passed uint))
    (ok (* severity (if (> time-passed u10) u2 u1)))
)

;; Admin Functions

(define-public (toggle-system)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set system-active (not (var-get system-active)))
        (ok (var-get system-active))
    )
)

(define-public (set-max-apologies (new-max uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set max-apologies-per-user new-max)
        (ok new-max)
    )
)

(define-public (reset-user-apologies (user principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-delete user-statistics { user: user })
        (map-delete user-apology-counters { user: user })
        (ok true)
    )
)

