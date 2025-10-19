
;; title: IntellectualProperty
;; version: 1.0.0
;; summary: Multi-signature wallet for IP licensing requiring licensor and licensee approval
;; description: This contract manages intellectual property licensing agreements with multi-sig approvals

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-approved (err u102))
(define-constant err-not-authorized (err u103))
(define-constant err-already-executed (err u104))
(define-constant err-insufficient-approvals (err u105))
(define-constant err-license-expired (err u106))
(define-constant err-invalid-amount (err u107))
(define-constant err-transfer-failed (err u108))

;; data vars
(define-data-var license-nonce uint u0)

;; data maps
(define-map licenses
    uint
    {
        licensor: principal,
        licensee: principal,
        ip-description: (string-ascii 256),
        license-fee: uint,
        royalty-percentage: uint,
        expiration-block: uint,
        licensor-approved: bool,
        licensee-approved: bool,
        executed: bool,
        active: bool
    }
)

(define-map license-payments
    uint
    {
        total-paid: uint,
        last-payment-block: uint
    }
)

(define-map user-licenses
    principal
    (list 100 uint)
)

;; private functions

(define-private (add-license-to-user (user principal) (license-id uint))
    (let
        (
            (current-licenses (default-to (list) (map-get? user-licenses user)))
        )
        (map-set user-licenses user (unwrap-panic (as-max-len? (append current-licenses license-id) u100)))
    )
)

;; read-only functions

(define-read-only (get-license (license-id uint))
    (map-get? licenses license-id)
)

(define-read-only (get-license-payment-info (license-id uint))
    (map-get? license-payments license-id)
)

(define-read-only (get-user-licenses (user principal))
    (default-to (list) (map-get? user-licenses user))
)

(define-read-only (get-license-nonce)
    (var-get license-nonce)
)

(define-read-only (is-license-approved (license-id uint))
    (match (map-get? licenses license-id)
        license (and (get licensor-approved license) (get licensee-approved license))
        false
    )
)

(define-read-only (is-license-active (license-id uint))
    (match (map-get? licenses license-id)
        license (and
            (get active license)
            (< block-height (get expiration-block license))
        )
        false
    )
)

;; public functions

(define-public (create-license
    (licensee principal)
    (ip-description (string-ascii 256))
    (license-fee uint)
    (royalty-percentage uint)
    (duration-blocks uint))
    (let
        (
            (license-id (var-get license-nonce))
            (expiration-block (+ block-height duration-blocks))
        )
        (asserts! (> license-fee u0) err-invalid-amount)
        (asserts! (<= royalty-percentage u100) err-invalid-amount)

        (map-set licenses license-id {
            licensor: tx-sender,
            licensee: licensee,
            ip-description: ip-description,
            license-fee: license-fee,
            royalty-percentage: royalty-percentage,
            expiration-block: expiration-block,
            licensor-approved: true,  ;; Auto-approve by creator
            licensee-approved: false,
            executed: false,
            active: false
        })

        (map-set license-payments license-id {
            total-paid: u0,
            last-payment-block: u0
        })

        (add-license-to-user tx-sender license-id)
        (add-license-to-user licensee license-id)

        (var-set license-nonce (+ license-id u1))
        (ok license-id)
    )
)

(define-public (approve-license (license-id uint))
    (let
        (
            (license (unwrap! (map-get? licenses license-id) err-not-found))
        )
        (asserts! (not (get executed license)) err-already-executed)

        ;; Check if caller is licensor
        (if (is-eq tx-sender (get licensor license))
            (begin
                (asserts! (not (get licensor-approved license)) err-already-approved)
                (map-set licenses license-id (merge license { licensor-approved: true }))
                (ok true)
            )
            ;; Check if caller is licensee
            (if (is-eq tx-sender (get licensee license))
                (begin
                    (asserts! (not (get licensee-approved license)) err-already-approved)
                    (map-set licenses license-id (merge license { licensee-approved: true }))
                    (ok true)
                )
                err-not-authorized
            )
        )
    )
)

(define-public (revoke-approval (license-id uint))
    (let
        (
            (license (unwrap! (map-get? licenses license-id) err-not-found))
        )
        (asserts! (not (get executed license)) err-already-executed)

        ;; Check if caller is licensor
        (if (is-eq tx-sender (get licensor license))
            (begin
                (map-set licenses license-id (merge license { licensor-approved: false, active: false }))
                (ok true)
            )
            ;; Check if caller is licensee
            (if (is-eq tx-sender (get licensee license))
                (begin
                    (map-set licenses license-id (merge license { licensee-approved: false, active: false }))
                    (ok true)
                )
                err-not-authorized
            )
        )
    )
)

(define-public (execute-license (license-id uint))
    (let
        (
            (license (unwrap! (map-get? licenses license-id) err-not-found))
            (payment-info (unwrap! (map-get? license-payments license-id) err-not-found))
        )
        (asserts! (get licensor-approved license) err-insufficient-approvals)
        (asserts! (get licensee-approved license) err-insufficient-approvals)
        (asserts! (not (get executed license)) err-already-executed)
        (asserts! (< block-height (get expiration-block license)) err-license-expired)

        ;; Transfer license fee from licensee to licensor
        (unwrap! (stx-transfer? (get license-fee license) tx-sender (get licensor license)) err-transfer-failed)

        ;; Update license status
        (map-set licenses license-id (merge license {
            executed: true,
            active: true
        }))

        ;; Update payment info
        (map-set license-payments license-id {
            total-paid: (get license-fee license),
            last-payment-block: block-height
        })

        (ok true)
    )
)

(define-public (pay-royalty (license-id uint) (amount uint))
    (let
        (
            (license (unwrap! (map-get? licenses license-id) err-not-found))
            (payment-info (unwrap! (map-get? license-payments license-id) err-not-found))
        )
        (asserts! (get active license) err-not-authorized)
        (asserts! (get executed license) err-not-authorized)
        (asserts! (< block-height (get expiration-block license)) err-license-expired)
        (asserts! (> amount u0) err-invalid-amount)

        ;; Transfer royalty from licensee to licensor
        (unwrap! (stx-transfer? amount tx-sender (get licensor license)) err-transfer-failed)

        ;; Update payment info
        (map-set license-payments license-id {
            total-paid: (+ (get total-paid payment-info) amount),
            last-payment-block: block-height
        })

        (ok true)
    )
)

(define-public (deactivate-license (license-id uint))
    (let
        (
            (license (unwrap! (map-get? licenses license-id) err-not-found))
        )
        ;; Only licensor can deactivate
        (asserts! (is-eq tx-sender (get licensor license)) err-not-authorized)

        (map-set licenses license-id (merge license { active: false }))
        (ok true)
    )
)

(define-public (extend-license (license-id uint) (additional-blocks uint))
    (let
        (
            (license (unwrap! (map-get? licenses license-id) err-not-found))
        )
        ;; Only licensor can extend
        (asserts! (is-eq tx-sender (get licensor license)) err-not-authorized)
        (asserts! (get active license) err-not-authorized)

        (map-set licenses license-id (merge license {
            expiration-block: (+ (get expiration-block license) additional-blocks)
        }))
        (ok true)
    )
)
