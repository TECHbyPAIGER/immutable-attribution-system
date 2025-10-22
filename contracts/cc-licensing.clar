;; title: cc-licensing
;; version: 1.0.0
;; summary: Creative Commons license management for digital artwork
;; description: Manages CC license types (CC0, BY, BY-SA, BY-NC, BY-ND, BY-NC-SA, BY-NC-ND)
;;              and attaches them to artworks with enforcement of license terms and
;;              compliance tracking for derivative works.

;; traits
;;

;; token definitions
;;

;; constants
;;

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-ARTWORK-NOT-FOUND (err u201))
(define-constant ERR-LICENSE-NOT-FOUND (err u202))
(define-constant ERR-LICENSE-ALREADY-ATTACHED (err u203))
(define-constant ERR-INVALID-LICENSE-TYPE (err u204))
(define-constant ERR-COMMERCIAL-USE-NOT-ALLOWED (err u205))
(define-constant ERR-DERIVATIVES-NOT-ALLOWED (err u206))
(define-constant ERR-SHARE-ALIKE-REQUIRED (err u207))
(define-constant ERR-ATTRIBUTION-REQUIRED (err u208))

;; Creative Commons License Types
(define-constant LICENSE-CC0 u0)         ;; Public Domain Dedication
(define-constant LICENSE-CC-BY u1)       ;; Attribution
(define-constant LICENSE-CC-BY-SA u2)    ;; Attribution-ShareAlike
(define-constant LICENSE-CC-BY-NC u3)    ;; Attribution-NonCommercial
(define-constant LICENSE-CC-BY-ND u4)    ;; Attribution-NoDerivatives
(define-constant LICENSE-CC-BY-NC-SA u5) ;; Attribution-NonCommercial-ShareAlike
(define-constant LICENSE-CC-BY-NC-ND u6) ;; Attribution-NonCommercial-NoDerivatives

;; data vars
;;

;; data maps
;;

;; Main license storage mapping artwork ID to license metadata
(define-map artwork-licenses
  uint
  {
    license-type: uint,
    license-name: (string-ascii 32),
    license-version: (string-ascii 16),
    allows-commercial-use: bool,
    allows-derivatives: bool,
    requires-share-alike: bool,
    requires-attribution: bool,
    attached-at: uint,
    attached-by: principal
  }
)

;; Mapping to track which artworks are commercially licensed
(define-map commercial-licenses uint bool)

;; Mapping to track derivative permissions per artwork
(define-map derivative-permissions uint bool)

;; public functions
;;

;; @desc: Attach a Creative Commons license to an artwork
;; @param: artwork-id - The unique identifier of the artwork
;; @param: license-type - The CC license type constant (0-6)
;; @returns: (response bool uint) - Success indicator
(define-public (attach-license (artwork-id uint) (license-type uint))
  (let
    (
      (license-data (get-license-terms license-type))
    )
    ;; Validate license type
    (asserts! (is-some license-data) ERR-INVALID-LICENSE-TYPE)
    
    ;; Check that artwork doesn't already have a license
    (asserts! (is-none (map-get? artwork-licenses artwork-id)) ERR-LICENSE-ALREADY-ATTACHED)
    
    ;; Get license parameters
    (let
      (
        (license-info (unwrap-panic license-data))
      )
      ;; Store license information
      (map-set artwork-licenses artwork-id
        {
          license-type: license-type,
          license-name: (get name license-info),
          license-version: "4.0",
          allows-commercial-use: (get allows-commercial license-info),
          allows-derivatives: (get allows-derivatives license-info),
          requires-share-alike: (get requires-share-alike license-info),
          requires-attribution: (get requires-attribution license-info),
          attached-at: stacks-block-height,
          attached-by: tx-sender
        }
      )
      
      ;; Set commercial license flag
      (map-set commercial-licenses artwork-id (get allows-commercial license-info))
      
      ;; Set derivative permissions flag
      (map-set derivative-permissions artwork-id (get allows-derivatives license-info))
      
      (ok true)
    )
  )
)

;; @desc: Update the license version (only by original attacher)
;; @param: artwork-id - The unique identifier of the artwork
;; @param: new-version - New version string
;; @returns: (response bool uint) - Success indicator
(define-public (update-license-version (artwork-id uint) (new-version (string-ascii 16)))
  (let
    (
      (license (unwrap! (map-get? artwork-licenses artwork-id) ERR-LICENSE-NOT-FOUND))
    )
    ;; Only original attacher can update version
    (asserts! (is-eq tx-sender (get attached-by license)) ERR-NOT-AUTHORIZED)
    
    ;; Update version
    (map-set artwork-licenses artwork-id
      (merge license { license-version: new-version })
    )
    
    (ok true)
  )
)

;; read only functions
;;

;; @desc: Get license information for an artwork
;; @param: artwork-id - The unique identifier of the artwork
;; @returns: (optional license-data) - Complete license metadata or none
(define-read-only (get-artwork-license (artwork-id uint))
  (map-get? artwork-licenses artwork-id)
)

;; @desc: Check if artwork allows commercial use
;; @param: artwork-id - The unique identifier of the artwork
;; @returns: (response bool uint) - Commercial use permission
(define-read-only (allows-commercial-use (artwork-id uint))
  (match (map-get? artwork-licenses artwork-id)
    license (ok (get allows-commercial-use license))
    ERR-LICENSE-NOT-FOUND
  )
)

;; @desc: Check if artwork allows derivative works
;; @param: artwork-id - The unique identifier of the artwork
;; @returns: (response bool uint) - Derivative works permission
(define-read-only (allows-derivatives (artwork-id uint))
  (match (map-get? artwork-licenses artwork-id)
    license (ok (get allows-derivatives license))
    ERR-LICENSE-NOT-FOUND
  )
)

;; @desc: Check if artwork requires share-alike for derivatives
;; @param: artwork-id - The unique identifier of the artwork
;; @returns: (response bool uint) - Share-alike requirement
(define-read-only (requires-share-alike (artwork-id uint))
  (match (map-get? artwork-licenses artwork-id)
    license (ok (get requires-share-alike license))
    ERR-LICENSE-NOT-FOUND
  )
)

;; @desc: Check if artwork requires attribution
;; @param: artwork-id - The unique identifier of the artwork
;; @returns: (response bool uint) - Attribution requirement
(define-read-only (requires-attribution (artwork-id uint))
  (match (map-get? artwork-licenses artwork-id)
    license (ok (get requires-attribution license))
    ERR-LICENSE-NOT-FOUND
  )
)

;; @desc: Get the license type code for an artwork
;; @param: artwork-id - The unique identifier of the artwork
;; @returns: (response uint uint) - License type constant
(define-read-only (get-license-type (artwork-id uint))
  (match (map-get? artwork-licenses artwork-id)
    license (ok (get license-type license))
    ERR-LICENSE-NOT-FOUND
  )
)

;; @desc: Verify if a derivative work complies with parent license
;; @param: parent-artwork-id - The parent artwork ID
;; @param: derivative-license-type - Proposed license for derivative
;; @returns: (response bool uint) - Compliance status
(define-read-only (verify-derivative-compliance (parent-artwork-id uint) (derivative-license-type uint))
  (match (map-get? artwork-licenses parent-artwork-id)
    parent-license
    (begin
      ;; Check if derivatives are allowed
      (asserts! (get allows-derivatives parent-license) ERR-DERIVATIVES-NOT-ALLOWED)
      
      ;; If share-alike required, derivative must have same license type
      (if (get requires-share-alike parent-license)
        (ok (is-eq (get license-type parent-license) derivative-license-type))
        (ok true)
      )
    )
    ERR-LICENSE-NOT-FOUND
  )
)

;; private functions
;;

;; @desc: Get license terms for a specific CC license type
;; @param: license-type - The license type constant
;; @returns: (optional license-terms) - License parameters or none
(define-private (get-license-terms (license-type uint))
  (if (is-eq license-type LICENSE-CC0)
    (some {
      name: "CC0-1.0",
      allows-commercial: true,
      allows-derivatives: true,
      requires-share-alike: false,
      requires-attribution: false
    })
    (if (is-eq license-type LICENSE-CC-BY)
      (some {
        name: "CC-BY-4.0",
        allows-commercial: true,
        allows-derivatives: true,
        requires-share-alike: false,
        requires-attribution: true
      })
      (if (is-eq license-type LICENSE-CC-BY-SA)
        (some {
          name: "CC-BY-SA-4.0",
          allows-commercial: true,
          allows-derivatives: true,
          requires-share-alike: true,
          requires-attribution: true
        })
        (if (is-eq license-type LICENSE-CC-BY-NC)
          (some {
            name: "CC-BY-NC-4.0",
            allows-commercial: false,
            allows-derivatives: true,
            requires-share-alike: false,
            requires-attribution: true
          })
          (if (is-eq license-type LICENSE-CC-BY-ND)
            (some {
              name: "CC-BY-ND-4.0",
              allows-commercial: true,
              allows-derivatives: false,
              requires-share-alike: false,
              requires-attribution: true
            })
            (if (is-eq license-type LICENSE-CC-BY-NC-SA)
              (some {
                name: "CC-BY-NC-SA-4.0",
                allows-commercial: false,
                allows-derivatives: true,
                requires-share-alike: true,
                requires-attribution: true
              })
              (if (is-eq license-type LICENSE-CC-BY-NC-ND)
                (some {
                  name: "CC-BY-NC-ND-4.0",
                  allows-commercial: false,
                  allows-derivatives: false,
                  requires-share-alike: false,
                  requires-attribution: true
                })
                none
              )
            )
          )
        )
      )
    )
  )
)
