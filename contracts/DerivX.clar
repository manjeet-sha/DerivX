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

;; User portfolio tracking for writers and holders
(define-map user-positions
  principal
  {
    written-options: (list 10 uint), ;; Options user has written
    held-options: (list 10 uint), ;; Options user owns
    total-collateral-locked: uint, ;; Total collateral committed
  }
)

;; Token whitelist for approved collateral assets
(define-map approved-tokens
  principal
  bool
)

;; Price oracle data feeds for real-time asset pricing
(define-map price-feeds
  (string-ascii 10)
  {
    price: uint, ;; Current asset price
    timestamp: uint, ;; Last update time
    source: principal, ;; Oracle provider address
  }
)

;; Symbol whitelist for valid price feed identifiers
(define-map allowed-symbols
  (string-ascii 10)
  bool
)

;; PROTOCOL STATE VARIABLES

;; Incremental option identifier counter
(define-data-var next-option-id uint u1)

;; Protocol governance and fee structure
(define-data-var contract-owner principal tx-sender)
(define-data-var protocol-fee-rate uint u100) ;; 1% = 100 basis points

;; CORE TRADING FUNCTIONS

;; Creates a new options contract with specified parameters
(define-public (write-option
    (token <sip-010-trait>)
    (collateral-amount uint)
    (strike-price uint)
    (premium uint)
    (expiry uint)
    (option-type (string-ascii 4))
  )
  (let (
      (option-id (var-get next-option-id))
      (current-time stacks-block-height)
      (token-principal (contract-of token))
    )
    ;; Comprehensive input validation
    (asserts! (is-approved-token token-principal) ERR-INVALID-TOKEN)
    (asserts! (> expiry current-time) ERR-INVALID-EXPIRY)
    (asserts! (> strike-price u0) ERR-INVALID-STRIKE-PRICE)
    (asserts! (> premium u0) ERR-INVALID-PREMIUM)
    (asserts!
      (check-collateral-requirement collateral-amount strike-price option-type)
      ERR-INSUFFICIENT-COLLATERAL
    )

    ;; Lock collateral in escrow
    (try! (contract-call? token transfer collateral-amount tx-sender
      (as-contract tx-sender) none
    ))

    ;; Register new option contract
    (map-set options option-id {
      writer: tx-sender,
      holder: none,
      collateral-amount: collateral-amount,
      strike-price: strike-price,
      premium: premium,
      expiry: expiry,
      is-exercised: false,
      option-type: option-type,
      state: "ACTIVE",
    })

    ;; Update writer's portfolio tracking
    (let ((current-position (default-to {
        written-options: (list),
        held-options: (list),
        total-collateral-locked: u0,
      }
        (map-get? user-positions tx-sender)
      )))
      (map-set user-positions tx-sender
        (merge current-position {
          written-options: (unwrap-panic (as-max-len? (append (get written-options current-position) option-id)
            u10
          )),
          total-collateral-locked: (+ (get total-collateral-locked current-position) collateral-amount),
        })
      )
    )

    ;; Increment global option counter
    (var-set next-option-id (+ option-id u1))
    (ok option-id)
  )
)

;; Purchases an existing option contract from the marketplace
(define-public (buy-option
    (token <sip-010-trait>)
    (option-id uint)
  )
  (let (
      (option (unwrap! (map-get? options option-id) ERR-OPTION-NOT-FOUND))
      (premium (get premium option))
      (token-principal (contract-of token))
    )
    ;; Validate transaction prerequisites
    (asserts! (is-approved-token token-principal) ERR-INVALID-TOKEN)
    (asserts! (is-none (get holder option)) ERR-ALREADY-EXERCISED)
    (asserts! (< stacks-block-height (get expiry option)) ERR-OPTION-EXPIRED)

    ;; Execute premium payment to option writer
    (try! (contract-call? token transfer premium tx-sender (get writer option) none))

    ;; Transfer option ownership to buyer
    (map-set options option-id (merge option { holder: (some tx-sender) }))

    ;; Update buyer's portfolio tracking
    (let ((current-position (default-to {
        written-options: (list),
        held-options: (list),
        total-collateral-locked: u0,
      }
        (map-get? user-positions tx-sender)
      )))
      (map-set user-positions tx-sender
        (merge current-position { held-options: (unwrap-panic (as-max-len? (append (get held-options current-position) option-id) u10)) })
      )
    )

    (ok true)
  )
)

;; Exercises an owned option contract at current market price
(define-public (exercise-option
    (token <sip-010-trait>)
    (option-id uint)
  )
  (let (
      (option (unwrap! (map-get? options option-id) ERR-OPTION-NOT-FOUND))
      (current-price (get-current-price))
      (token-principal (contract-of token))
    )
    ;; Validate exercise permissions and conditions
    (asserts! (is-approved-token token-principal) ERR-INVALID-TOKEN)
    (asserts! (is-eq (some tx-sender) (get holder option)) ERR-NOT-AUTHORIZED)
    (asserts! (not (get is-exercised option)) ERR-ALREADY-EXERCISED)
    (asserts! (< stacks-block-height (get expiry option)) ERR-OPTION-EXPIRED)

    ;; Route to appropriate exercise logic based on option type
    (if (is-eq (get option-type option) "CALL")
      (exercise-call token option current-price)
      (exercise-put token option current-price)
    )
  )
)

;; PRIVATE HELPER FUNCTIONS

;; Validates minimum collateral requirements for option creation
(define-private (check-collateral-requirement
    (amount uint)
    (strike uint)
    (option-type (string-ascii 4))
  )
  (if (is-eq option-type "CALL")
    (>= amount strike)
    (>= amount (/ (* strike u100000000) (get-current-price)))
  )
)

;; Handles call option exercise with profit calculation and settlement
(define-private (exercise-call
    (token <sip-010-trait>)
    (option {
      writer: principal,
      holder: (optional principal),
      collateral-amount: uint,
      strike-price: uint,
      premium: uint,
      expiry: uint,
      is-exercised: bool,
      option-type: (string-ascii 4),
      state: (string-ascii 9),
    })
    (current-price uint)
  )
  (let (
      (profit (- current-price (get strike-price option)))
      (payout (get-min profit (get collateral-amount option)))
    )
    ;; Transfer calculated payout to option holder
    (try! (as-contract (contract-call? token transfer payout tx-sender
      (unwrap! (get holder option) ERR-NOT-AUTHORIZED) none
    )))

    ;; Return remaining collateral to option writer
    (try! (as-contract (contract-call? token transfer (- (get collateral-amount option) payout)
      tx-sender (get writer option) none
    )))

    ;; Mark option as exercised
    (map-set options (get-option-id option)
      (merge option {
        is-exercised: true,
        state: "EXERCISED",
      })
    )

    (ok true)
  )
)

;; Handles put option exercise with profit calculation and settlement
(define-private (exercise-put
    (token <sip-010-trait>)
    (option {
      writer: principal,
      holder: (optional principal),
      collateral-amount: uint,
      strike-price: uint,
      premium: uint,
      expiry: uint,
      is-exercised: bool,
      option-type: (string-ascii 4),
      state: (string-ascii 9),
    })
    (current-price uint)
  )
  (let (
      (profit (- (get strike-price option) current-price))
      (payout (get-min profit (get collateral-amount option)))
    )
    ;; Transfer calculated payout to option holder
    (try! (as-contract (contract-call? token transfer payout tx-sender
      (unwrap! (get holder option) ERR-NOT-AUTHORIZED) none
    )))

    ;; Return remaining collateral to option writer
    (try! (as-contract (contract-call? token transfer (- (get collateral-amount option) payout)
      tx-sender (get writer option) none
    )))

    ;; Mark option as exercised
    (map-set options (get-option-id option)
      (merge option {
        is-exercised: true,
        state: "EXERCISED",
      })
    )

    (ok true)
  )
)

;; ORACLE AND PRICING UTILITIES

;; Retrieves current market price from oracle feed
(define-private (get-current-price)
  (get price (unwrap! (map-get? price-feeds "BTC-USD") u0))
)

;; Temporary helper function for option ID retrieval
(define-private (get-option-id (option {
  writer: principal,
  holder: (optional principal),
  collateral-amount: uint,
  strike-price: uint,
  premium: uint,
  expiry: uint,
  is-exercised: bool,
  option-type: (string-ascii 4),
  state: (string-ascii 9),
}))
  (var-get next-option-id)
)

;; VALIDATION HELPERS

;; Checks if a token is whitelisted for platform use
(define-private (is-approved-token (token principal))
  (default-to false (map-get? approved-tokens token))
)

;; Validates if a symbol is allowed for price feeds
(define-private (is-allowed-symbol (symbol (string-ascii 10)))
  (default-to false (map-get? allowed-symbols symbol))
)

;; Comprehensive principal address validation
(define-private (is-valid-principal (address principal))
  (and
    (not (is-eq address (as-contract tx-sender)))
    (not (is-eq address .base))
    (not (is-eq address tx-sender))
    true
  )
)

;; Symbol format and content validation
(define-private (is-valid-symbol (symbol (string-ascii 10)))
  (and
    (not (is-eq symbol ""))
    (not (is-eq symbol " "))
    (>= (len symbol) u2)
  )
)

;; Protects critical system tokens from removal
(define-private (is-critical-token (token principal))
  (or
    (is-eq token .wrapped-btc)
    (is-eq token .wrapped-stx)
  )
)

;; Protects essential price feed symbols
(define-private (is-critical-symbol (symbol (string-ascii 10)))
  (or
    (is-eq symbol "BTC-USD")
    (is-eq symbol "STX-USD")
  )
)

;; READ-ONLY QUERY FUNCTIONS

;; Retrieves complete option details by ID
(define-read-only (get-option (option-id uint))
  (map-get? options option-id)
)

;; Fetches user's complete trading position
(define-read-only (get-user-position (user principal))
  (map-get? user-positions user)
)

;; Returns current protocol fee rate in basis points
(define-read-only (get-protocol-fee-rate)
  (var-get protocol-fee-rate)
)

;; ADMINISTRATIVE FUNCTIONS

;; Updates protocol fee rate (maximum 10%)
(define-public (set-protocol-fee-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (<= new-rate u1000) ERR-INVALID-PREMIUM)
    (var-set protocol-fee-rate new-rate)
    (ok true)
  )
)

;; Updates oracle price feed with validation
(define-public (update-price-feed
    (symbol (string-ascii 10))
    (price uint)
    (timestamp uint)
  )
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (is-allowed-symbol symbol) ERR-INVALID-SYMBOL)
    (asserts! (>= timestamp stacks-block-height) ERR-INVALID-TIMESTAMP)
    (asserts! (> price u0) ERR-INVALID-STRIKE-PRICE)

    (map-set price-feeds symbol {
      price: price,
      timestamp: timestamp,
      source: tx-sender,
    })
    (ok true)
  )
)

;; Manages token whitelist for collateral assets
(define-public (set-approved-token
    (token principal)
    (approved bool)
  )
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-principal token) ERR-INVALID-ADDRESS)
    (asserts! (not (is-eq token .base)) ERR-INVALID-TOKEN)

    ;; Prevent removal of critical system tokens
    (asserts! (or
      approved
      (not (is-critical-token token))
    )
      ERR-NOT-AUTHORIZED
    )

    (map-set approved-tokens token approved)
    (ok true)
  )
)

;; Manages allowed symbols for price feeds
(define-public (set-allowed-symbol
    (symbol (string-ascii 10))
    (allowed bool)
  )
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-symbol symbol) ERR-EMPTY-SYMBOL)

    ;; Prevent removal of critical price feed symbols
    (asserts! (or
      allowed
      (not (is-critical-symbol symbol))
    )
      ERR-NOT-AUTHORIZED
    )

    (map-set allowed-symbols symbol allowed)
    (ok true)
  )
)
