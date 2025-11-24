;; title: PatentAsset
;; version: 1.0.0
;; summary: An escrow system for tokenized intellectual property (IP) transactions
;; description: This contract enables secure IP rights transfers by linking them to escrow-held funds.
;;              Buyers deposit funds into escrow, sellers transfer IP rights, and funds are released upon confirmation.

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_ESCROW_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_STATUS (err u103))
(define-constant ERR_INSUFFICIENT_FUNDS (err u104))
(define-constant ERR_TRANSFER_FAILED (err u105))
(define-constant ERR_NOT_BUYER (err u106))
(define-constant ERR_NOT_SELLER (err u107))
(define-constant ERR_INVALID_AMOUNT (err u108))

;; Escrow status types
(define-constant STATUS_PENDING u0)
(define-constant STATUS_IP_TRANSFERRED u1)
(define-constant STATUS_COMPLETED u2)
(define-constant STATUS_DISPUTED u3)
(define-constant STATUS_CANCELLED u4)

;; data vars
(define-data-var next-escrow-id uint u1)

;; data maps
;; Map to store IP asset metadata
(define-map ip-assets
    { asset-id: uint }
    {
        name: (string-ascii 100),
        patent-number: (string-ascii 50),
        owner: principal,
        description: (string-utf8 500),
        registered-at: uint
    }
)

;; Map to store escrow transactions
(define-map escrows
    { escrow-id: uint }
    {
        asset-id: uint,
        buyer: principal,
        seller: principal,
        amount: uint,
        status: uint,
        created-at: uint,
        updated-at: uint
    }
)

;; Map to track IP asset escrow relationship
(define-map asset-escrow-link
    { asset-id: uint }
    { escrow-id: uint }
)

;; Map to track user's active escrows
(define-map user-escrows
    { user: principal, escrow-id: uint }
    { active: bool }
)

;; private functions

;; Get current block height as timestamp
(define-private (get-block-time)
    stacks-block-height
)

;; public functions

;; Register a new IP asset
(define-public (register-ip-asset
    (asset-id uint)
    (name (string-ascii 100))
    (patent-number (string-ascii 50))
    (description (string-utf8 500)))
    (let
        ((existing-asset (map-get? ip-assets { asset-id: asset-id })))
        (asserts! (is-none existing-asset) ERR_ALREADY_EXISTS)
        (ok (map-set ip-assets
            { asset-id: asset-id }
            {
                name: name,
                patent-number: patent-number,
                owner: tx-sender,
                description: description,
                registered-at: (get-block-time)
            }
        ))
    )
)

;; Create an escrow for IP transfer
(define-public (create-escrow
    (asset-id uint)
    (seller principal)
    (amount uint))
    (let
        (
            (escrow-id (var-get next-escrow-id))
            (asset (unwrap! (map-get? ip-assets { asset-id: asset-id }) ERR_ESCROW_NOT_FOUND))
        )
        ;; Validate amount
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        ;; Verify seller owns the asset
        (asserts! (is-eq (get owner asset) seller) ERR_NOT_AUTHORIZED)
        ;; Transfer funds from buyer to contract
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        ;; Create escrow record
        (map-set escrows
            { escrow-id: escrow-id }
            {
                asset-id: asset-id,
                buyer: tx-sender,
                seller: seller,
                amount: amount,
                status: STATUS_PENDING,
                created-at: (get-block-time),
                updated-at: (get-block-time)
            }
        )
        ;; Link asset to escrow
        (map-set asset-escrow-link
            { asset-id: asset-id }
            { escrow-id: escrow-id }
        )
        ;; Track user escrows
        (map-set user-escrows { user: tx-sender, escrow-id: escrow-id } { active: true })
        (map-set user-escrows { user: seller, escrow-id: escrow-id } { active: true })
        ;; Increment escrow ID
        (var-set next-escrow-id (+ escrow-id u1))
        (ok escrow-id)
    )
)

;; Seller confirms IP transfer (changes ownership)
(define-public (confirm-ip-transfer (escrow-id uint))
    (let
        (
            (escrow (unwrap! (map-get? escrows { escrow-id: escrow-id }) ERR_ESCROW_NOT_FOUND))
            (asset (unwrap! (map-get? ip-assets { asset-id: (get asset-id escrow) }) ERR_ESCROW_NOT_FOUND))
        )
        ;; Only seller can confirm transfer
        (asserts! (is-eq tx-sender (get seller escrow)) ERR_NOT_SELLER)
        ;; Must be in pending status
        (asserts! (is-eq (get status escrow) STATUS_PENDING) ERR_INVALID_STATUS)
        ;; Transfer IP ownership
        (map-set ip-assets
            { asset-id: (get asset-id escrow) }
            (merge asset { owner: (get buyer escrow) })
        )
        ;; Update escrow status
        (map-set escrows
            { escrow-id: escrow-id }
            (merge escrow {
                status: STATUS_IP_TRANSFERRED,
                updated-at: (get-block-time)
            })
        )
        (ok true)
    )
)

;; Buyer confirms receipt and releases funds
(define-public (release-funds (escrow-id uint))
    (let
        (
            (escrow (unwrap! (map-get? escrows { escrow-id: escrow-id }) ERR_ESCROW_NOT_FOUND))
        )
        ;; Only buyer can release funds
        (asserts! (is-eq tx-sender (get buyer escrow)) ERR_NOT_BUYER)
        ;; IP must be transferred
        (asserts! (is-eq (get status escrow) STATUS_IP_TRANSFERRED) ERR_INVALID_STATUS)
        ;; Transfer funds from contract to seller
        (try! (as-contract (stx-transfer? (get amount escrow) tx-sender (get seller escrow))))
        ;; Update escrow status to completed
        (map-set escrows
            { escrow-id: escrow-id }
            (merge escrow {
                status: STATUS_COMPLETED,
                updated-at: (get-block-time)
            })
        )
        ;; Deactivate user escrows
        (map-set user-escrows { user: (get buyer escrow), escrow-id: escrow-id } { active: false })
        (map-set user-escrows { user: (get seller escrow), escrow-id: escrow-id } { active: false })
        (ok true)
    )
)

;; Buyer can dispute the transaction
(define-public (dispute-escrow (escrow-id uint))
    (let
        (
            (escrow (unwrap! (map-get? escrows { escrow-id: escrow-id }) ERR_ESCROW_NOT_FOUND))
        )
        ;; Only buyer can dispute
        (asserts! (is-eq tx-sender (get buyer escrow)) ERR_NOT_BUYER)
        ;; Can only dispute pending or transferred status
        (asserts! (or
            (is-eq (get status escrow) STATUS_PENDING)
            (is-eq (get status escrow) STATUS_IP_TRANSFERRED)
        ) ERR_INVALID_STATUS)
        ;; Update status to disputed
        (map-set escrows
            { escrow-id: escrow-id }
            (merge escrow {
                status: STATUS_DISPUTED,
                updated-at: (get-block-time)
            })
        )
        (ok true)
    )
)

;; Contract owner can resolve disputes (simplified resolution)
(define-public (resolve-dispute
    (escrow-id uint)
    (release-to-seller bool))
    (let
        (
            (escrow (unwrap! (map-get? escrows { escrow-id: escrow-id }) ERR_ESCROW_NOT_FOUND))
        )
        ;; Only contract owner can resolve
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        ;; Must be disputed
        (asserts! (is-eq (get status escrow) STATUS_DISPUTED) ERR_INVALID_STATUS)
        ;; Transfer funds based on resolution
        (if release-to-seller
            (begin
                (try! (as-contract (stx-transfer? (get amount escrow) tx-sender (get seller escrow))))
                (map-set escrows
                    { escrow-id: escrow-id }
                    (merge escrow {
                        status: STATUS_COMPLETED,
                        updated-at: (get-block-time)
                    })
                )
            )
            (begin
                ;; Refund to buyer
                (try! (as-contract (stx-transfer? (get amount escrow) tx-sender (get buyer escrow))))
                (map-set escrows
                    { escrow-id: escrow-id }
                    (merge escrow {
                        status: STATUS_CANCELLED,
                        updated-at: (get-block-time)
                    })
                )
            )
        )
        ;; Deactivate user escrows
        (map-set user-escrows { user: (get buyer escrow), escrow-id: escrow-id } { active: false })
        (map-set user-escrows { user: (get seller escrow), escrow-id: escrow-id } { active: false })
        (ok true)
    )
)

;; Cancel escrow (only in pending status by buyer)
(define-public (cancel-escrow (escrow-id uint))
    (let
        (
            (escrow (unwrap! (map-get? escrows { escrow-id: escrow-id }) ERR_ESCROW_NOT_FOUND))
        )
        ;; Only buyer can cancel
        (asserts! (is-eq tx-sender (get buyer escrow)) ERR_NOT_BUYER)
        ;; Can only cancel if pending
        (asserts! (is-eq (get status escrow) STATUS_PENDING) ERR_INVALID_STATUS)
        ;; Refund buyer
        (try! (as-contract (stx-transfer? (get amount escrow) tx-sender (get buyer escrow))))
        ;; Update status
        (map-set escrows
            { escrow-id: escrow-id }
            (merge escrow {
                status: STATUS_CANCELLED,
                updated-at: (get-block-time)
            })
        )
        ;; Deactivate user escrows
        (map-set user-escrows { user: (get buyer escrow), escrow-id: escrow-id } { active: false })
        (map-set user-escrows { user: (get seller escrow), escrow-id: escrow-id } { active: false })
        (ok true)
    )
)

;; read only functions

;; Get IP asset details
(define-read-only (get-ip-asset (asset-id uint))
    (ok (map-get? ip-assets { asset-id: asset-id }))
)

;; Get escrow details
(define-read-only (get-escrow (escrow-id uint))
    (ok (map-get? escrows { escrow-id: escrow-id }))
)

;; Get escrow ID for an asset
(define-read-only (get-asset-escrow (asset-id uint))
    (ok (map-get? asset-escrow-link { asset-id: asset-id }))
)

;; Check if user has active escrow
(define-read-only (has-active-escrow (user principal) (escrow-id uint))
    (default-to
        false
        (get active (map-get? user-escrows { user: user, escrow-id: escrow-id }))
    )
)

;; Get next escrow ID
(define-read-only (get-next-escrow-id)
    (ok (var-get next-escrow-id))
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (ok CONTRACT_OWNER)
)
