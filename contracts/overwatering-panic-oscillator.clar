;; title: overwatering-panic-oscillator
;; version: 1.0.0
;; summary: Models the swing from neglect to drowning attempts
;; description: Captures the dramatic pendulum of plant care behavior from drought to flood

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u200))
(define-constant ERR_INVALID_PLANT (err u201))
(define-constant ERR_INVALID_STATE (err u202))
(define-constant ERR_INVALID_INTENSITY (err u203))
(define-constant ERR_ALREADY_EXISTS (err u204))
(define-constant ERR_INVALID_FREQUENCY (err u205))

;; Care state constants
(define-constant STATE_NEGLECT u0)
(define-constant STATE_NORMAL u1)
(define-constant STATE_OVERWATER u2)

;; Maximum values
(define-constant MAX_INTENSITY u100)
(define-constant MAX_OSCILLATION_FREQUENCY u1000)

;; Data Variables
(define-data-var total-oscillations uint u0)
(define-data-var total-panic-events uint u0)
(define-data-var global-instability-index uint u0)

;; Data Maps
;; Track the oscillation state of each plant
(define-map plant-oscillation-state
  { owner: principal, plant-id: uint }
  {
    current-state: uint,
    previous-state: uint,
    oscillation-count: uint,
    last-transition-block: uint,
    oscillation-frequency: uint,
    is-active: bool
  }
)

;; Record each watering event
(define-map watering-events
  { owner: principal, plant-id: uint, event-id: uint }
  {
    care-state: uint,
    intensity: uint,
    block-height: uint,
    was-panic: bool
  }
)

;; Track event count per plant
(define-map event-counter
  { owner: principal, plant-id: uint }
  { count: uint }
)

;; Track transitions between states
(define-map state-transitions
  { owner: principal, plant-id: uint, transition-id: uint }
  {
    from-state: uint,
    to-state: uint,
    block-height: uint,
    time-in-previous-state: uint
  }
)

;; Track transition count per plant
(define-map transition-counter
  { owner: principal, plant-id: uint }
  { count: uint }
)

;; Recovery attempt tracking
(define-map recovery-attempts
  { owner: principal, plant-id: uint, attempt-id: uint }
  {
    attempt-type: uint,
    desperation-level: uint,
    block-height: uint,
    success-probability: uint
  }
)

;; Track recovery attempt count
(define-map recovery-counter
  { owner: principal, plant-id: uint }
  { count: uint }
)

;; Public Functions

;; Initialize plant oscillation tracking
(define-public (initialize-plant (plant-id uint))
  (let
    (
      (plant-key { owner: tx-sender, plant-id: plant-id })
    )
    (asserts! (is-none (map-get? plant-oscillation-state plant-key)) ERR_ALREADY_EXISTS)
    (map-set plant-oscillation-state
      plant-key
      {
        current-state: STATE_NORMAL,
        previous-state: STATE_NORMAL,
        oscillation-count: u0,
        last-transition-block: stacks-block-height,
        oscillation-frequency: u0,
        is-active: true
      }
    )
    (map-set event-counter plant-key { count: u0 })
    (map-set transition-counter plant-key { count: u0 })
    (map-set recovery-counter plant-key { count: u0 })
    (ok true)
  )
)

;; Log a watering event
(define-public (log-watering-event (plant-id uint) (care-state uint) (intensity uint) (is-panic bool))
  (let
    (
      (plant-key { owner: tx-sender, plant-id: plant-id })
      (state-record (unwrap! (map-get? plant-oscillation-state plant-key) ERR_INVALID_PLANT))
      (event-count-record (unwrap! (map-get? event-counter plant-key) ERR_INVALID_PLANT))
      (event-id (get count event-count-record))
    )
    (asserts! (get is-active state-record) ERR_UNAUTHORIZED)
    (asserts! (or (is-eq care-state STATE_NEGLECT) 
                  (or (is-eq care-state STATE_NORMAL) 
                      (is-eq care-state STATE_OVERWATER))) ERR_INVALID_STATE)
    (asserts! (<= intensity MAX_INTENSITY) ERR_INVALID_INTENSITY)
    
    (map-set watering-events
      { owner: tx-sender, plant-id: plant-id, event-id: event-id }
      {
        care-state: care-state,
        intensity: intensity,
        block-height: stacks-block-height,
        was-panic: is-panic
      }
    )
    (map-set event-counter plant-key { count: (+ event-id u1) })
    
    (if is-panic
      (var-set total-panic-events (+ (var-get total-panic-events) u1))
      true
    )
    (ok event-id)
  )
)

;; Transition to a new care state
(define-public (transition-state (plant-id uint) (new-state uint))
  (let
    (
      (plant-key { owner: tx-sender, plant-id: plant-id })
      (state-record (unwrap! (map-get? plant-oscillation-state plant-key) ERR_INVALID_PLANT))
      (transition-count-record (unwrap! (map-get? transition-counter plant-key) ERR_INVALID_PLANT))
      (transition-id (get count transition-count-record))
      (current-state (get current-state state-record))
      (time-in-state (- stacks-block-height (get last-transition-block state-record)))
    )
    (asserts! (get is-active state-record) ERR_UNAUTHORIZED)
    (asserts! (or (is-eq new-state STATE_NEGLECT) 
                  (or (is-eq new-state STATE_NORMAL) 
                      (is-eq new-state STATE_OVERWATER))) ERR_INVALID_STATE)
    (asserts! (not (is-eq new-state current-state)) ERR_INVALID_STATE)
    
    (let
      (
        (is-oscillation (or (and (is-eq current-state STATE_NEGLECT) (is-eq new-state STATE_OVERWATER))
                           (and (is-eq current-state STATE_OVERWATER) (is-eq new-state STATE_NEGLECT))))
        (new-osc-count (if is-oscillation 
                          (+ (get oscillation-count state-record) u1)
                          (get oscillation-count state-record)))
        (new-frequency (if is-oscillation
                          (/ u1000 (+ time-in-state u1))
                          (get oscillation-frequency state-record)))
      )
      (map-set plant-oscillation-state
        plant-key
        (merge state-record {
          current-state: new-state,
          previous-state: current-state,
          oscillation-count: new-osc-count,
          last-transition-block: stacks-block-height,
          oscillation-frequency: new-frequency
        })
      )
      (map-set state-transitions
        { owner: tx-sender, plant-id: plant-id, transition-id: transition-id }
        {
          from-state: current-state,
          to-state: new-state,
          block-height: stacks-block-height,
          time-in-previous-state: time-in-state
        }
      )
      (map-set transition-counter plant-key { count: (+ transition-id u1) })
      
      (if is-oscillation
        (var-set total-oscillations (+ (var-get total-oscillations) u1))
        true
      )
      (ok new-osc-count)
    )
  )
)

;; Log a recovery attempt
(define-public (log-recovery-attempt (plant-id uint) (attempt-type uint) (desperation-level uint))
  (let
    (
      (plant-key { owner: tx-sender, plant-id: plant-id })
      (state-record (unwrap! (map-get? plant-oscillation-state plant-key) ERR_INVALID_PLANT))
      (recovery-count-record (unwrap! (map-get? recovery-counter plant-key) ERR_INVALID_PLANT))
      (attempt-id (get count recovery-count-record))
    )
    (asserts! (get is-active state-record) ERR_UNAUTHORIZED)
    (asserts! (<= desperation-level u100) ERR_INVALID_INTENSITY)
    
    (let
      (
        (success-prob (if (> desperation-level u80) u10 u50))
      )
      (map-set recovery-attempts
        { owner: tx-sender, plant-id: plant-id, attempt-id: attempt-id }
        {
          attempt-type: attempt-type,
          desperation-level: desperation-level,
          block-height: stacks-block-height,
          success-probability: success-prob
        }
      )
      (map-set recovery-counter plant-key { count: (+ attempt-id u1) })
      (ok attempt-id)
    )
  )
)

;; Deactivate plant tracking
(define-public (deactivate-plant (plant-id uint))
  (let
    (
      (plant-key { owner: tx-sender, plant-id: plant-id })
      (state-record (unwrap! (map-get? plant-oscillation-state plant-key) ERR_INVALID_PLANT))
    )
    (asserts! (get is-active state-record) ERR_UNAUTHORIZED)
    (map-set plant-oscillation-state
      plant-key
      (merge state-record { is-active: false })
    )
    (ok true)
  )
)

;; Read-Only Functions

;; Get plant oscillation state
(define-read-only (get-oscillation-state (owner principal) (plant-id uint))
  (ok (map-get? plant-oscillation-state { owner: owner, plant-id: plant-id }))
)

;; Get watering event
(define-read-only (get-watering-event (owner principal) (plant-id uint) (event-id uint))
  (ok (map-get? watering-events { owner: owner, plant-id: plant-id, event-id: event-id }))
)

;; Get state transition
(define-read-only (get-state-transition (owner principal) (plant-id uint) (transition-id uint))
  (ok (map-get? state-transitions { owner: owner, plant-id: plant-id, transition-id: transition-id }))
)

;; Get recovery attempt
(define-read-only (get-recovery-attempt (owner principal) (plant-id uint) (attempt-id uint))
  (ok (map-get? recovery-attempts { owner: owner, plant-id: plant-id, attempt-id: attempt-id }))
)

;; Get event count
(define-read-only (get-event-count (owner principal) (plant-id uint))
  (ok (map-get? event-counter { owner: owner, plant-id: plant-id }))
)

;; Get transition count
(define-read-only (get-transition-count (owner principal) (plant-id uint))
  (ok (map-get? transition-counter { owner: owner, plant-id: plant-id }))
)

;; Get recovery attempt count
(define-read-only (get-recovery-count (owner principal) (plant-id uint))
  (ok (map-get? recovery-counter { owner: owner, plant-id: plant-id }))
)

;; Get total oscillations
(define-read-only (get-total-oscillations)
  (ok (var-get total-oscillations))
)

;; Get total panic events
(define-read-only (get-total-panic-events)
  (ok (var-get total-panic-events))
)

;; Calculate instability score
(define-read-only (calculate-instability-score (owner principal) (plant-id uint))
  (let
    (
      (state-record (unwrap! (map-get? plant-oscillation-state { owner: owner, plant-id: plant-id }) ERR_INVALID_PLANT))
    )
    (ok (* (get oscillation-count state-record) (+ (get oscillation-frequency state-record) u1)))
  )
)

