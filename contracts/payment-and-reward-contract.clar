;; Payment and Reward Contract
;; Handles EV charging payments and rewards energy contributors in the network

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-insufficient-balance (err u201))
(define-constant err-invalid-amount (err u202))
(define-constant err-payment-not-found (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-already-claimed (err u205))
(define-constant err-session-not-found (err u206))
(define-constant err-invalid-session (err u207))

;; Minimum amounts
(define-constant min-payment-amount u1000)
(define-constant min-reward-amount u100)

;; Reward rate (10% of payment goes to energy contributor)
(define-constant reward-rate u10)
(define-constant reward-divisor u100)

;; Data Variables
(define-data-var payment-id-nonce uint u0)
(define-data-var total-payments-processed uint u0)
(define-data-var total-rewards-distributed uint u0)

;; Data Maps

(define-map user-balances
  { user: principal }
  { balance: uint }
)

(define-map charging-sessions
  { session-id: uint }
  {
    user: principal,
    station-id: uint,
    energy-consumed: uint,
    payment-amount: uint,
    start-block: uint,
    end-block: uint,
    is-active: bool,
    is-paid: bool
  }
)

(define-map payments
  { payment-id: uint }
  {
    payer: principal,
    recipient: principal,
    amount: uint,
    session-id: uint,
    timestamp: uint,
    payment-type: (string-ascii 20)
  }
)

(define-map rewards
  { user: principal, session-id: uint }
  {
    amount: uint,
    claimed: bool,
    claim-block: uint
  }
)

(define-map user-session-count
  { user: principal }
  { count: uint }
)

(define-map energy-contributions
  { contributor: principal }
  {
    total-energy: uint,
    total-rewards: uint,
    contribution-count: uint
  }
)

;; Read-only functions

(define-read-only (get-balance (user principal))
  (default-to { balance: u0 } (map-get? user-balances { user: user }))
)

(define-read-only (get-charging-session (session-id uint))
  (map-get? charging-sessions { session-id: session-id })
)

(define-read-only (get-payment (payment-id uint))
  (map-get? payments { payment-id: payment-id })
)

(define-read-only (get-reward (user principal) (session-id uint))
  (map-get? rewards { user: user, session-id: session-id })
)

(define-read-only (get-user-session-count (user principal))
  (default-to { count: u0 } (map-get? user-session-count { user: user }))
)

(define-read-only (get-energy-contribution (contributor principal))
  (default-to 
    { total-energy: u0, total-rewards: u0, contribution-count: u0 }
    (map-get? energy-contributions { contributor: contributor })
  )
)

(define-read-only (get-total-payments-processed)
  (ok (var-get total-payments-processed))
)

(define-read-only (get-total-rewards-distributed)
  (ok (var-get total-rewards-distributed))
)

(define-read-only (calculate-reward-amount (payment-amount uint))
  (ok (/ (* payment-amount reward-rate) reward-divisor))
)

;; Public functions

(define-public (deposit (amount uint))
  (let
    (
      (current-balance (get balance (get-balance tx-sender)))
    )
    ;; Validate amount
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update balance
    (map-set user-balances
      { user: tx-sender }
      { balance: (+ current-balance amount) }
    )
    
    (ok true)
  )
)

(define-public (withdraw (amount uint))
  (let
    (
      (current-balance (get balance (get-balance tx-sender)))
    )
    ;; Validate amount
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= current-balance amount) err-insufficient-balance)
    
    ;; Update balance
    (map-set user-balances
      { user: tx-sender }
      { balance: (- current-balance amount) }
    )
    
    ;; Transfer STX from contract
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
    
    (ok true)
  )
)

(define-public (start-charging-session (station-id uint))
  (let
    (
      (session-id (var-get payment-id-nonce))
      (user-sessions (get count (get-user-session-count tx-sender)))
    )
    ;; Create charging session
    (map-set charging-sessions
      { session-id: session-id }
      {
        user: tx-sender,
        station-id: station-id,
        energy-consumed: u0,
        payment-amount: u0,
        start-block: stacks-block-height,
        end-block: u0,
        is-active: true,
        is-paid: false
      }
    )
    
    ;; Update user session count
    (map-set user-session-count
      { user: tx-sender }
      { count: (+ user-sessions u1) }
    )
    
    ;; Increment nonce
    (var-set payment-id-nonce (+ session-id u1))
    
    (ok session-id)
  )
)

(define-public (end-charging-session (session-id uint) (energy-consumed uint))
  (let
    (
      (session (unwrap! (map-get? charging-sessions { session-id: session-id }) err-session-not-found))
    )
    ;; Verify ownership and active status
    (asserts! (is-eq (get user session) tx-sender) err-unauthorized)
    (asserts! (get is-active session) err-invalid-session)
    
    ;; Update session
    (map-set charging-sessions
      { session-id: session-id }
      (merge session {
        energy-consumed: energy-consumed,
        end-block: stacks-block-height,
        is-active: false
      })
    )
    
    (ok true)
  )
)

(define-public (process-payment (session-id uint) (station-owner principal) (amount uint))
  (let
    (
      (session (unwrap! (map-get? charging-sessions { session-id: session-id }) err-session-not-found))
      (payer-balance (get balance (get-balance tx-sender)))
      (recipient-balance (get balance (get-balance station-owner)))
      (reward-amount (/ (* amount reward-rate) reward-divisor))
      (payment-to-owner (- amount reward-amount))
      (new-payment-id (var-get total-payments-processed))
    )
    ;; Validate payment
    (asserts! (is-eq (get user session) tx-sender) err-unauthorized)
    (asserts! (not (get is-paid session)) err-already-claimed)
    (asserts! (>= amount min-payment-amount) err-invalid-amount)
    (asserts! (>= payer-balance amount) err-insufficient-balance)
    
    ;; Update balances
    (map-set user-balances
      { user: tx-sender }
      { balance: (- payer-balance amount) }
    )
    
    (map-set user-balances
      { user: station-owner }
      { balance: (+ recipient-balance payment-to-owner) }
    )
    
    ;; Create payment record
    (map-set payments
      { payment-id: new-payment-id }
      {
        payer: tx-sender,
        recipient: station-owner,
        amount: amount,
        session-id: session-id,
        timestamp: stacks-block-height,
        payment-type: "charging-fee"
      }
    )
    
    ;; Create reward record
    (map-set rewards
      { user: station-owner, session-id: session-id }
      {
        amount: reward-amount,
        claimed: false,
        claim-block: u0
      }
    )
    
    ;; Update session payment status
    (map-set charging-sessions
      { session-id: session-id }
      (merge session { is-paid: true, payment-amount: amount })
    )
    
    ;; Update statistics
    (var-set total-payments-processed (+ new-payment-id u1))
    
    (ok true)
  )
)

(define-public (claim-reward (session-id uint))
  (let
    (
      (reward (unwrap! (map-get? rewards { user: tx-sender, session-id: session-id }) err-payment-not-found))
      (current-balance (get balance (get-balance tx-sender)))
      (contribution (get-energy-contribution tx-sender))
    )
    ;; Validate reward
    (asserts! (not (get claimed reward)) err-already-claimed)
    (asserts! (>= (get amount reward) min-reward-amount) err-invalid-amount)
    
    ;; Update reward status
    (map-set rewards
      { user: tx-sender, session-id: session-id }
      (merge reward { claimed: true, claim-block: stacks-block-height })
    )
    
    ;; Update balance
    (map-set user-balances
      { user: tx-sender }
      { balance: (+ current-balance (get amount reward)) }
    )
    
    ;; Update contribution stats
    (map-set energy-contributions
      { contributor: tx-sender }
      {
        total-energy: (get total-energy contribution),
        total-rewards: (+ (get total-rewards contribution) (get amount reward)),
        contribution-count: (+ (get contribution-count contribution) u1)
      }
    )
    
    ;; Update global rewards distributed
    (var-set total-rewards-distributed 
      (+ (var-get total-rewards-distributed) (get amount reward))
    )
    
    (ok true)
  )
)

;; title: payment-and-reward-contract
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

