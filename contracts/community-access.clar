;; Community Access Management Contract
;; Manages user registration, access levels, and community programs

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u500))
(define-constant ERR-USER-NOT-FOUND (err u501))
(define-constant ERR-INVALID-INPUT (err u502))
(define-constant ERR-PROGRAM-NOT-FOUND (err u503))
(define-constant ERR-PROGRAM-FULL (err u504))
(define-constant ERR-ALREADY-ENROLLED (err u505))

;; Data Variables
(define-data-var user-counter uint u0)
(define-data-var program-counter uint u0)

;; Data Maps
(define-map users
  { user: principal }
  {
    name: (string-ascii 50),
    age: uint,
    access-level: (string-ascii 20),
    registration-date: uint,
    membership-expires: uint,
    community-points: uint,
    is-youth: bool,
    emergency-contact: (string-ascii 100),
    verified: bool
  }
)

(define-map community-programs
  { program-id: uint }
  {
    name: (string-ascii 50),
    description: (string-ascii 200),
    program-type: (string-ascii 30),
    target-age-min: uint,
    target-age-max: uint,
    max-participants: uint,
    current-participants: uint,
    start-date: uint,
    end-date: uint,
    fee: uint,
    instructor: principal,
    facility-id: uint,
    status: (string-ascii 20)
  }
)

(define-map program-enrollments
  { program-id: uint, participant: principal }
  {
    enrollment-date: uint,
    payment-amount: uint,
    attendance-count: uint,
    completion-status: (string-ascii 20)
  }
)

(define-map access-permissions
  { user: principal, resource-type: (string-ascii 30) }
  { has-access: bool, granted-by: principal, granted-at: uint }
)

;; Public Functions

;; Register a new user
(define-public (register-user (name (string-ascii 50)) (age uint) (emergency-contact (string-ascii 100)))
  (let (
    (is-youth (< age u18))
    (access-level (if is-youth "youth" "standard"))
    (membership-duration (if is-youth u52560 u26280)) ;; 1 year for youth, 6 months for adults
  )
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)
    (asserts! (> age u0) ERR-INVALID-INPUT)
    (asserts! (is-none (map-get? users { user: tx-sender })) ERR-INVALID-INPUT)

    (map-set users
      { user: tx-sender }
      {
        name: name,
        age: age,
        access-level: access-level,
        registration-date: block-height,
        membership-expires: (+ block-height membership-duration),
        community-points: u0,
        is-youth: is-youth,
        emergency-contact: emergency-contact,
        verified: false
      }
    )
    (var-set user-counter (+ (var-get user-counter) u1))
    (ok true)
  )
)

;; Verify user (admin function)
(define-public (verify-user (user principal))
  (let ((user-data (unwrap! (map-get? users { user: user }) ERR-USER-NOT-FOUND)))
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

    (map-set users
      { user: user }
      (merge user-data { verified: true })
    )
    (ok true)
  )
)

;; Create community program
(define-public (create-program (name (string-ascii 50)) (description (string-ascii 200)) (program-type (string-ascii 30))
                              (target-age-min uint) (target-age-max uint) (max-participants uint)
                              (start-date uint) (end-date uint) (fee uint) (facility-id uint))
  (let ((program-id (+ (var-get program-counter) u1)))
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)
    (asserts! (< start-date end-date) ERR-INVALID-INPUT)
    (asserts! (<= target-age-min target-age-max) ERR-INVALID-INPUT)
    (asserts! (> max-participants u0) ERR-INVALID-INPUT)

    (map-set community-programs
      { program-id: program-id }
      {
        name: name,
        description: description,
        program-type: program-type,
        target-age-min: target-age-min,
        target-age-max: target-age-max,
        max-participants: max-participants,
        current-participants: u0,
        start-date: start-date,
        end-date: end-date,
        fee: fee,
        instructor: tx-sender,
        facility-id: facility-id,
        status: "open"
      }
    )
    (var-set program-counter program-id)
    (ok program-id)
  )
)

;; Enroll in community program
(define-public (enroll-in-program (program-id uint) (payment uint))
  (let (
    (program-data (unwrap! (map-get? community-programs { program-id: program-id }) ERR-PROGRAM-NOT-FOUND))
    (user-data (unwrap! (map-get? users { user: tx-sender }) ERR-USER-NOT-FOUND))
  )
    (asserts! (get verified user-data) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status program-data) "open") ERR-PROGRAM-NOT-FOUND)
    (asserts! (< (get current-participants program-data) (get max-participants program-data)) ERR-PROGRAM-FULL)
    (asserts! (>= payment (get fee program-data)) ERR-INVALID-INPUT)
    (asserts! (and
      (>= (get age user-data) (get target-age-min program-data))
      (<= (get age user-data) (get target-age-max program-data))
    ) ERR-INVALID-INPUT)
    (asserts! (is-none (map-get? program-enrollments { program-id: program-id, participant: tx-sender })) ERR-ALREADY-ENROLLED)

    ;; Record enrollment
    (map-set program-enrollments
      { program-id: program-id, participant: tx-sender }
      {
        enrollment-date: block-height,
        payment-amount: payment,
        attendance-count: u0,
        completion-status: "enrolled"
      }
    )

    ;; Update program participant count
    (map-set community-programs
      { program-id: program-id }
      (merge program-data {
        current-participants: (+ (get current-participants program-data) u1)
      })
    )

    ;; Award community points
    (try! (award-community-points tx-sender u10))

    (ok true)
  )
)

;; Award community points
(define-public (award-community-points (user principal) (points uint))
  (let ((user-data (unwrap! (map-get? users { user: user }) ERR-USER-NOT-FOUND)))
    (map-set users
      { user: user }
      (merge user-data {
        community-points: (+ (get community-points user-data) points)
      })
    )
    (ok true)
  )
)

;; Grant access permission
(define-public (grant-access (user principal) (resource-type (string-ascii 30)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

    (map-set access-permissions
      { user: user, resource-type: resource-type }
      { has-access: true, granted-by: tx-sender, granted-at: block-height }
    )
    (ok true)
  )
)

;; Update membership
(define-public (extend-membership (user principal) (additional-blocks uint))
  (let ((user-data (unwrap! (map-get? users { user: user }) ERR-USER-NOT-FOUND)))
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

    (map-set users
      { user: user }
      (merge user-data {
        membership-expires: (+ (get membership-expires user-data) additional-blocks)
      })
    )
    (ok true)
  )
)

;; Record program attendance
(define-public (record-attendance (program-id uint) (participant principal))
  (let (
    (program-data (unwrap! (map-get? community-programs { program-id: program-id }) ERR-PROGRAM-NOT-FOUND))
    (enrollment (unwrap! (map-get? program-enrollments { program-id: program-id, participant: participant }) ERR-USER-NOT-FOUND))
  )
    (asserts! (is-eq (get instructor program-data) tx-sender) ERR-NOT-AUTHORIZED)

    (map-set program-enrollments
      { program-id: program-id, participant: participant }
      (merge enrollment {
        attendance-count: (+ (get attendance-count enrollment) u1)
      })
    )

    ;; Award attendance points
    (try! (award-community-points participant u5))

    (ok true)
  )
)

;; Read-only Functions

;; Get user profile
(define-read-only (get-user (user principal))
  (map-get? users { user: user })
)

;; Get program details
(define-read-only (get-program (program-id uint))
  (map-get? community-programs { program-id: program-id })
)

;; Get program enrollment
(define-read-only (get-enrollment (program-id uint) (participant principal))
  (map-get? program-enrollments { program-id: program-id, participant: participant })
)

;; Check access permission
(define-read-only (has-access (user principal) (resource-type (string-ascii 30)))
  (default-to false (get has-access (map-get? access-permissions { user: user, resource-type: resource-type })))
)

;; Check if membership is active
(define-read-only (is-membership-active (user principal))
  (match (map-get? users { user: user })
    user-data (and
      (get verified user-data)
      (> (get membership-expires user-data) block-height)
    )
    false
  )
)

;; Get user community points
(define-read-only (get-community-points (user principal))
  (default-to u0 (get community-points (map-get? users { user: user })))
)

;; Get total user count
(define-read-only (get-user-count)
  (var-get user-counter)
)

;; Get total program count
(define-read-only (get-program-count)
  (var-get program-counter)
)

;; Check if user is enrolled in program
(define-read-only (is-enrolled (program-id uint) (participant principal))
  (is-some (map-get? program-enrollments { program-id: program-id, participant: participant }))
)
