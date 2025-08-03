;; AuditAid Smart Contract
;; A decentralized platform for code auditing services

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-insufficient-payment (err u104))
(define-constant err-already-exists (err u105))
(define-constant err-invalid-input (err u106))

;; Data Variables
(define-data-var next-audit-id uint u1)
(define-data-var platform-fee-percentage uint u5) ;; 5% platform fee
(define-data-var min-audit-fee uint u1000000) ;; 1 STX minimum

;; Data Maps
(define-map audit-requests 
  uint 
  {
    client: principal,
    code-hash: (buff 32),
    description: (string-ascii 500),
    reward: uint,
    status: (string-ascii 20),
    created-at: uint,
    deadline: uint
  }
)

(define-map audit-assignments
  uint
  {
    auditor: principal,
    assigned-at: uint,
    estimated-completion: uint
  }
)

(define-map audit-results
  uint
  {
    findings: (string-ascii 2000),
    severity-score: uint,
    recommendations: (string-ascii 1000),
    completed-at: uint,
    approved: bool
  }
)

(define-map auditor-profiles
  principal
  {
    reputation-score: uint,
    total-audits: uint,
    successful-audits: uint,
    specializations: (list 5 (string-ascii 50)),
    is-verified: bool
  }
)

(define-map client-ratings
  { audit-id: uint, rater: principal }
  { rating: uint, feedback: (string-ascii 300) }
)

;; Read-only functions

(define-read-only (get-audit-request (audit-id uint))
  (map-get? audit-requests audit-id)
)

(define-read-only (get-audit-assignment (audit-id uint))
  (map-get? audit-assignments audit-id)
)

(define-read-only (get-audit-result (audit-id uint))
  (map-get? audit-results audit-id)
)

(define-read-only (get-auditor-profile (auditor principal))
  (map-get? auditor-profiles auditor)
)

(define-read-only (get-client-rating (audit-id uint) (rater principal))
  (map-get? client-ratings { audit-id: audit-id, rater: rater })
)

(define-read-only (get-next-audit-id)
  (var-get next-audit-id)
)

(define-read-only (get-platform-fee-percentage)
  (var-get platform-fee-percentage)
)

(define-read-only (get-min-audit-fee)
  (var-get min-audit-fee)
)

(define-read-only (calculate-platform-fee (amount uint))
  (/ (* amount (var-get platform-fee-percentage)) u100)
)

;; Public functions

(define-public (create-audit-request 
  (code-hash (buff 32))
  (description (string-ascii 500))
  (reward uint)
  (deadline uint)
)
  (let
    (
      (audit-id (var-get next-audit-id))
      (current-time stacks-block-height)
    )
    (asserts! (>= reward (var-get min-audit-fee)) err-insufficient-payment)
    (asserts! (> deadline current-time) err-invalid-input)
    (asserts! (> (len description) u0) err-invalid-input)
    
    ;; Transfer reward to contract
    (try! (stx-transfer? reward tx-sender (as-contract tx-sender)))
    
    ;; Store audit request
    (map-set audit-requests audit-id
      {
        client: tx-sender,
        code-hash: code-hash,
        description: description,
        reward: reward,
        status: "pending",
        created-at: current-time,
        deadline: deadline
      }
    )
    
    ;; Increment audit ID counter
    (var-set next-audit-id (+ audit-id u1))
    
    (ok audit-id)
  )
)

(define-public (register-auditor 
  (specializations (list 5 (string-ascii 50)))
)
  (begin
    (asserts! (is-none (map-get? auditor-profiles tx-sender)) err-already-exists)
    (asserts! (> (len specializations) u0) err-invalid-input)
    
    (map-set auditor-profiles tx-sender
      {
        reputation-score: u100,
        total-audits: u0,
        successful-audits: u0,
        specializations: specializations,
        is-verified: false
      }
    )
    
    (ok true)
  )
)

(define-public (apply-for-audit (audit-id uint) (estimated-completion uint))
  (let
    (
      (audit-request (unwrap! (map-get? audit-requests audit-id) err-not-found))
      (auditor-profile (unwrap! (map-get? auditor-profiles tx-sender) err-unauthorized))
      (current-time stacks-block-height)
    )
    (asserts! (is-eq (get status audit-request) "pending") err-invalid-status)
    (asserts! (> estimated-completion current-time) err-invalid-input)
    (asserts! (is-none (map-get? audit-assignments audit-id)) err-already-exists)
    
    ;; Assign auditor
    (map-set audit-assignments audit-id
      {
        auditor: tx-sender,
        assigned-at: current-time,
        estimated-completion: estimated-completion
      }
    )
    
    ;; Update audit status
    (map-set audit-requests audit-id
      (merge audit-request { status: "assigned" })
    )
    
    (ok true)
  )
)

(define-public (submit-audit-result
  (audit-id uint)
  (findings (string-ascii 2000))
  (severity-score uint)
  (recommendations (string-ascii 1000))
)
  (let
    (
      (audit-request (unwrap! (map-get? audit-requests audit-id) err-not-found))
      (assignment (unwrap! (map-get? audit-assignments audit-id) err-not-found))
      (current-time stacks-block-height)
    )
    (asserts! (is-eq (get auditor assignment) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status audit-request) "assigned") err-invalid-status)
    (asserts! (> (len findings) u0) err-invalid-input)
    (asserts! (<= severity-score u10) err-invalid-input)
    
    ;; Store audit results
    (map-set audit-results audit-id
      {
        findings: findings,
        severity-score: severity-score,
        recommendations: recommendations,
        completed-at: current-time,
        approved: false
      }
    )
    
    ;; Update audit status
    (map-set audit-requests audit-id
      (merge audit-request { status: "completed" })
    )
    
    (ok true)
  )
)

(define-public (approve-audit-result (audit-id uint))
  (let
    (
      (audit-request (unwrap! (map-get? audit-requests audit-id) err-not-found))
      (assignment (unwrap! (map-get? audit-assignments audit-id) err-not-found))
      (audit-result (unwrap! (map-get? audit-results audit-id) err-not-found))
      (auditor-profile (unwrap! (map-get? auditor-profiles (get auditor assignment)) err-not-found))
      (reward (get reward audit-request))
      (platform-fee (calculate-platform-fee reward))
      (auditor-payment (- reward platform-fee))
    )
    (asserts! (is-eq (get client audit-request) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status audit-request) "completed") err-invalid-status)
    (asserts! (is-eq (get approved audit-result) false) err-invalid-status)
    
    ;; Pay auditor
    (try! (as-contract (stx-transfer? auditor-payment tx-sender (get auditor assignment))))
    
    ;; Pay platform fee to contract owner
    (try! (as-contract (stx-transfer? platform-fee tx-sender contract-owner)))
    
    ;; Update audit result as approved
    (map-set audit-results audit-id
      (merge audit-result { approved: true })
    )
    
    ;; Update audit status
    (map-set audit-requests audit-id
      (merge audit-request { status: "approved" })
    )
    
    ;; Update auditor profile
    (map-set auditor-profiles (get auditor assignment)
      (merge auditor-profile 
        {
          total-audits: (+ (get total-audits auditor-profile) u1),
          successful-audits: (+ (get successful-audits auditor-profile) u1),
          reputation-score: (if (> (+ (get reputation-score auditor-profile) u10) u1000) 
                              u1000 
                              (+ (get reputation-score auditor-profile) u10))
        }
      )
    )
    
    (ok true)
  )
)

(define-public (rate-auditor 
  (audit-id uint)
  (rating uint)
  (feedback (string-ascii 300))
)
  (let
    (
      (audit-request (unwrap! (map-get? audit-requests audit-id) err-not-found))
    )
    (asserts! (is-eq (get client audit-request) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status audit-request) "approved") err-invalid-status)
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-input)
    
    (map-set client-ratings 
      { audit-id: audit-id, rater: tx-sender }
      { rating: rating, feedback: feedback }
    )
    
    (ok true)
  )
)

(define-public (cancel-audit-request (audit-id uint))
  (let
    (
      (audit-request (unwrap! (map-get? audit-requests audit-id) err-not-found))
      (reward (get reward audit-request))
    )
    (asserts! (is-eq (get client audit-request) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status audit-request) "pending") err-invalid-status)
    
    ;; Refund client
    (try! (as-contract (stx-transfer? reward tx-sender (get client audit-request))))
    
    ;; Update status
    (map-set audit-requests audit-id
      (merge audit-request { status: "cancelled" })
    )
    
    (ok true)
  )
)

;; Admin functions

(define-public (verify-auditor (auditor principal))
  (let
    (
      (auditor-profile (unwrap! (map-get? auditor-profiles auditor) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set auditor-profiles auditor
      (merge auditor-profile { is-verified: true })
    )
    
    (ok true)
  )
)

(define-public (update-platform-fee (new-fee-percentage uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee-percentage u20) err-invalid-input) ;; Max 20% fee
    
    (var-set platform-fee-percentage new-fee-percentage)
    (ok true)
  )
)

(define-public (update-min-audit-fee (new-min-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-min-fee u0) err-invalid-input)
    
    (var-set min-audit-fee new-min-fee)
    (ok true)
  )
)