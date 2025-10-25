;; Charging Station Registry Smart Contract
;; A decentralized registry for EV charging stations with verification and tracking capabilities

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-station-not-found (err u101))
(define-constant err-station-already-exists (err u102))
(define-constant err-invalid-capacity (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-status (err u105))

;; Data Variables
(define-data-var station-id-nonce uint u0)

;; Station status types
(define-constant status-active u1)
(define-constant status-inactive u2)
(define-constant status-maintenance u3)
(define-constant status-offline u4)

;; Data Maps
(define-map stations
  { station-id: uint }
  {
    owner: principal,
    location-lat: int,
    location-long: int,
    capacity: uint,
    available-slots: uint,
    power-output: uint,
    status: uint,
    is-public: bool,
    registration-block: uint,
    total-sessions: uint
  }
)

(define-map station-owners
  { owner: principal, index: uint }
  { station-id: uint }
)

(define-map owner-station-count
  { owner: principal }
  { count: uint }
)

;; Read-only functions

(define-read-only (get-station (station-id uint))
  (map-get? stations { station-id: station-id })
)

(define-read-only (get-station-owner (station-id uint))
  (match (map-get? stations { station-id: station-id })
    station (ok (get owner station))
    err-station-not-found
  )
)

(define-read-only (get-station-status (station-id uint))
  (match (map-get? stations { station-id: station-id })
    station (ok (get status station))
    err-station-not-found
  )
)

(define-read-only (get-available-slots (station-id uint))
  (match (map-get? stations { station-id: station-id })
    station (ok (get available-slots station))
    err-station-not-found
  )
)

(define-read-only (get-owner-station-count (owner principal))
  (default-to { count: u0 } (map-get? owner-station-count { owner: owner }))
)

(define-read-only (get-owner-station-by-index (owner principal) (index uint))
  (map-get? station-owners { owner: owner, index: index })
)

(define-read-only (is-station-active (station-id uint))
  (match (map-get? stations { station-id: station-id })
    station (ok (is-eq (get status station) status-active))
    err-station-not-found
  )
)

(define-read-only (get-current-nonce)
  (ok (var-get station-id-nonce))
)

;; Public functions

(define-public (register-station 
  (location-lat int)
  (location-long int)
  (capacity uint)
  (power-output uint)
  (is-public bool)
)
  (let
    (
      (new-station-id (var-get station-id-nonce))
      (owner-count (get count (get-owner-station-count tx-sender)))
    )
    ;; Validate capacity
    (asserts! (> capacity u0) err-invalid-capacity)
    
    ;; Create station record
    (map-set stations
      { station-id: new-station-id }
      {
        owner: tx-sender,
        location-lat: location-lat,
        location-long: location-long,
        capacity: capacity,
        available-slots: capacity,
        power-output: power-output,
        status: status-active,
        is-public: is-public,
        registration-block: stacks-block-height,
        total-sessions: u0
      }
    )
    
    ;; Update owner mappings
    (map-set station-owners
      { owner: tx-sender, index: owner-count }
      { station-id: new-station-id }
    )
    
    (map-set owner-station-count
      { owner: tx-sender }
      { count: (+ owner-count u1) }
    )
    
    ;; Increment nonce
    (var-set station-id-nonce (+ new-station-id u1))
    
    (ok new-station-id)
  )
)

(define-public (update-station-status (station-id uint) (new-status uint))
  (let
    (
      (station (unwrap! (map-get? stations { station-id: station-id }) err-station-not-found))
    )
    ;; Verify ownership
    (asserts! (is-eq (get owner station) tx-sender) err-unauthorized)
    
    ;; Validate status
    (asserts! 
      (or 
        (is-eq new-status status-active)
        (or (is-eq new-status status-inactive)
          (or (is-eq new-status status-maintenance) (is-eq new-status status-offline))
        )
      )
      err-invalid-status
    )
    
    ;; Update status
    (map-set stations
      { station-id: station-id }
      (merge station { status: new-status })
    )
    
    (ok true)
  )
)

(define-public (update-available-slots (station-id uint) (new-available uint))
  (let
    (
      (station (unwrap! (map-get? stations { station-id: station-id }) err-station-not-found))
    )
    ;; Verify ownership
    (asserts! (is-eq (get owner station) tx-sender) err-unauthorized)
    
    ;; Validate available slots
    (asserts! (<= new-available (get capacity station)) err-invalid-capacity)
    
    ;; Update available slots
    (map-set stations
      { station-id: station-id }
      (merge station { available-slots: new-available })
    )
    
    (ok true)
  )
)

(define-public (increment-session-count (station-id uint))
  (let
    (
      (station (unwrap! (map-get? stations { station-id: station-id }) err-station-not-found))
    )
    ;; Verify ownership or allow if station is active
    (asserts! 
      (or 
        (is-eq (get owner station) tx-sender)
        (is-eq (get status station) status-active)
      )
      err-unauthorized
    )
    
    ;; Increment session count
    (map-set stations
      { station-id: station-id }
      (merge station { total-sessions: (+ (get total-sessions station) u1) })
    )
    
    (ok true)
  )
)

(define-public (deregister-station (station-id uint))
  (let
    (
      (station (unwrap! (map-get? stations { station-id: station-id }) err-station-not-found))
    )
    ;; Verify ownership
    (asserts! (is-eq (get owner station) tx-sender) err-unauthorized)
    
    ;; Set status to offline (soft delete)
    (map-set stations
      { station-id: station-id }
      (merge station { status: status-offline })
    )
    
    (ok true)
  )
)

(define-public (update-capacity (station-id uint) (new-capacity uint))
  (let
    (
      (station (unwrap! (map-get? stations { station-id: station-id }) err-station-not-found))
    )
    ;; Verify ownership
    (asserts! (is-eq (get owner station) tx-sender) err-unauthorized)
    
    ;; Validate capacity
    (asserts! (> new-capacity u0) err-invalid-capacity)
    
    ;; Update capacity and adjust available slots if needed
    (map-set stations
      { station-id: station-id }
      (merge station { 
        capacity: new-capacity,
        available-slots: (if (> (get available-slots station) new-capacity) 
                            new-capacity 
                            (get available-slots station))
      })
    )
    
    (ok true)
  )
)

;; title: charging-station-registry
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

