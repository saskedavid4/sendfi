;; title: SendFi Core - Borderless Micro-Remittance Contract
;; version: 1.0.0
;; summary: Peer-to-peer micro-remittance system with low fees
;; description: Enables borderless money transfers with minimal fees and instant settlement

;; Error constants
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-INSUFFICIENT-BALANCE (err u101))
(define-constant ERR-INVALID-AMOUNT (err u102))
(define-constant ERR-USER-NOT-FOUND (err u103))
(define-constant ERR-DAILY-LIMIT-EXCEEDED (err u104))
(define-constant ERR-SELF-TRANSFER (err u105))
(define-constant ERR-USER-ALREADY-EXISTS (err u106))
(define-constant ERR-INVALID-FEE (err u107))
(define-constant ERR-TRANSFER-FAILED (err u108))

;; Fee structure constants (in basis points: 10 = 0.1%, 30 = 0.3%, 50 = 0.5%)
(define-constant FEE-MICRO u10)     ;; 0.1% for amounts < 100 STX
(define-constant FEE-SMALL u30)     ;; 0.3% for amounts 100-1000 STX
(define-constant FEE-REGULAR u50)   ;; 0.5% for amounts > 1000 STX
(define-constant MIN-FEE u1000000)  ;; 0.01 STX minimum fee
(define-constant BASIS-POINTS u10000)

;; Transfer amount thresholds (in microSTX)
(define-constant MICRO-THRESHOLD u100000000)  ;; 100 STX
(define-constant SMALL-THRESHOLD u1000000000) ;; 1000 STX

;; Default daily limits (in microSTX)
(define-constant DEFAULT-DAILY-LIMIT u10000000000) ;; 10,000 STX
(define-constant VERIFIED-DAILY-LIMIT u50000000000) ;; 50,000 STX
(define-constant PREMIUM-DAILY-LIMIT u100000000000) ;; 100,000 STX

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Data variables
(define-data-var total-fees-collected uint u0)
(define-data-var total-transfers uint u0)
(define-data-var total-volume uint u0)
(define-data-var platform-active bool true)

;; User profile structure
(define-map users
  principal
  {
    name: (string-ascii 50),
    email: (string-ascii 100),
    registered-at: uint,
    verified: bool,
    daily-limit: uint,
    total-sent: uint,
    total-received: uint,
    last-activity: uint
  }
)

;; Daily usage tracking
(define-map daily-usage
  { user: principal, day: uint }
  uint
)

;; Transfer history
(define-map transfers
  uint
  {
    from: principal,
    to: principal,
    amount: uint,
    fee: uint,
    timestamp: uint,
    transfer-id: uint
  }
)

;; User transfer history (for quick lookups)
(define-map user-transfers
  { user: principal, transfer-index: uint }
  uint
)

;; Transfer counters for each user
(define-map user-transfer-count
  principal
  uint
)

;; Global transfer counter
(define-data-var next-transfer-id uint u1)

;; Public functions

;; Register a new user
(define-public (register-user (name (string-ascii 50)) (email (string-ascii 100)))
  (let (
    (caller tx-sender)
    (existing-user (map-get? users caller))
  )
    (asserts! (var-get platform-active) ERR-UNAUTHORIZED)
    (asserts! (is-none existing-user) ERR-USER-ALREADY-EXISTS)
    (asserts! (> (len name) u0) ERR-INVALID-AMOUNT)
    (asserts! (> (len email) u0) ERR-INVALID-AMOUNT)
    
    (map-set users caller {
      name: name,
      email: email,
      registered-at: stacks-block-height,
      verified: false,
      daily-limit: DEFAULT-DAILY-LIMIT,
      total-sent: u0,
      total-received: u0,
      last-activity: stacks-block-height
    })
    
    (map-set user-transfer-count caller u0)
    (ok true)
  )
)

;; Send remittance to another user
(define-public (send-remittance (recipient principal) (amount uint))
  (let (
    (sender tx-sender)
    (fee (unwrap! (calculate-fee amount) ERR-INVALID-FEE))
    (total-amount (+ amount fee))
    (current-day (/ stacks-block-height u144)) ;; Approximate day calculation
    (daily-used (default-to u0 (map-get? daily-usage { user: sender, day: current-day })))
    (sender-profile (unwrap! (map-get? users sender) ERR-USER-NOT-FOUND))
    (recipient-profile (unwrap! (map-get? users recipient) ERR-USER-NOT-FOUND))
    (sender-balance (stx-get-balance sender))
    (transfer-id (var-get next-transfer-id))
    (sender-transfer-count (default-to u0 (map-get? user-transfer-count sender)))
  )
    (asserts! (var-get platform-active) ERR-UNAUTHORIZED)
    (asserts! (not (is-eq sender recipient)) ERR-SELF-TRANSFER)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (>= sender-balance total-amount) ERR-INSUFFICIENT-BALANCE)
    (asserts! (<= (+ daily-used amount) (get daily-limit sender-profile)) ERR-DAILY-LIMIT-EXCEEDED)
    
    ;; Execute the transfer
    (unwrap! (stx-transfer? amount sender recipient) ERR-TRANSFER-FAILED)
    (unwrap! (stx-transfer? fee sender CONTRACT-OWNER) ERR-TRANSFER-FAILED)
    
    ;; Update daily usage
    (map-set daily-usage { user: sender, day: current-day } (+ daily-used amount))
    
    ;; Update user profiles
    (map-set users sender (merge sender-profile {
      total-sent: (+ (get total-sent sender-profile) amount),
      last-activity: stacks-block-height
    }))
    
    (map-set users recipient (merge recipient-profile {
      total-received: (+ (get total-received recipient-profile) amount),
      last-activity: stacks-block-height
    }))
    
    ;; Record transfer
    (map-set transfers transfer-id {
      from: sender,
      to: recipient,
      amount: amount,
      fee: fee,
      timestamp: stacks-block-height,
      transfer-id: transfer-id
    })
    
    ;; Update user transfer history
    (map-set user-transfers { user: sender, transfer-index: sender-transfer-count } transfer-id)
    (map-set user-transfer-count sender (+ sender-transfer-count u1))
    
    ;; Update global statistics
    (var-set total-fees-collected (+ (var-get total-fees-collected) fee))
    (var-set total-transfers (+ (var-get total-transfers) u1))
    (var-set total-volume (+ (var-get total-volume) amount))
    (var-set next-transfer-id (+ transfer-id u1))
    
    (ok transfer-id)
  )
)

;; Update user's daily limit (admin function)
(define-public (update-daily-limit (user principal) (new-limit uint))
  (let (
    (caller tx-sender)
    (user-profile (unwrap! (map-get? users user) ERR-USER-NOT-FOUND))
  )
    (asserts! (is-eq caller CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (> new-limit u0) ERR-INVALID-AMOUNT)
    
    (map-set users user (merge user-profile { daily-limit: new-limit }))
    (ok true)
  )
)

;; Verify user (admin function)
(define-public (verify-user (user principal))
  (let (
    (caller tx-sender)
    (user-profile (unwrap! (map-get? users user) ERR-USER-NOT-FOUND))
  )
    (asserts! (is-eq caller CONTRACT-OWNER) ERR-UNAUTHORIZED)
    
    (map-set users user (merge user-profile {
      verified: true,
      daily-limit: VERIFIED-DAILY-LIMIT
    }))
    (ok true)
  )
)

;; Toggle platform status (admin function)
(define-public (toggle-platform-status)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (var-set platform-active (not (var-get platform-active)))
    (ok (var-get platform-active))
  )
)

;; Withdraw collected fees (admin function)
(define-public (withdraw-fees (amount uint))
  (let (
    (caller tx-sender)
    (contract-balance (stx-get-balance (as-contract tx-sender)))
  )
    (asserts! (is-eq caller CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (<= amount contract-balance) ERR-INSUFFICIENT-BALANCE)
    
    (as-contract (stx-transfer? amount tx-sender CONTRACT-OWNER))
  )
)

;; Read-only functions

;; Get user profile
(define-read-only (get-user-profile (user principal))
  (map-get? users user)
)

;; Get user's STX balance
(define-read-only (get-user-balance (user principal))
  (stx-get-balance user)
)

;; Calculate fee for a given amount
(define-read-only (calculate-fee (amount uint))
  (let (
    (fee-rate (if (< amount MICRO-THRESHOLD)
                  FEE-MICRO
                  (if (< amount SMALL-THRESHOLD)
                      FEE-SMALL
                      FEE-REGULAR)))
    (calculated-fee (/ (* amount fee-rate) BASIS-POINTS))
  )
    (ok (if (> calculated-fee MIN-FEE) calculated-fee MIN-FEE))
  )
)

;; Get daily usage for a user
(define-read-only (get-daily-usage (user principal))
  (let (
    (current-day (/ stacks-block-height u144))
  )
    (default-to u0 (map-get? daily-usage { user: user, day: current-day }))
  )
)

;; Get transfer details
(define-read-only (get-transfer (transfer-id uint))
  (map-get? transfers transfer-id)
)

;; Get user's transfer count
(define-read-only (get-user-transfer-count (user principal))
  (default-to u0 (map-get? user-transfer-count user))
)

;; Get user's transfer by index
(define-read-only (get-user-transfer-by-index (user principal) (index uint))
  (match (map-get? user-transfers { user: user, transfer-index: index })
    transfer-id (map-get? transfers transfer-id)
    none
  )
)

;; Get platform statistics
(define-read-only (get-platform-stats)
  {
    total-fees-collected: (var-get total-fees-collected),
    total-transfers: (var-get total-transfers),
    total-volume: (var-get total-volume),
    platform-active: (var-get platform-active),
    next-transfer-id: (var-get next-transfer-id)
  }
)

;; Check if user exists
(define-read-only (user-exists (user principal))
  (is-some (map-get? users user))
)

;; Get remaining daily limit for user
(define-read-only (get-remaining-daily-limit (user principal))
  (let (
    (user-profile (unwrap! (map-get? users user) (err u0)))
    (current-day (/ stacks-block-height u144))
    (daily-used (default-to u0 (map-get? daily-usage { user: user, day: current-day })))
  )
    (ok (if (>= (get daily-limit user-profile) daily-used)
            (- (get daily-limit user-profile) daily-used)
            u0))
  )
)

;; Get contract balance
(define-read-only (get-contract-balance)
  (stx-get-balance (as-contract tx-sender))
)
