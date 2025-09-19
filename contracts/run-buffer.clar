;; Candidate Run Buffer
;; A decentralized candidate tracking system that enables organizations to manage candidate 
;; progress, track interview stages, and assess candidate performance through a transparent buffer mechanism.

;; =======================================
;; Constants and Error Codes
;; =======================================
(define-constant admin-principal tx-sender)

;; Error codes
(define-constant err-not-authorized (err u200))
(define-constant err-no-such-candidate (err u201))
(define-constant err-no-such-stage (err u202))
(define-constant err-candidate-already-exists (err u203))
(define-constant err-stage-already-exists (err u204))
(define-constant err-candidate-progression-blocked (err u205))
(define-constant err-candidate-finalized (err u206))
(define-constant err-insufficient-verification (err u207))
(define-constant err-not-verifier (err u208))
(define-constant err-invalid-privacy-setting (err u209))
(define-constant err-invalid-stage-progression (err u210))
(define-constant err-stage-already-completed (err u211))
(define-constant err-verification-pending (err u212))

;; Privacy settings
(define-constant privacy-public u1)
(define-constant privacy-confidential u2)

;; =======================================
;; Data Maps and Variables
;; =======================================

;; Maps candidate ID to candidate details
(define-map candidates
  {
    organization: principal,
    candidate-id: uint
  }
  {
    name: (string-ascii 100),
    role: (string-utf8 200),
    current-stage: uint,
    created-at: uint,
    finalized-at: (optional uint),
    privacy: uint,
    verifier: (optional principal),
    total-stages: uint,
    completed-stages: uint
  }
)

;; Maps stage ID to stage details
(define-map stages
  {
    organization: principal,
    candidate-id: uint,
    stage-id: uint
  }
  {
    name: (string-ascii 100),
    description: (string-utf8 500),
    completed: bool,
    completed-at: (optional uint),
    verified-by: (optional principal)
  }
)

;; Tracks the next candidate ID for each organization
(define-map organization-candidate-count principal uint)

;; =======================================
;; Private Functions
;; =======================================

;; Get the next goal ID for a user
(define-private (get-next-goal-id (user principal))
  (default-to u1 (map-get? user-goal-count user))
)

;; Update the goal count for a user
(define-private (update-user-goal-count (user principal))
  (let
    (
      (current-count (get-next-goal-id user))
    )
    (map-set user-goal-count user (+ current-count u1))
    current-count
  )
)

;; Check if user is authorized to modify a goal
(define-private (is-goal-owner (user principal) (goal-id uint))
  (is-eq tx-sender user)
)

;; Check if user is authorized as a witness for a goal
(define-private (is-goal-witness (user principal) (goal-id uint))
  (let
    (
      (goal-data (unwrap! (map-get? goals {user: user, goal-id: goal-id}) false))
      (witness (get witness goal-data))
    )
    (and
      (is-some witness)
      (is-eq tx-sender (unwrap! witness false))
    )
  )
)

;; Validate privacy setting
(define-private (validate-privacy (privacy-setting uint))
  (or 
    (is-eq privacy-setting privacy-public)
    (is-eq privacy-setting privacy-private)
  )
)

;; =======================================
;; Read-Only Functions
;; =======================================

;; Get goal details
(define-read-only (get-goal (user principal) (goal-id uint))
  (let
    (
      (goal-data (map-get? goals {user: user, goal-id: goal-id}))
    )
    (if (is-some goal-data)
      (let
        (
          (unwrapped-data (unwrap-panic goal-data))
          (privacy (get privacy unwrapped-data))
        )
        (if (or 
              (is-eq privacy privacy-public)
              (is-eq tx-sender user)
              (is-eq tx-sender (default-to contract-owner (get witness unwrapped-data)))
            )
          (ok unwrapped-data)
          (err err-not-authorized)
        )
      )
      (err err-no-such-goal)
    )
  )
)

;; Get milestone details
(define-read-only (get-milestone (user principal) (goal-id uint) (milestone-id uint))
  (let
    (
      (goal-data (map-get? goals {user: user, goal-id: goal-id}))
    )
    (if (is-some goal-data)
      (let
        (
          (unwrapped-goal (unwrap-panic goal-data))
          (privacy (get privacy unwrapped-goal))
          (milestone-data (map-get? milestones {user: user, goal-id: goal-id, milestone-id: milestone-id}))
        )
        (if (and
              (is-some milestone-data)
              (or 
                (is-eq privacy privacy-public)
                (is-eq tx-sender user)
                (is-eq tx-sender (default-to contract-owner (get witness unwrapped-goal)))
              )
            )
          (ok (unwrap-panic milestone-data))
          (if (is-none milestone-data)
            (err err-no-such-milestone)
            (err err-not-authorized)
          )
        )
      )
      (err err-no-such-goal)
    )
  )
)

;; Helper function to compose goal IDs
(define-private (compose-goal-id (user principal) (id uint))
  {user: user, goal-id: id}
)

;; Filter function to check if goal is accessible
(define-private (is-accessible-goal (goal-map {user: principal, goal-id: uint}))
  (let
    (
      (user (get user goal-map))
      (goal-id (get goal-id goal-map))
      (goal-data (map-get? goals {user: user, goal-id: goal-id}))
    )
    (if (is-some goal-data)
      (let
        (
          (unwrapped-data (unwrap-panic goal-data))
          (privacy (get privacy unwrapped-data))
        )
        (or 
          (is-eq privacy privacy-public)
          (is-eq tx-sender user)
          (is-eq tx-sender (default-to contract-owner (get witness unwrapped-data)))
        )
      )
      false
    )
  )
)

;; =======================================
;; Public Functions
;; =======================================


;; Update goal privacy setting
(define-public (update-goal-privacy (goal-id uint) (privacy uint))
  (let
    (
      (user tx-sender)
      (goal-data (unwrap! (map-get? goals {user: user, goal-id: goal-id}) (err err-no-such-goal)))
    )
    ;; Validate
    (asserts! (is-goal-owner user goal-id) (err err-not-authorized))
    (asserts! (validate-privacy privacy) (err err-invalid-privacy-setting))
    
    ;; Update privacy setting
    (map-set goals
      {user: user, goal-id: goal-id}
      (merge goal-data {privacy: privacy})
    )
    
    (ok true)
  )
)

;; Add or change witness for a goal
(define-public (update-goal-witness (goal-id uint) (witness (optional principal)))
  (let
    (
      (user tx-sender)
      (goal-data (unwrap! (map-get? goals {user: user, goal-id: goal-id}) (err err-no-such-goal)))
      (completed-at (get completed-at goal-data))
    )
    ;; Validate
    (asserts! (is-goal-owner user goal-id) (err err-not-authorized))
    (asserts! (is-none completed-at) (err err-goal-completed))
    
    ;; Update witness
    (map-set goals
      {user: user, goal-id: goal-id}
      (merge goal-data {witness: witness})
    )
    
    (ok true)
  )
)