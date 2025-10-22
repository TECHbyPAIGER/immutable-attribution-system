;; title: art-registry
;; version: 1.0.0
;; summary: Core attribution registry for digital artwork
;; description: Provides permanent, tamper-proof registration of digital artworks
;;              with immutable metadata including creator attribution, timestamps,
;;              content hashes (IPFS CID), and descriptive information.

;; traits
;;

;; token definitions
;;

;; constants
;;

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ARTWORK-NOT-FOUND (err u101))
(define-constant ERR-ARTWORK-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-TITLE (err u103))
(define-constant ERR-INVALID-CONTENT-HASH (err u104))
(define-constant ERR-CREATOR-MISMATCH (err u105))

;; Contract owner for administrative functions
(define-constant CONTRACT-OWNER tx-sender)

;; Maximum string lengths for validation
(define-constant MAX-TITLE-LENGTH u256)
(define-constant MAX-DESCRIPTION-LENGTH u1024)
(define-constant MAX-CONTENT-HASH-LENGTH u128)

;; data vars
;;

;; Counter for unique artwork IDs
(define-data-var artwork-id-nonce uint u0)

;; data maps
;;

;; Main artwork registry mapping artwork ID to metadata
(define-map artworks
  uint
  {
    creator: principal,
    title: (string-utf8 256),
    description: (string-utf8 1024),
    content-hash: (string-ascii 128),
    created-at: uint,
    updated-at: uint,
    is-active: bool
  }
)

;; Mapping from content hash to artwork ID (prevents duplicate registrations)
(define-map content-hash-to-id
  (string-ascii 128)
  uint
)

;; Mapping from creator principal to list of their artwork IDs
(define-map creator-artworks
  principal
  (list 500 uint)
)

;; public functions
;;

;; @desc: Register a new artwork with attribution metadata
;; @param: title - The title of the artwork (max 256 chars)
;; @param: description - Detailed description of the artwork (max 1024 chars)
;; @param: content-hash - IPFS CID or other content identifier (max 128 chars)
;; @returns: (response uint uint) - The unique artwork ID on success
(define-public (register-artwork (title (string-utf8 256)) 
                                  (description (string-utf8 1024))
                                  (content-hash (string-ascii 128)))
  (let
    (
      (new-id (+ (var-get artwork-id-nonce) u1))
      (current-time stacks-block-height)
    )
    ;; Validate inputs
    (asserts! (> (len title) u0) ERR-INVALID-TITLE)
    (asserts! (<= (len title) MAX-TITLE-LENGTH) ERR-INVALID-TITLE)
    (asserts! (> (len content-hash) u0) ERR-INVALID-CONTENT-HASH)
    (asserts! (<= (len content-hash) MAX-CONTENT-HASH-LENGTH) ERR-INVALID-CONTENT-HASH)
    
    ;; Check that content hash hasn't been registered before
    (asserts! (is-none (map-get? content-hash-to-id content-hash)) ERR-ARTWORK-ALREADY-EXISTS)
    
    ;; Store artwork metadata
    (map-set artworks new-id
      {
        creator: tx-sender,
        title: title,
        description: description,
        content-hash: content-hash,
        created-at: current-time,
        updated-at: current-time,
        is-active: true
      }
    )
    
    ;; Map content hash to artwork ID
    (map-set content-hash-to-id content-hash new-id)
    
    ;; Update creator's artwork list
    (map-set creator-artworks tx-sender
      (unwrap-panic (as-max-len? 
        (append (default-to (list) (map-get? creator-artworks tx-sender)) new-id)
        u500
      ))
    )
    
    ;; Increment artwork ID counter
    (var-set artwork-id-nonce new-id)
    
    ;; Return the new artwork ID
    (ok new-id)
  )
)

;; @desc: Update artwork description (only by creator)
;; @param: artwork-id - The unique identifier of the artwork
;; @param: new-description - Updated description text
;; @returns: (response bool uint) - Success indicator
(define-public (update-artwork-description (artwork-id uint) 
                                            (new-description (string-utf8 1024)))
  (let
    (
      (artwork (unwrap! (map-get? artworks artwork-id) ERR-ARTWORK-NOT-FOUND))
    )
    ;; Only creator can update
    (asserts! (is-eq tx-sender (get creator artwork)) ERR-NOT-AUTHORIZED)
    
    ;; Validate description length
    (asserts! (<= (len new-description) MAX-DESCRIPTION-LENGTH) ERR-INVALID-TITLE)
    
    ;; Update the artwork with new description and timestamp
    (map-set artworks artwork-id
      (merge artwork {
        description: new-description,
        updated-at: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; @desc: Deactivate an artwork (soft delete, only by creator)
;; @param: artwork-id - The unique identifier of the artwork
;; @returns: (response bool uint) - Success indicator
(define-public (deactivate-artwork (artwork-id uint))
  (let
    (
      (artwork (unwrap! (map-get? artworks artwork-id) ERR-ARTWORK-NOT-FOUND))
    )
    ;; Only creator can deactivate
    (asserts! (is-eq tx-sender (get creator artwork)) ERR-NOT-AUTHORIZED)
    
    ;; Update is-active flag
    (map-set artworks artwork-id
      (merge artwork {
        is-active: false,
        updated-at: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; @desc: Reactivate a previously deactivated artwork (only by creator)
;; @param: artwork-id - The unique identifier of the artwork
;; @returns: (response bool uint) - Success indicator
(define-public (reactivate-artwork (artwork-id uint))
  (let
    (
      (artwork (unwrap! (map-get? artworks artwork-id) ERR-ARTWORK-NOT-FOUND))
    )
    ;; Only creator can reactivate
    (asserts! (is-eq tx-sender (get creator artwork)) ERR-NOT-AUTHORIZED)
    
    ;; Update is-active flag
    (map-set artworks artwork-id
      (merge artwork {
        is-active: true,
        updated-at: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; read only functions
;;

;; @desc: Get complete artwork metadata by ID
;; @param: artwork-id - The unique identifier of the artwork
;; @returns: (optional artwork-data) - All artwork metadata or none
(define-read-only (get-artwork (artwork-id uint))
  (map-get? artworks artwork-id)
)

;; @desc: Get artwork ID by content hash
;; @param: content-hash - IPFS CID or content identifier
;; @returns: (optional uint) - The artwork ID or none
(define-read-only (get-artwork-by-content-hash (content-hash (string-ascii 128)))
  (map-get? content-hash-to-id content-hash)
)

;; @desc: Get all artwork IDs created by a specific principal
;; @param: creator - The principal address of the creator
;; @returns: (optional (list uint)) - List of artwork IDs or none
(define-read-only (get-artworks-by-creator (creator principal))
  (map-get? creator-artworks creator)
)

;; @desc: Check if a principal is the creator of an artwork
;; @param: artwork-id - The unique identifier of the artwork
;; @param: principal-to-check - The principal to verify
;; @returns: (response bool uint) - True if principal is creator
(define-read-only (is-creator (artwork-id uint) (principal-to-check principal))
  (match (map-get? artworks artwork-id)
    artwork (ok (is-eq (get creator artwork) principal-to-check))
    ERR-ARTWORK-NOT-FOUND
  )
)

;; @desc: Get the current artwork ID counter (total registered artworks)
;; @returns: uint - Current artwork count
(define-read-only (get-total-artworks)
  (var-get artwork-id-nonce)
)

;; @desc: Check if an artwork is active
;; @param: artwork-id - The unique identifier of the artwork
;; @returns: (response bool uint) - Active status
(define-read-only (is-artwork-active (artwork-id uint))
  (match (map-get? artworks artwork-id)
    artwork (ok (get is-active artwork))
    ERR-ARTWORK-NOT-FOUND
  )
)

;; private functions
;;
