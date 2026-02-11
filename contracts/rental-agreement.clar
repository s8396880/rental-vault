;; title: rental-agreement
;; version: 1.0.0
;; summary: Blockchain-verified rental agreements for landlords and tenants
;; description: A comprehensive smart contract system for managing rental agreements,
;; security deposits, payment tracking, and lease termination on-chain to prevent disputes.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-invalid-duration (err u106))
(define-constant err-already-signed (err u107))
(define-constant err-not-active (err u108))
(define-constant err-already-terminated (err u109))
(define-constant err-payment-exists (err u110))
(define-constant err-invalid-params (err u111))

(define-constant status-pending u1)
(define-constant status-active u2)
(define-constant status-terminated u3)
(define-constant status-cancelled u4)

;; data vars
(define-data-var agreement-nonce uint u0)
(define-data-var payment-nonce uint u0)

;; data maps
(define-map rental-agreements
  uint
  {
    landlord: principal,
    tenant: principal,
    property-id: (string-ascii 100),
    monthly-rent: uint,
    security-deposit: uint,
    lease-duration: uint,
    start-block: uint,
    end-block: uint,
    status: uint,
    landlord-signed: bool,
    tenant-signed: bool,
    deposit-paid: bool,
    deposit-amount-held: uint,
    created-at: uint,
    activated-at: uint,
    terminated-at: uint
  }
)

(define-map rental-payments
  uint
  {
    agreement-id: uint,
    payer: principal,
    amount: uint,
    payment-period: uint,
    paid-at: uint,
    confirmed-by-landlord: bool,
    confirmed-by-tenant: bool,
    payment-note: (string-ascii 200)
  }
)

(define-map agreement-payment-count
  uint
  uint
)

(define-map tenant-agreements
  principal
  (list 50 uint)
)

(define-map landlord-agreements
  principal
  (list 50 uint)
)

(define-map termination-requests
  uint
  {
    requested-by: principal,
    requested-at: uint,
    reason: (string-ascii 500),
    approved: bool,
    deposit-returned: bool,
    final-balance: uint
  }
)

;; private functions
(define-private (add-to-tenant-list (tenant principal) (agreement-id uint))
  (let (
    (current-list (default-to (list ) (map-get? tenant-agreements tenant)))
  )
    (map-set tenant-agreements tenant (unwrap-panic (as-max-len? (append current-list agreement-id) u50)))
  )
)

(define-private (add-to-landlord-list (landlord principal) (agreement-id uint))
  (let (
    (current-list (default-to (list ) (map-get? landlord-agreements landlord)))
  )
    (map-set landlord-agreements landlord (unwrap-panic (as-max-len? (append current-list agreement-id) u50)))
  )
)

(define-private (is-party-to-agreement (agreement-id uint) (party principal))
  (match (map-get? rental-agreements agreement-id)
    agreement (or (is-eq (get landlord agreement) party) (is-eq (get tenant agreement) party))
    false
  )
)

(define-private (is-landlord (agreement-id uint) (caller principal))
  (match (map-get? rental-agreements agreement-id)
    agreement (is-eq (get landlord agreement) caller)
    false
  )
)

(define-private (is-tenant (agreement-id uint) (caller principal))
  (match (map-get? rental-agreements agreement-id)
    agreement (is-eq (get tenant agreement) caller)
    false
  )
)

;; public functions
(define-public (create-rental-agreement
  (tenant principal)
  (property-id (string-ascii 100))
  (monthly-rent uint)
  (security-deposit uint)
  (lease-duration uint)
)
  (let (
    (new-id (+ (var-get agreement-nonce) u1))
    (current-block stacks-block-height)
  )
    (asserts! (> monthly-rent u0) err-invalid-amount)
    (asserts! (> security-deposit u0) err-invalid-amount)
    (asserts! (> lease-duration u0) err-invalid-duration)
    (asserts! (not (is-eq tx-sender tenant)) err-invalid-params)
    
    (map-set rental-agreements new-id {
      landlord: tx-sender,
      tenant: tenant,
      property-id: property-id,
      monthly-rent: monthly-rent,
      security-deposit: security-deposit,
      lease-duration: lease-duration,
      start-block: u0,
      end-block: u0,
      status: status-pending,
      landlord-signed: true,
      tenant-signed: false,
      deposit-paid: false,
      deposit-amount-held: u0,
      created-at: current-block,
      activated-at: u0,
      terminated-at: u0
    })
    
    (add-to-landlord-list tx-sender new-id)
    (add-to-tenant-list tenant new-id)
    (var-set agreement-nonce new-id)
    (ok new-id)
  )
)

(define-public (tenant-sign-agreement (agreement-id uint))
  (let (
    (agreement (unwrap! (map-get? rental-agreements agreement-id) err-not-found))
    (current-block stacks-block-height)
  )
    (asserts! (is-eq tx-sender (get tenant agreement)) err-unauthorized)
    (asserts! (is-eq (get status agreement) status-pending) err-invalid-status)
    (asserts! (not (get tenant-signed agreement)) err-already-signed)
    
    (map-set rental-agreements agreement-id
      (merge agreement { tenant-signed: true })
    )
    (ok true)
  )
)

(define-public (activate-agreement (agreement-id uint))
  (let (
    (agreement (unwrap! (map-get? rental-agreements agreement-id) err-not-found))
    (current-block stacks-block-height)
    (end-block (+ current-block (get lease-duration agreement)))
  )
    (asserts! (is-eq tx-sender (get landlord agreement)) err-unauthorized)
    (asserts! (is-eq (get status agreement) status-pending) err-invalid-status)
    (asserts! (get landlord-signed agreement) err-unauthorized)
    (asserts! (get tenant-signed agreement) err-unauthorized)
    
    (map-set rental-agreements agreement-id
      (merge agreement {
        status: status-active,
        start-block: current-block,
        end-block: end-block,
        activated-at: current-block
      })
    )
    (ok true)
  )
)

(define-public (record-deposit-payment (agreement-id uint) (amount uint))
  (let (
    (agreement (unwrap! (map-get? rental-agreements agreement-id) err-not-found))
  )
    (asserts! (is-eq tx-sender (get tenant agreement)) err-unauthorized)
    (asserts! (is-eq amount (get security-deposit agreement)) err-invalid-amount)
    (asserts! (not (get deposit-paid agreement)) err-already-exists)
    
    (map-set rental-agreements agreement-id
      (merge agreement {
        deposit-paid: true,
        deposit-amount-held: amount
      })
    )
    (ok true)
  )
)

(define-public (submit-rent-payment
  (agreement-id uint)
  (amount uint)
  (payment-period uint)
  (note (string-ascii 200))
)
  (let (
    (agreement (unwrap! (map-get? rental-agreements agreement-id) err-not-found))
    (new-payment-id (+ (var-get payment-nonce) u1))
    (current-block stacks-block-height)
  )
    (asserts! (is-eq tx-sender (get tenant agreement)) err-unauthorized)
    (asserts! (is-eq (get status agreement) status-active) err-not-active)
    (asserts! (>= amount (get monthly-rent agreement)) err-invalid-amount)
    
    (map-set rental-payments new-payment-id {
      agreement-id: agreement-id,
      payer: tx-sender,
      amount: amount,
      payment-period: payment-period,
      paid-at: current-block,
      confirmed-by-landlord: false,
      confirmed-by-tenant: true,
      payment-note: note
    })
    
    (map-set agreement-payment-count agreement-id
      (+ (default-to u0 (map-get? agreement-payment-count agreement-id)) u1)
    )
    
    (var-set payment-nonce new-payment-id)
    (ok new-payment-id)
  )
)

(define-public (confirm-payment (payment-id uint))
  (let (
    (payment (unwrap! (map-get? rental-payments payment-id) err-not-found))
    (agreement (unwrap! (map-get? rental-agreements (get agreement-id payment)) err-not-found))
  )
    (asserts! (is-eq tx-sender (get landlord agreement)) err-unauthorized)
    
    (map-set rental-payments payment-id
      (merge payment { confirmed-by-landlord: true })
    )
    (ok true)
  )
)

(define-public (request-termination
  (agreement-id uint)
  (reason (string-ascii 500))
)
  (let (
    (agreement (unwrap! (map-get? rental-agreements agreement-id) err-not-found))
    (current-block stacks-block-height)
  )
    (asserts! (is-party-to-agreement agreement-id tx-sender) err-unauthorized)
    (asserts! (is-eq (get status agreement) status-active) err-not-active)
    
    (map-set termination-requests agreement-id {
      requested-by: tx-sender,
      requested-at: current-block,
      reason: reason,
      approved: false,
      deposit-returned: false,
      final-balance: u0
    })
    (ok true)
  )
)

(define-public (approve-termination (agreement-id uint) (return-deposit bool))
  (let (
    (agreement (unwrap! (map-get? rental-agreements agreement-id) err-not-found))
    (termination (unwrap! (map-get? termination-requests agreement-id) err-not-found))
    (current-block stacks-block-height)
    (deposit-return-amount (if return-deposit (get deposit-amount-held agreement) u0))
  )
    (asserts! (is-party-to-agreement agreement-id tx-sender) err-unauthorized)
    (asserts! (is-eq (get status agreement) status-active) err-not-active)
    (asserts! (not (is-eq tx-sender (get requested-by termination))) err-unauthorized)
    
    (map-set rental-agreements agreement-id
      (merge agreement {
        status: status-terminated,
        terminated-at: current-block,
        deposit-amount-held: (if return-deposit u0 (get deposit-amount-held agreement))
      })
    )
    
    (map-set termination-requests agreement-id
      (merge termination {
        approved: true,
        deposit-returned: return-deposit,
        final-balance: deposit-return-amount
      })
    )
    (ok true)
  )
)

(define-public (cancel-agreement (agreement-id uint))
  (let (
    (agreement (unwrap! (map-get? rental-agreements agreement-id) err-not-found))
    (current-block stacks-block-height)
  )
    (asserts! (is-eq tx-sender (get landlord agreement)) err-unauthorized)
    (asserts! (is-eq (get status agreement) status-pending) err-invalid-status)
    
    (map-set rental-agreements agreement-id
      (merge agreement {
        status: status-cancelled,
        terminated-at: current-block
      })
    )
    (ok true)
  )
)

;; read only functions
(define-read-only (get-agreement (agreement-id uint))
  (ok (map-get? rental-agreements agreement-id))
)

(define-read-only (get-payment (payment-id uint))
  (ok (map-get? rental-payments payment-id))
)

(define-read-only (get-termination-request (agreement-id uint))
  (ok (map-get? termination-requests agreement-id))
)

(define-read-only (get-tenant-agreements (tenant principal))
  (ok (map-get? tenant-agreements tenant))
)

(define-read-only (get-landlord-agreements (landlord principal))
  (ok (map-get? landlord-agreements landlord))
)

(define-read-only (get-payment-count (agreement-id uint))
  (ok (default-to u0 (map-get? agreement-payment-count agreement-id)))
)

(define-read-only (get-agreement-status (agreement-id uint))
  (match (map-get? rental-agreements agreement-id)
    agreement (ok (get status agreement))
    err-not-found
  )
)

(define-read-only (is-agreement-active (agreement-id uint))
  (match (map-get? rental-agreements agreement-id)
    agreement (ok (is-eq (get status agreement) status-active))
    err-not-found
  )
)

(define-read-only (get-deposit-status (agreement-id uint))
  (match (map-get? rental-agreements agreement-id)
    agreement (ok {
      deposit-paid: (get deposit-paid agreement),
      deposit-amount: (get deposit-amount-held agreement)
    })
    err-not-found
  )
)

(define-read-only (verify-signatures (agreement-id uint))
  (match (map-get? rental-agreements agreement-id)
    agreement (ok {
      landlord-signed: (get landlord-signed agreement),
      tenant-signed: (get tenant-signed agreement),
      both-signed: (and (get landlord-signed agreement) (get tenant-signed agreement))
    })
    err-not-found
  )
)

(define-read-only (get-lease-details (agreement-id uint))
  (match (map-get? rental-agreements agreement-id)
    agreement (ok {
      monthly-rent: (get monthly-rent agreement),
      security-deposit: (get security-deposit agreement),
      lease-duration: (get lease-duration agreement),
      start-block: (get start-block agreement),
      end-block: (get end-block agreement)
    })
    err-not-found
  )
)

(define-read-only (get-agreement-nonce)
  (ok (var-get agreement-nonce))
)

(define-read-only (get-payment-nonce)
  (ok (var-get payment-nonce))
)

