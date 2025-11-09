;; title: brown-leaf-denial-counter
;; version: 1.0.0
;; summary: Logs days spent pretending your succulent is 'just dormant'
;; description: Maintains a transparent ledger of denial metrics for plant care accountability

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_DENIAL_DAYS (err u101))
(define-constant ERR_INVALID_EXCUSE (err u102))
(define-constant ERR_PLANT_NOT_FOUND (err u103))
(define-constant ERR_ALREADY_EXISTS (err u104))
(define-constant ERR_INVALID_SCORE (err u105))

;; Maximum values for validation
(define-constant MAX_DENIAL_DAYS u365)
(define-constant MAX_EXCUSE_LENGTH u200)
(define-constant MAX_DENIAL_SCORE u10000)

;; Data Variables
(define-data-var total-plants-tracked uint u0)
(define-data-var global-denial-score uint u0)
(define-data-var reality-check-count uint u0)

;; Data Maps
;; Track denial metrics for each plant owner and plant combination
(define-map plant-denial-records
  { owner: principal, plant-id: uint }
  {
    consecutive-denial-days: uint,
    total-denial-days: uint,
    denial-score: uint,
    last-reality-check: uint,
    is-active: bool
  }
)

;; Store excuses used for denial
(define-map denial-excuses
  { owner: principal, plant-id: uint, excuse-id: uint }
  {
    excuse-text: (string-ascii 200),
    timestamp: uint,
    plausibility-score: uint
  }
)

;; Track excuse count per plant
(define-map excuse-counter
  { owner: principal, plant-id: uint }
  { count: uint }
)

;; Track reality check timestamps
(define-map reality-checks
  { owner: principal, plant-id: uint, check-id: uint }
  {
    block-height: uint,
    acceptance-level: uint
  }
)

;; Public Functions

;; Initialize a new plant tracking record
(define-public (register-plant (plant-id uint))
  (let
    (
      (plant-key { owner: tx-sender, plant-id: plant-id })
    )
    (asserts! (is-none (map-get? plant-denial-records plant-key)) ERR_ALREADY_EXISTS)
    (map-set plant-denial-records
      plant-key
      {
        consecutive-denial-days: u0,
        total-denial-days: u0,
        denial-score: u0,
        last-reality-check: stacks-block-height,
        is-active: true
      }
    )
    (map-set excuse-counter plant-key { count: u0 })
    (var-set total-plants-tracked (+ (var-get total-plants-tracked) u1))
    (ok true)
  )
)

;; Log denial days for a specific plant
(define-public (log-denial-days (plant-id uint) (days uint))
  (let
    (
      (plant-key { owner: tx-sender, plant-id: plant-id })
      (current-record (unwrap! (map-get? plant-denial-records plant-key) ERR_PLANT_NOT_FOUND))
    )
    (asserts! (<= days MAX_DENIAL_DAYS) ERR_INVALID_DENIAL_DAYS)
    (asserts! (get is-active current-record) ERR_UNAUTHORIZED)
    
    (let
      (
        (new-consecutive (+ (get consecutive-denial-days current-record) days))
        (new-total (+ (get total-denial-days current-record) days))
        (new-score (+ (get denial-score current-record) (* days u10)))
      )
      (map-set plant-denial-records
        plant-key
        (merge current-record {
          consecutive-denial-days: new-consecutive,
          total-denial-days: new-total,
          denial-score: new-score
        })
      )
      (var-set global-denial-score (+ (var-get global-denial-score) (* days u10)))
      (ok new-score)
    )
  )
)

;; Add an excuse for denial
(define-public (add-excuse (plant-id uint) (excuse (string-ascii 200)) (plausibility uint))
  (let
    (
      (plant-key { owner: tx-sender, plant-id: plant-id })
      (current-record (unwrap! (map-get? plant-denial-records plant-key) ERR_PLANT_NOT_FOUND))
      (excuse-count-record (unwrap! (map-get? excuse-counter plant-key) ERR_PLANT_NOT_FOUND))
      (excuse-id (get count excuse-count-record))
    )
    (asserts! (get is-active current-record) ERR_UNAUTHORIZED)
    (asserts! (> (len excuse) u0) ERR_INVALID_EXCUSE)
    (asserts! (<= (len excuse) MAX_EXCUSE_LENGTH) ERR_INVALID_EXCUSE)
    (asserts! (<= plausibility u100) ERR_INVALID_SCORE)
    
    (map-set denial-excuses
      { owner: tx-sender, plant-id: plant-id, excuse-id: excuse-id }
      {
        excuse-text: excuse,
        timestamp: stacks-block-height,
        plausibility-score: plausibility
      }
    )
    (map-set excuse-counter plant-key { count: (+ excuse-id u1) })
    (ok excuse-id)
  )
)

;; Perform a reality check and reset consecutive days
(define-public (reality-check (plant-id uint) (acceptance-level uint))
  (let
    (
      (plant-key { owner: tx-sender, plant-id: plant-id })
      (current-record (unwrap! (map-get? plant-denial-records plant-key) ERR_PLANT_NOT_FOUND))
      (check-id (var-get reality-check-count))
    )
    (asserts! (get is-active current-record) ERR_UNAUTHORIZED)
    (asserts! (<= acceptance-level u100) ERR_INVALID_SCORE)
    
    (map-set plant-denial-records
      plant-key
      (merge current-record {
        consecutive-denial-days: u0,
        last-reality-check: stacks-block-height
      })
    )
    (map-set reality-checks
      { owner: tx-sender, plant-id: plant-id, check-id: check-id }
      {
        block-height: stacks-block-height,
        acceptance-level: acceptance-level
      }
    )
    (var-set reality-check-count (+ check-id u1))
    (ok check-id)
  )
)

;; Deactivate plant tracking
(define-public (deactivate-plant (plant-id uint))
  (let
    (
      (plant-key { owner: tx-sender, plant-id: plant-id })
      (current-record (unwrap! (map-get? plant-denial-records plant-key) ERR_PLANT_NOT_FOUND))
    )
    (asserts! (get is-active current-record) ERR_UNAUTHORIZED)
    (map-set plant-denial-records
      plant-key
      (merge current-record { is-active: false })
    )
    (ok true)
  )
)

;; Read-Only Functions

;; Get plant denial record
(define-read-only (get-plant-denial-record (owner principal) (plant-id uint))
  (ok (map-get? plant-denial-records { owner: owner, plant-id: plant-id }))
)

;; Get excuse by ID
(define-read-only (get-excuse (owner principal) (plant-id uint) (excuse-id uint))
  (ok (map-get? denial-excuses { owner: owner, plant-id: plant-id, excuse-id: excuse-id }))
)

;; Get reality check by ID
(define-read-only (get-reality-check (owner principal) (plant-id uint) (check-id uint))
  (ok (map-get? reality-checks { owner: owner, plant-id: plant-id, check-id: check-id }))
)

;; Get excuse count for a plant
(define-read-only (get-excuse-count (owner principal) (plant-id uint))
  (ok (map-get? excuse-counter { owner: owner, plant-id: plant-id }))
)

;; Get total plants tracked
(define-read-only (get-total-plants-tracked)
  (ok (var-get total-plants-tracked))
)

;; Get global denial score
(define-read-only (get-global-denial-score)
  (ok (var-get global-denial-score))
)

;; Get total reality checks performed
(define-read-only (get-reality-check-count)
  (ok (var-get reality-check-count))
)

;; Calculate shame index (higher = more denial)
(define-read-only (calculate-shame-index (owner principal) (plant-id uint))
  (let
    (
      (record (unwrap! (map-get? plant-denial-records { owner: owner, plant-id: plant-id }) ERR_PLANT_NOT_FOUND))
      (excuse-data (default-to { count: u0 } (map-get? excuse-counter { owner: owner, plant-id: plant-id })))
    )
    (ok (* (+ (get total-denial-days record) (get count excuse-data)) u100))
  )
)

