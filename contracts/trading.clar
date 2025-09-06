;; OTCCore - Decentralized OTC Trading Desk
;; A secure peer-to-peer trading platform for STX and SIP-010 tokens on Stacks

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant STX-TOKEN "STX")
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-AMOUNT (err u101))
(define-constant ERR-ORDER-NOT-FOUND (err u102))
(define-constant ERR-ORDER-ALREADY-FILLED (err u103))
(define-constant ERR-INSUFFICIENT-BALANCE (err u104))
(define-constant ERR-INVALID-PRICE (err u105))
(define-constant ERR-SELF-TRADE (err u106))
(define-constant ERR-ORDER-EXPIRED (err u107))
(define-constant ERR-INVALID-TOKEN (err u108))

;; Data Variables
(define-data-var order-nonce uint u0)
(define-data-var platform-fee-rate uint u250) ;; 2.5% in basis points (250/10000)
(define-data-var min-order-amount uint u1000000) ;; 1 STX minimum
(define-data-var contract-paused bool false)

;; Data Maps
(define-map orders
  uint
  {
    maker: principal,
    token-in: (string-ascii 12),
    token-out: principal,
    amount-in: uint,
    amount-out: uint,
    filled: uint,
    status: (string-ascii 10), ;; "active", "filled", "cancelled"
    created-at: uint,
    expires-at: uint
  }
)

(define-map user-orders principal (list 100 uint))
(define-map authorized-tokens principal bool)
(define-map user-locked-balances {user: principal, token: (string-ascii 12)} uint)

;; Initialize authorized tokens - using a setup function instead
(define-data-var stx-authorized bool true)

;; Authorization Functions
(define-public (set-authorized-token (token principal) (authorized bool))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-set authorized-tokens token authorized))
  )
)

(define-read-only (is-authorized-token (token principal))
  (default-to false (map-get? authorized-tokens token))
)

(define-read-only (is-stx-authorized)
  (var-get stx-authorized)
)

;; Order Management
(define-public (create-stx-order 
  (token-out principal)
  (amount-in-stx uint)
  (amount-out uint)
  (expires-in-blocks uint))
  (let
    (
      (order-id (var-get order-nonce))
      (current-block block-height)
      (expires-at (+ current-block expires-in-blocks))
      (user-order-list (default-to (list) (map-get? user-orders tx-sender)))
    )
    (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (> amount-in-stx u0) ERR-INVALID-AMOUNT)
    (asserts! (> amount-out u0) ERR-INVALID-PRICE)
    (asserts! (>= amount-in-stx (var-get min-order-amount)) ERR-INVALID-AMOUNT)
    (asserts! (is-authorized-token token-out) ERR-INVALID-TOKEN)
    (asserts! (> expires-in-blocks u0) ERR-ORDER-EXPIRED)
    (asserts! (is-stx-authorized) ERR-INVALID-TOKEN)
    
    ;; Check STX balance
    (asserts! (>= (stx-get-balance tx-sender) amount-in-stx) ERR-INSUFFICIENT-BALANCE)
    
    ;; Lock STX tokens
    (try! (stx-transfer? amount-in-stx tx-sender (as-contract tx-sender)))
    
    ;; Create order
    (map-set orders order-id {
      maker: tx-sender,
      token-in: STX-TOKEN,
      token-out: token-out,
      amount-in: amount-in-stx,
      amount-out: amount-out,
      filled: u0,
      status: "active",
      created-at: current-block,
      expires-at: expires-at
    })
    
    ;; Update user orders
    (map-set user-orders tx-sender (unwrap-panic (as-max-len? (append user-order-list order-id) u100)))
    
    ;; Track locked balance
    (map-set user-locked-balances {user: tx-sender, token: STX-TOKEN} 
      (+ (get-locked-balance tx-sender STX-TOKEN) amount-in-stx))
    
    ;; Increment nonce
    (var-set order-nonce (+ order-id u1))
    
    (print {event: "order-created", order-id: order-id, maker: tx-sender, type: "STX-sell"})
    (ok order-id)
  )
)

(define-public (fill-stx-order (order-id uint) (fill-amount-stx uint))
  (let
    (
      (order-data (unwrap! (map-get? orders order-id) ERR-ORDER-NOT-FOUND))
      (maker (get maker order-data))
      (token-out (get token-out order-data))
      (amount-in (get amount-in order-data))
      (amount-out (get amount-out order-data))
      (filled (get filled order-data))
      (status (get status order-data))
      (expires-at (get expires-at order-data))
      (remaining-amount (- amount-in filled))
      (fill-ratio (/ (* fill-amount-stx u1000000) amount-in))
      (required-token-out (/ (* amount-out fill-ratio) u1000000))
      (platform-fee (/ (* fill-amount-stx (var-get platform-fee-rate)) u10000))
      (maker-receives-stx (- fill-amount-stx platform-fee))
    )
    
    ;; Validations
    (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq status "active") ERR-ORDER-ALREADY-FILLED)
    (asserts! (< block-height expires-at) ERR-ORDER-EXPIRED)
    (asserts! (not (is-eq tx-sender maker)) ERR-SELF-TRADE)
    (asserts! (> fill-amount-stx u0) ERR-INVALID-AMOUNT)
    (asserts! (<= fill-amount-stx remaining-amount) ERR-INVALID-AMOUNT)
    
    ;; For simplicity, this version handles STX-to-STX trades
    ;; In a full implementation, you'd need proper SIP-010 token calls
    (asserts! (>= (stx-get-balance tx-sender) required-token-out) ERR-INSUFFICIENT-BALANCE)
    
    ;; Execute trade - transfer STX from contract to maker
    (try! (as-contract (stx-transfer? maker-receives-stx tx-sender maker)))
    
    ;; Transfer tokens from taker to maker (simplified as STX for this version)
    (try! (stx-transfer? required-token-out tx-sender maker))
    
    ;; Handle platform fee
    (if (> platform-fee u0)
      (try! (as-contract (stx-transfer? platform-fee tx-sender CONTRACT-OWNER)))
      true
    )
    
    ;; Update locked balance
    (map-set user-locked-balances {user: maker, token: STX-TOKEN}
      (- (get-locked-balance maker STX-TOKEN) fill-amount-stx))
    
    ;; Update order
    (let ((new-filled (+ filled fill-amount-stx)))
      (map-set orders order-id (merge order-data {
        filled: new-filled,
        status: (if (is-eq new-filled amount-in) "filled" "active")
      }))
    )
    
    (print {
      event: "order-filled",
      order-id: order-id,
      taker: tx-sender,
      fill-amount: fill-amount-stx,
      maker-receives: maker-receives-stx
    })
    
    (ok true)
  )
)

(define-public (cancel-order (order-id uint))
  (let
    (
      (order-data (unwrap! (map-get? orders order-id) ERR-ORDER-NOT-FOUND))
      (maker (get maker order-data))
      (token-in (get token-in order-data))
      (amount-in (get amount-in order-data))
      (filled (get filled order-data))
      (status (get status order-data))
      (remaining-amount (- amount-in filled))
    )
    
    (asserts! (is-eq tx-sender maker) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq status "active") ERR-ORDER-ALREADY-FILLED)
    
    ;; Return remaining STX to maker
    (if (> remaining-amount u0)
      (begin
        (try! (as-contract (stx-transfer? remaining-amount tx-sender maker)))
        (map-set user-locked-balances {user: maker, token: STX-TOKEN}
          (- (get-locked-balance maker STX-TOKEN) remaining-amount))
      )
      true
    )
    
    ;; Update order status
    (map-set orders order-id (merge order-data {status: "cancelled"}))
    
    (print {event: "order-cancelled", order-id: order-id, maker: maker})
    (ok true)
  )
)

;; Read Functions
(define-read-only (get-order (order-id uint))
  (map-get? orders order-id)
)

(define-read-only (get-user-orders (user principal))
  (default-to (list) (map-get? user-orders user))
)

(define-read-only (get-locked-balance (user principal) (token (string-ascii 12)))
  (default-to u0 (map-get? user-locked-balances {user: user, token: token}))
)

(define-read-only (get-platform-fee-rate)
  (var-get platform-fee-rate)
)

(define-read-only (get-min-order-amount)
  (var-get min-order-amount)
)

(define-read-only (get-order-nonce)
  (var-get order-nonce)
)

(define-read-only (get-contract-balance)
  (stx-get-balance (as-contract tx-sender))
)

(define-read-only (is-contract-paused)
  (var-get contract-paused)
)

;; Admin Functions
(define-public (set-platform-fee-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (<= new-rate u1000) ERR-INVALID-AMOUNT) ;; Max 10%
    (var-set platform-fee-rate new-rate)
    (ok true)
  )
)

(define-public (set-min-order-amount (new-amount uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set min-order-amount new-amount)
    (ok true)
  )
)

(define-public (toggle-contract-pause)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set contract-paused (not (var-get contract-paused)))
    (ok true)
  )
)

(define-public (set-stx-authorized (authorized bool))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set stx-authorized authorized)
    (ok true)
  )
)

;; Emergency withdrawal function
(define-public (emergency-withdraw-stx (amount uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (as-contract (stx-transfer? amount tx-sender CONTRACT-OWNER))
  )
)