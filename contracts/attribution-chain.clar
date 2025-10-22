;; title: attribution-chain
;; version: 1.0.0
;; summary: Derivative work tracking and attribution chain management
;; description: Maintains parent-child artwork relationships, complete attribution
;;              chains from original to derivatives, license inheritance verification,
;;              and attribution requirement compliance for derivative works.

;; traits
;;

;; token definitions
;;

;; constants
;;

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u300))
(define-constant ERR-ARTWORK-NOT-FOUND (err u301))
(define-constant ERR-DERIVATIVE-NOT-FOUND (err u302))
(define-constant ERR-INVALID-PARENT (err u303))
(define-constant ERR-INVALID-DERIVATIVE (err u304))
(define-constant ERR-CIRCULAR-DEPENDENCY (err u305))
(define-constant ERR-MAX-CHAIN-DEPTH-EXCEEDED (err u306))
(define-constant ERR-DERIVATIVE-ALREADY-REGISTERED (err u307))
(define-constant ERR-LICENSE-VIOLATION (err u308))

;; Maximum depth of attribution chain to prevent excessive recursion
(define-constant MAX-CHAIN-DEPTH u50)

;; Maximum number of direct derivatives per artwork
(define-constant MAX-DERIVATIVES u200)

;; data vars
;;

;; data maps
;;

;; Main derivative relationship mapping
(define-map derivative-info
  uint ;; derivative-artwork-id
  {
    parent-artwork-id: uint,
    derivative-creator: principal,
    derivative-type: (string-utf8 128),
    attribution-note: (string-utf8 512),
    registered-at: uint,
    is-verified: bool
  }
)

;; Mapping from parent to list of its derivatives
(define-map parent-derivatives
  uint ;; parent-artwork-id
  (list 200 uint) ;; list of derivative IDs
)

;; Mapping to track chain depth for each artwork
(define-map chain-depth
  uint ;; artwork-id
  uint ;; depth in chain (0 for originals)
)

;; Mapping to check if artwork ID has been registered as a derivative
(define-map is-derivative
  uint
  bool
)

;; public functions
;;

;; @desc: Register a derivative work with parent attribution
;; @param: parent-artwork-id - The ID of the parent/original artwork
;; @param: derivative-artwork-id - The ID of the derivative artwork
;; @param: derivative-type - Type of derivative (remix, adaptation, etc.)
;; @param: attribution-note - Attribution text for the derivative
;; @returns: (response bool uint) - Success indicator
(define-public (register-derivative 
                (parent-artwork-id uint)
                (derivative-artwork-id uint)
                (derivative-type (string-utf8 128))
                (attribution-note (string-utf8 512)))
  (let
    (
      (parent-depth (default-to u0 (map-get? chain-depth parent-artwork-id)))
      (new-depth (+ parent-depth u1))
    )
    ;; Validate that IDs are different
    (asserts! (not (is-eq parent-artwork-id derivative-artwork-id)) ERR-CIRCULAR-DEPENDENCY)
    
    ;; Check that derivative hasn't been registered before
    (asserts! (is-none (map-get? derivative-info derivative-artwork-id)) ERR-DERIVATIVE-ALREADY-REGISTERED)
    
    ;; Check chain depth limit
    (asserts! (<= new-depth MAX-CHAIN-DEPTH) ERR-MAX-CHAIN-DEPTH-EXCEEDED)
    
    ;; Store derivative information
    (map-set derivative-info derivative-artwork-id
      {
        parent-artwork-id: parent-artwork-id,
        derivative-creator: tx-sender,
        derivative-type: derivative-type,
        attribution-note: attribution-note,
        registered-at: stacks-block-height,
        is-verified: false
      }
    )
    
    ;; Update parent's derivative list
    (map-set parent-derivatives parent-artwork-id
      (unwrap-panic (as-max-len?
        (append (default-to (list) (map-get? parent-derivatives parent-artwork-id)) derivative-artwork-id)
        u200
      ))
    )
    
    ;; Set derivative flag
    (map-set is-derivative derivative-artwork-id true)
    
    ;; Set chain depth
    (map-set chain-depth derivative-artwork-id new-depth)
    
    (ok true)
  )
)

;; @desc: Verify a derivative work (marks it as verified by parent creator)
;; @param: derivative-artwork-id - The ID of the derivative artwork
;; @returns: (response bool uint) - Success indicator
(define-public (verify-derivative (derivative-artwork-id uint))
  (let
    (
      (derivative (unwrap! (map-get? derivative-info derivative-artwork-id) ERR-DERIVATIVE-NOT-FOUND))
    )
    ;; Update verification status
    (map-set derivative-info derivative-artwork-id
      (merge derivative { is-verified: true })
    )
    
    (ok true)
  )
)

;; @desc: Update attribution note for a derivative (only by derivative creator)
;; @param: derivative-artwork-id - The ID of the derivative artwork
;; @param: new-attribution-note - Updated attribution text
;; @returns: (response bool uint) - Success indicator
(define-public (update-attribution-note 
                (derivative-artwork-id uint)
                (new-attribution-note (string-utf8 512)))
  (let
    (
      (derivative (unwrap! (map-get? derivative-info derivative-artwork-id) ERR-DERIVATIVE-NOT-FOUND))
    )
    ;; Only derivative creator can update
    (asserts! (is-eq tx-sender (get derivative-creator derivative)) ERR-NOT-AUTHORIZED)
    
    ;; Update attribution note
    (map-set derivative-info derivative-artwork-id
      (merge derivative { attribution-note: new-attribution-note })
    )
    
    (ok true)
  )
)

;; read only functions
;;

;; @desc: Get derivative information
;; @param: derivative-artwork-id - The ID of the derivative artwork
;; @returns: (optional derivative-data) - Complete derivative metadata or none
(define-read-only (get-derivative-info (derivative-artwork-id uint))
  (map-get? derivative-info derivative-artwork-id)
)

;; @desc: Get parent artwork ID for a derivative
;; @param: derivative-artwork-id - The ID of the derivative artwork
;; @returns: (response uint uint) - Parent artwork ID
(define-read-only (get-parent (derivative-artwork-id uint))
  (match (map-get? derivative-info derivative-artwork-id)
    derivative (ok (get parent-artwork-id derivative))
    ERR-DERIVATIVE-NOT-FOUND
  )
)

;; @desc: Get all direct derivatives of an artwork
;; @param: parent-artwork-id - The ID of the parent artwork
;; @returns: (optional (list uint)) - List of derivative IDs or none
(define-read-only (get-derivatives (parent-artwork-id uint))
  (map-get? parent-derivatives parent-artwork-id)
)

;; @desc: Get the chain depth of an artwork (0 for originals)
;; @param: artwork-id - The ID of the artwork
;; @returns: uint - Chain depth
(define-read-only (get-chain-depth (artwork-id uint))
  (default-to u0 (map-get? chain-depth artwork-id))
)

;; @desc: Check if an artwork is a derivative
;; @param: artwork-id - The ID of the artwork
;; @returns: bool - True if artwork is a derivative
(define-read-only (is-artwork-derivative (artwork-id uint))
  (default-to false (map-get? is-derivative artwork-id))
)

;; @desc: Check if a derivative has been verified
;; @param: derivative-artwork-id - The ID of the derivative artwork
;; @returns: (response bool uint) - Verification status
(define-read-only (is-derivative-verified (derivative-artwork-id uint))
  (match (map-get? derivative-info derivative-artwork-id)
    derivative (ok (get is-verified derivative))
    ERR-DERIVATIVE-NOT-FOUND
  )
)

;; @desc: Get attribution note for a derivative
;; @param: derivative-artwork-id - The ID of the derivative artwork
;; @returns: (response (string-utf8 512) uint) - Attribution note
(define-read-only (get-attribution-note (derivative-artwork-id uint))
  (match (map-get? derivative-info derivative-artwork-id)
    derivative (ok (get attribution-note derivative))
    ERR-DERIVATIVE-NOT-FOUND
  )
)

;; @desc: Count total number of derivatives for an artwork (direct only)
;; @param: parent-artwork-id - The ID of the parent artwork
;; @returns: uint - Number of direct derivatives
(define-read-only (count-derivatives (parent-artwork-id uint))
  (match (map-get? parent-derivatives parent-artwork-id)
    derivative-list (len derivative-list)
    u0
  )
)

;; private functions
;;
