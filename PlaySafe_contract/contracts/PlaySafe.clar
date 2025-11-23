;; title: PlaySafe
;; version: 1.0.0
;; summary: Tokenized toy manufacturing safety reports with oracle-based compliance verification
;; description: A smart contract that tokenizes toy manufacturing safety reports,
;;              using oracle input for on-chain compliance verification.

;; traits
;;

;; token definitions
;; NFT for safety report tokens
(define-non-fungible-token safety-report-token uint)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-report-not-found (err u102))
(define-constant err-report-already-exists (err u103))
(define-constant err-invalid-oracle (err u104))
(define-constant err-already-verified (err u105))
(define-constant err-invalid-compliance-status (err u106))
(define-constant err-report-expired (err u107))

;; Compliance status constants
(define-constant COMPLIANCE-PENDING u0)
(define-constant COMPLIANCE-PASSED u1)
(define-constant COMPLIANCE-FAILED u2)
(define-constant COMPLIANCE-UNDER-REVIEW u3)

;; data vars
(define-data-var report-id-nonce uint u0)
(define-data-var oracle-address principal contract-owner)
(define-data-var report-validity-period uint u52560) ;; ~1 year in blocks (assuming 10 min blocks)

;; data maps
;; Main safety report data
(define-map safety-reports
    uint
    {
        manufacturer: principal,
        product-name: (string-ascii 100),
        product-batch: (string-ascii 50),
        report-hash: (buff 32),
        submission-block: uint,
        compliance-status: uint,
        oracle-verified: bool,
        verification-block: uint,
        safety-score: uint,
        notes: (string-ascii 256)
    }
)

;; Authorized manufacturers
(define-map authorized-manufacturers principal bool)

;; Oracle verification records
(define-map oracle-verifications
    uint
    {
        verified-by: principal,
        verification-timestamp: uint,
        compliance-result: uint,
        verification-notes: (string-ascii 256)
    }
)

;; Manufacturer report count
(define-map manufacturer-report-count principal uint)

;; public functions

;; Register a manufacturer as authorized
(define-public (register-manufacturer (manufacturer principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-manufacturers manufacturer true))
    )
)

;; Remove manufacturer authorization
(define-public (revoke-manufacturer (manufacturer principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-manufacturers manufacturer false))
    )
)

;; Set the oracle address (owner only)
(define-public (set-oracle (new-oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set oracle-address new-oracle))
    )
)

;; Set report validity period (owner only)
(define-public (set-validity-period (new-period uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set report-validity-period new-period))
    )
)

;; Submit a new safety report (manufacturer only)
(define-public (submit-safety-report
    (product-name (string-ascii 100))
    (product-batch (string-ascii 50))
    (report-hash (buff 32))
    (notes (string-ascii 256)))
    (let
        (
            (new-report-id (+ (var-get report-id-nonce) u1))
            (manufacturer tx-sender)
            (current-count (default-to u0 (map-get? manufacturer-report-count manufacturer)))
        )
        ;; Check if manufacturer is authorized
        (asserts! (is-authorized-manufacturer manufacturer) err-not-authorized)

        ;; Create the safety report
        (map-set safety-reports new-report-id
            {
                manufacturer: manufacturer,
                product-name: product-name,
                product-batch: product-batch,
                report-hash: report-hash,
                submission-block: stacks-block-height,
                compliance-status: COMPLIANCE-PENDING,
                oracle-verified: false,
                verification-block: u0,
                safety-score: u0,
                notes: notes
            }
        )

        ;; Mint NFT token for the report
        (try! (nft-mint? safety-report-token new-report-id manufacturer))

        ;; Update counters
        (var-set report-id-nonce new-report-id)
        (map-set manufacturer-report-count manufacturer (+ current-count u1))

        (ok new-report-id)
    )
)

;; Oracle verification function - updates compliance status
(define-public (verify-compliance
    (report-id uint)
    (compliance-result uint)
    (safety-score uint)
    (verification-notes (string-ascii 256)))
    (let
        (
            (report (unwrap! (map-get? safety-reports report-id) err-report-not-found))
        )
        ;; Only oracle can verify
        (asserts! (is-eq tx-sender (var-get oracle-address)) err-invalid-oracle)

        ;; Check report hasn't been verified
        (asserts! (not (get oracle-verified report)) err-already-verified)

        ;; Validate compliance status
        (asserts! (or
            (is-eq compliance-result COMPLIANCE-PASSED)
            (is-eq compliance-result COMPLIANCE-FAILED)
            (is-eq compliance-result COMPLIANCE-UNDER-REVIEW)
        ) err-invalid-compliance-status)

        ;; Update the safety report with verification
        (map-set safety-reports report-id
            (merge report {
                compliance-status: compliance-result,
                oracle-verified: true,
                verification-block: stacks-block-height,
                safety-score: safety-score
            })
        )

        ;; Record verification details
        (map-set oracle-verifications report-id
            {
                verified-by: tx-sender,
                verification-timestamp: stacks-block-height,
                compliance-result: compliance-result,
                verification-notes: verification-notes
            }
        )

        (ok true)
    )
)

;; Transfer safety report token
(define-public (transfer-report (report-id uint) (recipient principal))
    (let
        (
            (report (unwrap! (map-get? safety-reports report-id) err-report-not-found))
        )
        ;; Verify ownership
        (asserts! (is-eq (get manufacturer report) tx-sender) err-not-authorized)

        ;; Transfer NFT
        (try! (nft-transfer? safety-report-token report-id tx-sender recipient))

        ;; Update manufacturer in report
        (map-set safety-reports report-id
            (merge report { manufacturer: recipient })
        )

        (ok true)
    )
)

;; Request re-verification (for failed or expired reports)
(define-public (request-reverification (report-id uint))
    (let
        (
            (report (unwrap! (map-get? safety-reports report-id) err-report-not-found))
        )
        ;; Only report owner can request
        (asserts! (is-eq (get manufacturer report) tx-sender) err-not-authorized)

        ;; Reset verification status
        (map-set safety-reports report-id
            (merge report {
                compliance-status: COMPLIANCE-PENDING,
                oracle-verified: false,
                verification-block: u0
            })
        )

        (ok true)
    )
)

;; read only functions

;; Get safety report details
(define-read-only (get-safety-report (report-id uint))
    (map-get? safety-reports report-id)
)

;; Get oracle verification details
(define-read-only (get-verification-details (report-id uint))
    (map-get? oracle-verifications report-id)
)

;; Check if a report is compliant
(define-read-only (is-compliant (report-id uint))
    (let
        (
            (report (map-get? safety-reports report-id))
        )
        (match report
            r (and
                (is-eq (get compliance-status r) COMPLIANCE-PASSED)
                (get oracle-verified r)
            )
            false
        )
    )
)

;; Check if a report is valid (not expired)
(define-read-only (is-report-valid (report-id uint))
    (let
        (
            (report (map-get? safety-reports report-id))
        )
        (match report
            r (< (- stacks-block-height (get verification-block r)) (var-get report-validity-period))
            false
        )
    )
)

;; Get manufacturer's report count
(define-read-only (get-manufacturer-report-count (manufacturer principal))
    (default-to u0 (map-get? manufacturer-report-count manufacturer))
)

;; Check if manufacturer is authorized
(define-read-only (is-authorized-manufacturer (manufacturer principal))
    (default-to false (map-get? authorized-manufacturers manufacturer))
)

;; Get current oracle address
(define-read-only (get-oracle-address)
    (var-get oracle-address)
)

;; Get current report nonce
(define-read-only (get-current-report-id)
    (var-get report-id-nonce)
)

;; Get report validity period
(define-read-only (get-validity-period)
    (var-get report-validity-period)
)

;; Get report owner (NFT owner)
(define-read-only (get-report-owner (report-id uint))
    (nft-get-owner? safety-report-token report-id)
)

;; Check full compliance status (compliant and valid)
(define-read-only (get-full-compliance-status (report-id uint))
    (let
        (
            (report (map-get? safety-reports report-id))
        )
        (match report
            r {
                exists: true,
                compliant: (is-eq (get compliance-status r) COMPLIANCE-PASSED),
                verified: (get oracle-verified r),
                valid: (< (- stacks-block-height (get verification-block r)) (var-get report-validity-period)),
                safety-score: (get safety-score r)
            }
            {
                exists: false,
                compliant: false,
                verified: false,
                valid: false,
                safety-score: u0
            }
        )
    )
)

;; private functions
;;
