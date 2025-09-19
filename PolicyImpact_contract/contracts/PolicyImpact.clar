
;; title: PolicyImpact
;; version: 1.0.0
;; summary: A synthetic assets smart contract tracking government policy changes and regulatory environment effects
;; description: This contract manages synthetic assets whose values are tied to policy impact scores,
;;              allowing users to create and trade assets that reflect regulatory environment changes

;; traits
(define-trait asset-trait
  (
    (get-balance (principal) (response uint uint))
    (transfer (uint principal principal) (response bool uint))
  )
)

;; token definitions
(define-fungible-token policy-impact-token)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-policy-not-found (err u104))
(define-constant err-asset-not-found (err u105))
(define-constant err-invalid-policy-score (err u106))

;; data vars
(define-data-var contract-admin principal contract-owner)
(define-data-var total-policies uint u0)
(define-data-var total-assets uint u0)

;; data maps
(define-map policies
  { policy-id: uint }
  {
    name: (string-ascii 64),
    description: (string-ascii 256),
    impact-score: uint,
    last-updated: uint,
    created-by: principal,
    active: bool
  }
)

(define-map synthetic-assets
  { asset-id: uint }
  {
    name: (string-ascii 64),
    policy-id: uint,
    base-value: uint,
    current-multiplier: uint,
    total-supply: uint,
    created-by: principal,
    active: bool
  }
)

(define-map asset-balances
  { asset-id: uint, holder: principal }
  { balance: uint }
)

(define-map authorized-updaters
  { updater: principal }
  { authorized: bool }
)

;; public functions

;; Admin function to set contract admin
(define-public (set-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) err-owner-only)
    (ok (var-set contract-admin new-admin))
  )
)

;; Authorize policy updaters
(define-public (authorize-updater (updater principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) err-owner-only)
    (ok (map-set authorized-updaters { updater: updater } { authorized: true }))
  )
)

;; Revoke updater authorization
(define-public (revoke-updater (updater principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) err-owner-only)
    (ok (map-set authorized-updaters { updater: updater } { authorized: false }))
  )
)

;; Create a new policy
(define-public (create-policy (name (string-ascii 64)) (description (string-ascii 256)) (initial-score uint))
  (let
    (
      (policy-id (+ (var-get total-policies) u1))
    )
    (begin
      (asserts! (or (is-eq tx-sender (var-get contract-admin)) (is-authorized-updater tx-sender)) err-not-authorized)
      (asserts! (and (>= initial-score u0) (<= initial-score u100)) err-invalid-policy-score)
      (map-set policies
        { policy-id: policy-id }
        {
          name: name,
          description: description,
          impact-score: initial-score,
          last-updated: block-height,
          created-by: tx-sender,
          active: true
        }
      )
      (var-set total-policies policy-id)
      (ok policy-id)
    )
  )
)

;; Update policy impact score
(define-public (update-policy-score (policy-id uint) (new-score uint))
  (let
    (
      (policy (unwrap! (map-get? policies { policy-id: policy-id }) err-policy-not-found))
    )
    (begin
      (asserts! (or (is-eq tx-sender (var-get contract-admin)) (is-authorized-updater tx-sender)) err-not-authorized)
      (asserts! (and (>= new-score u0) (<= new-score u100)) err-invalid-policy-score)
      (asserts! (get active policy) err-policy-not-found)
      (map-set policies
        { policy-id: policy-id }
        (merge policy { impact-score: new-score, last-updated: block-height })
      )
      (ok true)
    )
  )
)

;; Create synthetic asset tied to a policy
(define-public (create-synthetic-asset (name (string-ascii 64)) (policy-id uint) (base-value uint) (initial-supply uint))
  (let
    (
      (asset-id (+ (var-get total-assets) u1))
      (policy (unwrap! (map-get? policies { policy-id: policy-id }) err-policy-not-found))
    )
    (begin
      (asserts! (> initial-supply u0) err-invalid-amount)
      (asserts! (> base-value u0) err-invalid-amount)
      (asserts! (get active policy) err-policy-not-found)
      (map-set synthetic-assets
        { asset-id: asset-id }
        {
          name: name,
          policy-id: policy-id,
          base-value: base-value,
          current-multiplier: u100, ;; 100 = 1.0x multiplier
          total-supply: initial-supply,
          created-by: tx-sender,
          active: true
        }
      )
      (map-set asset-balances
        { asset-id: asset-id, holder: tx-sender }
        { balance: initial-supply }
      )
      (var-set total-assets asset-id)
      (ok asset-id)
    )
  )
)

;; Transfer synthetic asset
(define-public (transfer-asset (asset-id uint) (amount uint) (recipient principal))
  (let
    (
      (sender-balance (default-to u0 (get balance (map-get? asset-balances { asset-id: asset-id, holder: tx-sender }))))
      (recipient-balance (default-to u0 (get balance (map-get? asset-balances { asset-id: asset-id, holder: recipient }))))
      (asset (unwrap! (map-get? synthetic-assets { asset-id: asset-id }) err-asset-not-found))
    )
    (begin
      (asserts! (>= sender-balance amount) err-insufficient-balance)
      (asserts! (> amount u0) err-invalid-amount)
      (asserts! (get active asset) err-asset-not-found)
      (map-set asset-balances
        { asset-id: asset-id, holder: tx-sender }
        { balance: (- sender-balance amount) }
      )
      (map-set asset-balances
        { asset-id: asset-id, holder: recipient }
        { balance: (+ recipient-balance amount) }
      )
      (ok true)
    )
  )
)

;; Update asset multiplier based on policy impact
(define-public (update-asset-multiplier (asset-id uint))
  (let
    (
      (asset (unwrap! (map-get? synthetic-assets { asset-id: asset-id }) err-asset-not-found))
      (policy (unwrap! (map-get? policies { policy-id: (get policy-id asset) }) err-policy-not-found))
      (impact-score (get impact-score policy))
      (new-multiplier (+ u50 impact-score)) ;; Range: 50-150 (0.5x to 1.5x multiplier)
    )
    (begin
      (asserts! (or (is-eq tx-sender (var-get contract-admin)) (is-authorized-updater tx-sender)) err-not-authorized)
      (asserts! (get active asset) err-asset-not-found)
      (map-set synthetic-assets
        { asset-id: asset-id }
        (merge asset { current-multiplier: new-multiplier })
      )
      (ok new-multiplier)
    )
  )
)

;; read only functions

;; Get policy details
(define-read-only (get-policy (policy-id uint))
  (map-get? policies { policy-id: policy-id })
)

;; Get synthetic asset details
(define-read-only (get-synthetic-asset (asset-id uint))
  (map-get? synthetic-assets { asset-id: asset-id })
)

;; Get asset balance for a holder
(define-read-only (get-asset-balance (asset-id uint) (holder principal))
  (default-to u0 (get balance (map-get? asset-balances { asset-id: asset-id, holder: holder })))
)

;; Calculate current asset value
(define-read-only (get-asset-value (asset-id uint))
  (match (map-get? synthetic-assets { asset-id: asset-id })
    asset (some (* (get base-value asset) (get current-multiplier asset)))
    none
  )
)

;; Get total number of policies
(define-read-only (get-total-policies)
  (var-get total-policies)
)

;; Get total number of assets
(define-read-only (get-total-assets)
  (var-get total-assets)
)

;; Check if user is authorized updater
(define-read-only (is-authorized-updater (user principal))
  (default-to false (get authorized (map-get? authorized-updaters { updater: user })))
)

;; Get contract admin
(define-read-only (get-admin)
  (var-get contract-admin)
)

;; private functions

;; Helper function to validate policy score range
(define-private (is-valid-score (score uint))
  (and (>= score u0) (<= score u100))
)
