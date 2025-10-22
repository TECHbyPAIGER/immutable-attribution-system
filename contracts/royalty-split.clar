;; title: royalty-split
;; version: 1.0.0
;; summary: Revenue and royalty distribution system for digital artwork
;; description: Enables fair compensation for original creators and derivative artists
;;              based on CC license terms. Implements royalty splitting for
;;              commercial use cases where permitted by license.

;; traits
;;

;; token definitions
;;

;; constants
;;

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u400))
(define-constant ERR-ARTWORK-NOT-FOUND (err u401))
(define-constant ERR-ROYALTY-CONFIG-NOT-FOUND (err u402))
(define-constant ERR-INVALID-PERCENTAGE (err u403))
(define-constant ERR-INVALID-AMOUNT (err u404))
(define-constant ERR-TRANSFER-FAILED (err u405))
(define-constant ERR-CONFIG-ALREADY-EXISTS (err u407))

;; Percentage precision (basis points: 10000 = 100%)
(define-constant PERCENTAGE-PRECISION u10000)

;; data vars
;;

;; data maps
;;

;; Royalty configuration for each artwork
(define-map royalty-config
  uint ;; artwork-id
  {
    total-recipients: uint,
    is-active: bool,
    created-at: uint,
    updated-at: uint,
    created-by: principal
  }
)

;; Individual recipient information
(define-map royalty-recipients
  { artwork-id: uint, recipient-index: uint }
  {
    recipient-address: principal,
    percentage: uint, ;; basis points (0-10000)
    role: (string-ascii 32)
  }
)

;; Track total royalties paid per artwork
(define-map total-royalties-paid
  uint
  uint
)

;; Track royalties received per recipient
(define-map recipient-earnings
  principal
  uint
)

;; public functions
;;

;; @desc: Initialize royalty configuration for an artwork
;; @param: artwork-id - The unique identifier of the artwork
;; @param: total-recipients - Total number of recipients
;; @returns: (response bool uint) - Success indicator
(define-public (initialize-royalty-config (artwork-id uint) (total-recipients uint))
  (begin
    ;; Check that configuration doesn't exist
    (asserts! (is-none (map-get? royalty-config artwork-id)) ERR-CONFIG-ALREADY-EXISTS)
    
    ;; Store configuration
    (map-set royalty-config artwork-id
      {
        total-recipients: total-recipients,
        is-active: true,
        created-at: stacks-block-height,
        updated-at: stacks-block-height,
        created-by: tx-sender
      }
    )
    
    (ok true)
  )
)

;; @desc: Add a recipient to the royalty split
;; @param: artwork-id - The unique identifier of the artwork
;; @param: recipient-index - Index for this recipient (0-based)
;; @param: recipient-address - Recipient's principal address
;; @param: percentage - Percentage in basis points (0-10000)
;; @param: role - Role description
;; @returns: (response bool uint) - Success indicator
(define-public (add-recipient
                (artwork-id uint)
                (recipient-index uint)
                (recipient-address principal)
                (percentage uint)
                (role (string-ascii 32)))
  (begin
    ;; Verify config exists
    (asserts! (is-some (map-get? royalty-config artwork-id)) ERR-ROYALTY-CONFIG-NOT-FOUND)
    
    ;; Validate percentage
    (asserts! (<= percentage PERCENTAGE-PRECISION) ERR-INVALID-PERCENTAGE)
    
    ;; Store recipient
    (map-set royalty-recipients
      { artwork-id: artwork-id, recipient-index: recipient-index }
      {
        recipient-address: recipient-address,
        percentage: percentage,
        role: role
      }
    )
    
    (ok true)
  )
)

;; @desc: Pay a single recipient their share
;; @param: artwork-id - The unique identifier of the artwork
;; @param: recipient-index - Index of the recipient to pay
;; @param: total-amount - Total royalty amount for calculation
;; @returns: (response bool uint) - Success indicator
(define-public (pay-single-recipient
                (artwork-id uint)
                (recipient-index uint)
                (total-amount uint))
  (let
    (
      (config (unwrap! (map-get? royalty-config artwork-id) ERR-ROYALTY-CONFIG-NOT-FOUND))
      (recipient (unwrap! (map-get? royalty-recipients { artwork-id: artwork-id, recipient-index: recipient-index }) ERR-ROYALTY-CONFIG-NOT-FOUND))
      (recipient-amount (/ (* total-amount (get percentage recipient)) PERCENTAGE-PRECISION))
      (recipient-addr (get recipient-address recipient))
    )
    ;; Check config is active
    (asserts! (get is-active config) ERR-NOT-AUTHORIZED)
    
    ;; Validate amount
    (asserts! (> total-amount u0) ERR-INVALID-AMOUNT)
    (asserts! (> recipient-amount u0) ERR-INVALID-AMOUNT)
    
    ;; Transfer payment
    (try! (stx-transfer? recipient-amount tx-sender recipient-addr))
    
    ;; Update recipient earnings
    (map-set recipient-earnings recipient-addr
      (+ (default-to u0 (map-get? recipient-earnings recipient-addr)) recipient-amount)
    )
    
    ;; Update total royalties paid
    (map-set total-royalties-paid artwork-id
      (+ (default-to u0 (map-get? total-royalties-paid artwork-id)) recipient-amount)
    )
    
    (ok true)
  )
)

;; @desc: Deactivate royalty configuration
;; @param: artwork-id - The unique identifier of the artwork
;; @returns: (response bool uint) - Success indicator
(define-public (deactivate-royalty-config (artwork-id uint))
  (let
    (
      (config (unwrap! (map-get? royalty-config artwork-id) ERR-ROYALTY-CONFIG-NOT-FOUND))
    )
    ;; Only creator can deactivate
    (asserts! (is-eq tx-sender (get created-by config)) ERR-NOT-AUTHORIZED)
    
    ;; Update configuration
    (map-set royalty-config artwork-id
      (merge config {
        is-active: false,
        updated-at: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; @desc: Reactivate royalty configuration
;; @param: artwork-id - The unique identifier of the artwork
;; @returns: (response bool uint) - Success indicator
(define-public (reactivate-royalty-config (artwork-id uint))
  (let
    (
      (config (unwrap! (map-get? royalty-config artwork-id) ERR-ROYALTY-CONFIG-NOT-FOUND))
    )
    ;; Only creator can reactivate
    (asserts! (is-eq tx-sender (get created-by config)) ERR-NOT-AUTHORIZED)
    
    ;; Update configuration
    (map-set royalty-config artwork-id
      (merge config {
        is-active: true,
        updated-at: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; read only functions
;;

;; @desc: Get royalty configuration for an artwork
;; @param: artwork-id - The unique identifier of the artwork
;; @returns: (optional config-data) - Royalty configuration or none
(define-read-only (get-royalty-config (artwork-id uint))
  (map-get? royalty-config artwork-id)
)

;; @desc: Get recipient information
;; @param: artwork-id - The unique identifier of the artwork
;; @param: recipient-index - Index of the recipient (0-based)
;; @returns: (optional recipient-data) - Recipient information or none
(define-read-only (get-recipient (artwork-id uint) (recipient-index uint))
  (map-get? royalty-recipients { artwork-id: artwork-id, recipient-index: recipient-index })
)

;; @desc: Calculate royalty amount for a specific recipient
;; @param: artwork-id - The unique identifier of the artwork
;; @param: recipient-index - Index of the recipient
;; @param: total-amount - Total royalty amount
;; @returns: (response uint uint) - Calculated recipient amount
(define-read-only (calculate-recipient-amount
                   (artwork-id uint)
                   (recipient-index uint)
                   (total-amount uint))
  (match (map-get? royalty-recipients { artwork-id: artwork-id, recipient-index: recipient-index })
    recipient
      (ok (/ (* total-amount (get percentage recipient)) PERCENTAGE-PRECISION))
    ERR-ROYALTY-CONFIG-NOT-FOUND
  )
)

;; @desc: Get total royalties paid for an artwork
;; @param: artwork-id - The unique identifier of the artwork
;; @returns: uint - Total amount paid in micro-STX
(define-read-only (get-total-royalties-paid (artwork-id uint))
  (default-to u0 (map-get? total-royalties-paid artwork-id))
)

;; @desc: Get total earnings for a recipient
;; @param: recipient - The recipient's principal address
;; @returns: uint - Total amount earned in micro-STX
(define-read-only (get-recipient-earnings (recipient principal))
  (default-to u0 (map-get? recipient-earnings recipient))
)

;; @desc: Check if royalty config is active
;; @param: artwork-id - The unique identifier of the artwork
;; @returns: (response bool uint) - Active status
(define-read-only (is-config-active (artwork-id uint))
  (match (map-get? royalty-config artwork-id)
    config (ok (get is-active config))
    ERR-ROYALTY-CONFIG-NOT-FOUND
  )
)

;; private functions
;;

