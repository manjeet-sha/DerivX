;; DerivX Protocol - Decentralized Options Trading Engine
;;
;; Summary: A sophisticated DeFi derivatives platform enabling trustless
;;          creation, trading, and settlement of tokenized options contracts
;;          with built-in risk management and oracle-driven pricing.
;;
;; Description: DerivX revolutionizes options trading by providing a fully
;;              decentralized marketplace where users can write, buy, and
;;              exercise options with algorithmic collateral management.
;;              Features multi-token support, real-time price feeds, and
;;              automated settlement mechanisms for maximum capital efficiency.

;; TRAIT DEFINITIONS

;; Standard SIP-010 fungible token trait for multi-asset support
(define-trait sip-010-trait (
  (transfer
    (uint principal principal (optional (buff 34)))
    (response bool uint)
  )
  (get-balance
    (principal)
    (response uint uint)
  )
  (get-total-supply
    ()
    (response uint uint)
  )
  (get-decimals
    ()
    (response uint uint)
  )
  (get-token-uri
    ()
    (response (optional (string-utf8 256)) uint)
  )
  (get-name
    ()
    (response (string-ascii 32) uint)
  )
  (get-symbol
    ()
    (response (string-ascii 32) uint)
  )
))

;; ERROR CONSTANTS

;; Core authorization and balance errors
(define-constant ERR-NOT-AUTHORIZED (err u1000))
(define-constant ERR-INSUFFICIENT-BALANCE (err u1001))

;; Option validation errors
(define-constant ERR-INVALID-EXPIRY (err u1002))
(define-constant ERR-INVALID-STRIKE-PRICE (err u1003))
(define-constant ERR-OPTION-NOT-FOUND (err u1004))
(define-constant ERR-OPTION-EXPIRED (err u1005))
(define-constant ERR-INSUFFICIENT-COLLATERAL (err u1006))
(define-constant ERR-ALREADY-EXERCISED (err u1007))
(define-constant ERR-INVALID-PREMIUM (err u1008))

;; Token and symbol validation errors
(define-constant ERR-INVALID-TOKEN (err u1009))
(define-constant ERR-INVALID-SYMBOL (err u1010))
(define-constant ERR-INVALID-TIMESTAMP (err u1011))

;; Address and input validation errors
(define-constant ERR-INVALID-ADDRESS (err u1012))
(define-constant ERR-ZERO-ADDRESS (err u1013))
(define-constant ERR-EMPTY-SYMBOL (err u1014))

;; UTILITY FUNCTIONS

;; Returns the minimum of two unsigned integers
(define-private (get-min
    (a uint)
    (b uint)
  )
  (if (< a b)
    a
    b
  )
)

;; DATA STRUCTURES

;; Core options registry mapping option IDs to option details
(define-map options
  uint
  {
    writer: principal, ;; Option creator/seller
    holder: (optional principal), ;; Option buyer (none if unsold)
    collateral-amount: uint, ;; Locked collateral by writer
    strike-price: uint, ;; Exercise price
    premium: uint, ;; Option cost
    expiry: uint, ;; Expiration block height
    is-exercised: bool, ;; Exercise status flag
    option-type: (string-ascii 4), ;; "CALL" or "PUT"
    state: (string-ascii 9), ;; Option lifecycle state
  }
)