
;; Medical Staffing Smart Contract
;; Healthcare platform for live event medical staffing agencies
;; Manages provider credentialing, shift scheduling, equipment coordination, and emergency protocols

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-PROVIDER (err u101))
(define-constant ERR-NOT-CREDENTIALED (err u102))
(define-constant ERR-SCHEDULE-CONFLICT (err u103))
(define-constant ERR-INSUFFICIENT-EQUIPMENT (err u104))
(define-constant ERR-INVALID-EVENT (err u105))

;; data vars
(define-data-var total-providers uint u0)
(define-data-var total-events uint u0)
(define-data-var total-shifts uint u0)

;; data maps
(define-map provider-credentials
  { provider-id: uint }
  {
    name: (string-ascii 100),
    license-number: (string-ascii 50),
    specialization: (string-ascii 100),
    verified: bool,
    active: bool
  }
)

(define-map event-details
  { event-id: uint }
  {
    event-name: (string-ascii 256),
    location: (string-ascii 256),
    start-time: uint,
    end-time: uint,
    required-staff: uint,
    confirmed: bool
  }
)

(define-map shift-assignments
  { shift-id: uint }
  {
    event-id: uint,
    provider-id: uint,
    shift-start: uint,
    shift-end: uint,
    status: (string-ascii 20)
  }
)

(define-map equipment-inventory
  { equipment-id: uint }
  {
    equipment-type: (string-ascii 100),
    quantity: uint,
    condition: (string-ascii 20),
    available: bool
  }
)

(define-map emergency-protocols
  { event-id: uint }
  {
    protocol-type: (string-ascii 100),
    incident-threshold: uint,
    response-team: (string-ascii 256),
    activated: bool
  }
)

;; public functions
(define-public (register-provider (name (string-ascii 100)) (license-number (string-ascii 50)) (specialization (string-ascii 100)))
  (begin
    (let ((provider-id (var-get total-providers)))
      (map-set provider-credentials
        { provider-id: provider-id }
        {
          name: name,
          license-number: license-number,
          specialization: specialization,
          verified: false,
          active: true
        }
      )
      (var-set total-providers (+ provider-id u1))
      (ok provider-id)
    )
  )
)

(define-public (verify-provider-credential (provider-id uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (is-some (map-get? provider-credentials { provider-id: provider-id })) ERR-INVALID-PROVIDER)
    (let ((provider (unwrap-panic (map-get? provider-credentials { provider-id: provider-id }))))
      (map-set provider-credentials
        { provider-id: provider-id }
        {
          name: (get name provider),
          license-number: (get license-number provider),
          specialization: (get specialization provider),
          verified: true,
          active: true
        }
      )
      (ok true)
    )
  )
)

(define-public (create-event (event-name (string-ascii 256)) (location (string-ascii 256)) (start-time uint) (end-time uint) (required-staff uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (let ((event-id (var-get total-events)))
      (map-set event-details
        { event-id: event-id }
        {
          event-name: event-name,
          location: location,
          start-time: start-time,
          end-time: end-time,
          required-staff: required-staff,
          confirmed: false
        }
      )
      (var-set total-events (+ event-id u1))
      (ok event-id)
    )
  )
)

(define-public (assign-provider-to-shift (shift-id uint) (event-id uint) (provider-id uint) (shift-start uint) (shift-end uint))
  (begin
    (asserts! (is-some (map-get? event-details { event-id: event-id })) ERR-INVALID-EVENT)
    (asserts! (is-some (map-get? provider-credentials { provider-id: provider-id })) ERR-INVALID-PROVIDER)
    (let ((provider (unwrap-panic (map-get? provider-credentials { provider-id: provider-id }))))
      (asserts! (get verified provider) ERR-NOT-CREDENTIALED)
      (map-set shift-assignments
        { shift-id: shift-id }
        {
          event-id: event-id,
          provider-id: provider-id,
          shift-start: shift-start,
          shift-end: shift-end,
          status: "assigned"
        }
      )
      (var-set total-shifts (+ shift-id u1))
      (ok shift-id)
    )
  )
)

(define-public (coordinate-equipment (event-id uint) (equipment-type (string-ascii 100)) (quantity uint))
  (begin
    (asserts! (is-some (map-get? event-details { event-id: event-id })) ERR-INVALID-EVENT)
    (let ((equipment-id (var-get total-events)))
      (map-set equipment-inventory
        { equipment-id: equipment-id }
        {
          equipment-type: equipment-type,
          quantity: quantity,
          condition: "ready",
          available: true
        }
      )
      (ok equipment-id)
    )
  )
)

(define-public (setup-emergency-protocol (event-id uint) (protocol-type (string-ascii 100)) (incident-threshold uint) (response-team (string-ascii 256)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (is-some (map-get? event-details { event-id: event-id })) ERR-INVALID-EVENT)
    (map-set emergency-protocols
      { event-id: event-id }
      {
        protocol-type: protocol-type,
        incident-threshold: incident-threshold,
        response-team: response-team,
        activated: false
      }
    )
    (ok true)
  )
)

;; read only functions
(define-read-only (get-provider (provider-id uint))
  (map-get? provider-credentials { provider-id: provider-id })
)

(define-read-only (get-event (event-id uint))
  (map-get? event-details { event-id: event-id })
)

(define-read-only (get-shift (shift-id uint))
  (map-get? shift-assignments { shift-id: shift-id })
)

(define-read-only (get-equipment (equipment-id uint))
  (map-get? equipment-inventory { equipment-id: equipment-id })
)

(define-read-only (get-protocol (event-id uint))
  (map-get? emergency-protocols { event-id: event-id })
)

(define-read-only (get-total-providers)
  (var-get total-providers)
)

