;; Escrow Manager Contract
;; Core functionality for managing school fee escrow and payments

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u500))
(define-constant ERR-NOT-FOUND (err u501))
(define-constant ERR-ALREADY-EXISTS (err u502))
(define-constant ERR-INVALID-AMOUNT (err u503))
(define-constant ERR-ESCROW-NOT-ACTIVE (err u504))
(define-constant ERR-INSUFFICIENT-FUNDS (err u505))
(define-constant ERR-INVALID-STATUS (err u506))
(define-constant ERR-COURSE-NOT-COMPLETED (err u507))
(define-constant ERR-DEADLINE-PASSED (err u508))

;; Data Variables
(define-data-var next-escrow-id uint u1)
(define-data-var total-escrows-created uint u0)
(define-data-var total-funds-escrowed uint u0)
(define-data-var platform-fee-rate uint u200) ;; 2% = 200 basis points
(define-data-var contract-admin principal tx-sender)

;; Data Maps
(define-map escrows uint {
    student: principal,
    school: principal,
    course-name: (string-ascii 200),
    amount: uint,
    platform-fee: uint,
    school-fee: uint,
    net-amount: uint,
    deposit-date: uint,
    course-start-date: uint,
    course-end-date: uint,
    attendance-confirmed: bool,
    completion-confirmed: bool,
    refund-requested: bool,
    status: (string-ascii 20),
    created-at: uint,
    last-updated: uint,
    dispute-raised: bool,
    resolution-deadline: uint
})

(define-map student-escrows principal (list 20 uint))
(define-map school-escrows principal (list 100 uint))
(define-map course-escrows (string-ascii 200) (list 50 uint))

(define-map escrow-payments uint (list 10 {
    payment-type: (string-ascii 50),
    recipient: principal,
    amount: uint,
    payment-date: uint,
    transaction-id: (optional (string-ascii 100)),
    status: (string-ascii 20)
}))

(define-map attendance-records uint (list 30 {
    date: uint,
    status: (string-ascii 20),
    confirmed-by: principal,
    notes: (optional (string-ascii 200)),
    verification-method: (string-ascii 50)
}))

(define-map student-profiles principal {
    name: (string-ascii 100),
    email: (string-ascii 100),
    phone: (optional (string-ascii 20)),
    student-id: (string-ascii 50),
    institution: (string-ascii 100),
    program: (string-ascii 100),
    enrollment-date: uint,
    total-escrows: uint,
    completed-courses: uint,
    refunds-received: uint,
    reputation-score: uint,
    verification-status: (string-ascii 20)
})

(define-map school-profiles principal {
    name: (string-ascii 100),
    registration-number: (string-ascii 50),
    address: (string-ascii 200),
    contact-email: (string-ascii 100),
    phone: (string-ascii 20),
    website: (optional (string-ascii 200)),
    accreditation-status: (string-ascii 50),
    total-students: uint,
    total-courses: uint,
    total-revenue: uint,
    success-rate: uint,
    verification-level: (string-ascii 20),
    registration-date: uint
})

(define-map refund-requests uint {
    escrow-id: uint,
    requester: principal,
    reason: (string-ascii 500),
    evidence: (optional (string-ascii 200)),
    request-date: uint,
    review-deadline: uint,
    reviewer: (optional principal),
    decision: (optional bool),
    decision-date: uint,
    refund-amount: uint,
    status: (string-ascii 20)
})

(define-map dispute-cases uint {
    escrow-id: uint,
    disputant: principal,
    respondent: principal,
    dispute-type: (string-ascii 50),
    description: (string-ascii 500),
    evidence-urls: (list 5 (string-ascii 200)),
    filed-date: uint,
    resolution-deadline: uint,
    mediator: (optional principal),
    resolution: (optional (string-ascii 500)),
    final-decision: (optional bool),
    status: (string-ascii 20)
})

;; Public Functions

;; Register student profile
(define-public (register-student 
    (name (string-ascii 100))
    (email (string-ascii 100))
    (student-id (string-ascii 50))
    (institution (string-ascii 100))
    (program (string-ascii 100)))
    (let ((caller tx-sender))
        (asserts! (is-none (map-get? student-profiles caller)) ERR-ALREADY-EXISTS)
        (asserts! (> (len name) u0) ERR-INVALID-AMOUNT)
        (asserts! (> (len email) u0) ERR-INVALID-AMOUNT)
        
        (map-set student-profiles caller {
            name: name,
            email: email,
            phone: none,
            student-id: student-id,
            institution: institution,
            program: program,
            enrollment-date: stacks-block-height,
            total-escrows: u0,
            completed-courses: u0,
            refunds-received: u0,
            reputation-score: u75,
            verification-status: "unverified"
        })
        (ok true)
    )
)

;; Register school profile  
(define-public (register-school
    (name (string-ascii 100))
    (registration-number (string-ascii 50))
    (address (string-ascii 200))
    (contact-email (string-ascii 100))
    (phone (string-ascii 20))
    (accreditation-status (string-ascii 50)))
    (let ((caller tx-sender))
        (asserts! (is-none (map-get? school-profiles caller)) ERR-ALREADY-EXISTS)
        (asserts! (> (len name) u0) ERR-INVALID-AMOUNT)
        (asserts! (> (len registration-number) u0) ERR-INVALID-AMOUNT)
        
        (map-set school-profiles caller {
            name: name,
            registration-number: registration-number,
            address: address,
            contact-email: contact-email,
            phone: phone,
            website: none,
            accreditation-status: accreditation-status,
            total-students: u0,
            total-courses: u0,
            total-revenue: u0,
            success-rate: u85,
            verification-level: "basic",
            registration-date: stacks-block-height
        })
        (ok true)
    )
)

;; Create escrow for course payment
(define-public (create-escrow
    (school principal)
    (course-name (string-ascii 200))
    (amount uint)
    (course-start-date uint)
    (course-end-date uint))
    (let ((caller tx-sender)
          (escrow-id (var-get next-escrow-id))
          (student-profile (unwrap! (map-get? student-profiles caller) ERR-NOT-FOUND))
          (school-profile (unwrap! (map-get? school-profiles school) ERR-NOT-FOUND))
          (platform-fee (/ (* amount (var-get platform-fee-rate)) u10000))
          (net-amount (- amount platform-fee))
          (current-student-escrows (default-to (list) (map-get? student-escrows caller)))
          (current-school-escrows (default-to (list) (map-get? school-escrows school)))
          (current-course-escrows (default-to (list) (map-get? course-escrows course-name))))
        
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (> course-end-date course-start-date) ERR-INVALID-AMOUNT)
        (asserts! (> course-start-date stacks-block-height) ERR-INVALID-AMOUNT)
        (asserts! (> (len course-name) u0) ERR-INVALID-AMOUNT)
        
        ;; Create escrow record
        (map-set escrows escrow-id {
            student: caller,
            school: school,
            course-name: course-name,
            amount: amount,
            platform-fee: platform-fee,
            school-fee: u0,
            net-amount: net-amount,
            deposit-date: stacks-block-height,
            course-start-date: course-start-date,
            course-end-date: course-end-date,
            attendance-confirmed: false,
            completion-confirmed: false,
            refund-requested: false,
            status: "active",
            created-at: stacks-block-height,
            last-updated: stacks-block-height,
            dispute-raised: false,
            resolution-deadline: (+ course-end-date u1440) ;; ~10 days after course end
        })
        
        ;; Update tracking lists
        (map-set student-escrows caller 
            (unwrap! (as-max-len? (append current-student-escrows escrow-id) u20) ERR-INVALID-AMOUNT))
        (map-set school-escrows school 
            (unwrap! (as-max-len? (append current-school-escrows escrow-id) u100) ERR-INVALID-AMOUNT))
        (map-set course-escrows course-name 
            (unwrap! (as-max-len? (append current-course-escrows escrow-id) u50) ERR-INVALID-AMOUNT))
        
        ;; Update profiles
        (map-set student-profiles caller 
            (merge student-profile {total-escrows: (+ (get total-escrows student-profile) u1)}))
        (map-set school-profiles school 
            (merge school-profile {total-students: (+ (get total-students school-profile) u1)}))
        
        ;; Update global counters
        (var-set next-escrow-id (+ escrow-id u1))
        (var-set total-escrows-created (+ (var-get total-escrows-created) u1))
        (var-set total-funds-escrowed (+ (var-get total-funds-escrowed) amount))
        
        (ok escrow-id)
    )
)

;; Confirm student attendance (by school)
(define-public (confirm-attendance (escrow-id uint) (attendance-rate uint) (notes (optional (string-ascii 200))))
    (let ((caller tx-sender)
          (escrow (unwrap! (map-get? escrows escrow-id) ERR-NOT-FOUND))
          (current-attendance (default-to (list) (map-get? attendance-records escrow-id))))
        
        (asserts! (is-eq caller (get school escrow)) ERR-UNAUTHORIZED)
        (asserts! (is-eq (get status escrow) "active") ERR-ESCROW-NOT-ACTIVE)
        (asserts! (<= attendance-rate u100) ERR-INVALID-AMOUNT)
        (asserts! (>= stacks-block-height (get course-start-date escrow)) ERR-INVALID-STATUS)
        
        ;; Add attendance record
        (let ((attendance-record {
            date: stacks-block-height,
            status: (if (>= attendance-rate u75) "satisfactory" "unsatisfactory"),
            confirmed-by: caller,
            notes: notes,
            verification-method: "manual"
        }))
            (map-set attendance-records escrow-id 
                (unwrap! (as-max-len? (append current-attendance attendance-record) u30) ERR-INVALID-AMOUNT))
        )
        
        ;; Update escrow
        (map-set escrows escrow-id 
            (merge escrow {
                attendance-confirmed: (>= attendance-rate u75),
                last-updated: stacks-block-height
            }))
        
        (ok true)
    )
)

;; Confirm course completion (by school)
(define-public (confirm-completion (escrow-id uint) (completion-status bool) (final-grade (optional (string-ascii 10))))
    (let ((caller tx-sender)
          (escrow (unwrap! (map-get? escrows escrow-id) ERR-NOT-FOUND))
          (student-profile (unwrap! (map-get? student-profiles (get student escrow)) ERR-NOT-FOUND))
          (school-profile (unwrap! (map-get? school-profiles caller) ERR-NOT-FOUND)))
        
        (asserts! (is-eq caller (get school escrow)) ERR-UNAUTHORIZED)
        (asserts! (is-eq (get status escrow) "active") ERR-ESCROW-NOT-ACTIVE)
        (asserts! (>= stacks-block-height (get course-end-date escrow)) ERR-COURSE-NOT-COMPLETED)
        (asserts! (get attendance-confirmed escrow) ERR-INVALID-STATUS)
        
        ;; Update escrow
        (map-set escrows escrow-id 
            (merge escrow {
                completion-confirmed: completion-status,
                status: (if completion-status "completed" "failed"),
                last-updated: stacks-block-height
            }))
        
        ;; Update student profile if completed
        (if completion-status
            (map-set student-profiles (get student escrow)
                (merge student-profile {
                    completed-courses: (+ (get completed-courses student-profile) u1),
                    reputation-score: (if (< (get reputation-score student-profile) u95)
                        (+ (get reputation-score student-profile) u5)
                        (get reputation-score student-profile))
                }))
            true
        )
        
        (ok completion-status)
    )
)

;; Release funds to school
(define-public (release-funds (escrow-id uint))
    (let ((caller tx-sender)
          (escrow (unwrap! (map-get? escrows escrow-id) ERR-NOT-FOUND))
          (school-profile (unwrap! (map-get? school-profiles (get school escrow)) ERR-NOT-FOUND))
          (current-payments (default-to (list) (map-get? escrow-payments escrow-id))))
        
        (asserts! (or (is-eq caller (get student escrow)) (is-eq caller (var-get contract-admin))) ERR-UNAUTHORIZED)
        (asserts! (is-eq (get status escrow) "completed") ERR-INVALID-STATUS)
        (asserts! (get completion-confirmed escrow) ERR-COURSE-NOT-COMPLETED)
        (asserts! (not (get dispute-raised escrow)) ERR-INVALID-STATUS)
        
        ;; Create payment record
        (let ((school-payment {
            payment-type: "course-fee",
            recipient: (get school escrow),
            amount: (get net-amount escrow),
            payment-date: stacks-block-height,
            transaction-id: none,
            status: "completed"
        }))
            (map-set escrow-payments escrow-id 
                (unwrap! (as-max-len? (append current-payments school-payment) u10) ERR-INVALID-AMOUNT))
        )
        
        ;; Update escrow status
        (map-set escrows escrow-id 
            (merge escrow {
                status: "funds-released",
                last-updated: stacks-block-height
            }))
        
        ;; Update school profile
        (map-set school-profiles (get school escrow)
            (merge school-profile {
                total-revenue: (+ (get total-revenue school-profile) (get net-amount escrow))
            }))
        
        (ok (get net-amount escrow))
    )
)

;; Request refund
(define-public (request-refund (escrow-id uint) (reason (string-ascii 500)) (evidence (optional (string-ascii 200))))
    (let ((caller tx-sender)
          (escrow (unwrap! (map-get? escrows escrow-id) ERR-NOT-FOUND)))
        
        (asserts! (is-eq caller (get student escrow)) ERR-UNAUTHORIZED)
        (asserts! (is-eq (get status escrow) "active") ERR-ESCROW-NOT-ACTIVE)
        (asserts! (not (get refund-requested escrow)) ERR-ALREADY-EXISTS)
        (asserts! (> (len reason) u10) ERR-INVALID-AMOUNT)
        
        ;; Create refund request
        (map-set refund-requests escrow-id {
            escrow-id: escrow-id,
            requester: caller,
            reason: reason,
            evidence: evidence,
            request-date: stacks-block-height,
            review-deadline: (+ stacks-block-height u720), ;; ~5 days
            reviewer: none,
            decision: none,
            decision-date: u0,
            refund-amount: u0,
            status: "pending"
        })
        
        ;; Update escrow
        (map-set escrows escrow-id 
            (merge escrow {
                refund-requested: true,
                status: "refund-pending",
                last-updated: stacks-block-height
            }))
        
        (ok true)
    )
)

;; Process refund (admin function)
(define-public (process-refund (escrow-id uint) (approve bool) (refund-percentage uint))
    (let ((caller tx-sender)
          (escrow (unwrap! (map-get? escrows escrow-id) ERR-NOT-FOUND))
          (refund-request (unwrap! (map-get? refund-requests escrow-id) ERR-NOT-FOUND))
          (student-profile (unwrap! (map-get? student-profiles (get student escrow)) ERR-NOT-FOUND)))
        
        (asserts! (is-eq caller (var-get contract-admin)) ERR-UNAUTHORIZED)
        (asserts! (is-eq (get status refund-request) "pending") ERR-INVALID-STATUS)
        (asserts! (<= refund-percentage u100) ERR-INVALID-AMOUNT)
        
        (let ((refund-amount (if approve (/ (* (get amount escrow) refund-percentage) u100) u0)))
            
            ;; Update refund request
            (map-set refund-requests escrow-id 
                (merge refund-request {
                    reviewer: (some caller),
                    decision: (some approve),
                    decision-date: stacks-block-height,
                    refund-amount: refund-amount,
                    status: (if approve "approved" "rejected")
                }))
            
            ;; Update escrow
            (map-set escrows escrow-id 
                (merge escrow {
                    status: (if approve "refunded" "refund-rejected"),
                    last-updated: stacks-block-height
                }))
            
            ;; Update student profile if refunded
            (if approve
                (map-set student-profiles (get student escrow)
                    (merge student-profile {
                        refunds-received: (+ (get refunds-received student-profile) u1)
                    }))
                true
            )
            
            (ok refund-amount)
        )
    )
)

;; Read-only Functions

;; Get escrow details
(define-read-only (get-escrow-details (escrow-id uint))
    (map-get? escrows escrow-id)
)

;; Get student profile
(define-read-only (get-student-profile (student principal))
    (map-get? student-profiles student)
)

;; Get school profile
(define-read-only (get-school-profile (school principal))
    (map-get? school-profiles school)
)

;; Get student escrows
(define-read-only (get-student-escrows (student principal))
    (map-get? student-escrows student)
)

;; Get school escrows
(define-read-only (get-school-escrows (school principal))
    (map-get? school-escrows school)
)

;; Get course escrows
(define-read-only (get-course-escrows (course-name (string-ascii 200)))
    (map-get? course-escrows course-name)
)

;; Get attendance records
(define-read-only (get-attendance-records (escrow-id uint))
    (map-get? attendance-records escrow-id)
)

;; Get payment history
(define-read-only (get-payment-history (escrow-id uint))
    (map-get? escrow-payments escrow-id)
)

;; Get refund request
(define-read-only (get-refund-request (escrow-id uint))
    (map-get? refund-requests escrow-id)
)

;; Get platform statistics
(define-read-only (get-platform-stats)
    {
        total-escrows-created: (var-get total-escrows-created),
        total-funds-escrowed: (var-get total-funds-escrowed),
        next-escrow-id: (var-get next-escrow-id),
        platform-fee-rate: (var-get platform-fee-rate)
    }
)

;; Calculate escrow metrics
(define-read-only (calculate-escrow-metrics (escrow-id uint))
    (match (map-get? escrows escrow-id)
        escrow-data
        (let ((days-since-creation (/ (- stacks-block-height (get created-at escrow-data)) u144))
              (course-duration (/ (- (get course-end-date escrow-data) (get course-start-date escrow-data)) u144)))
            (some {
                escrow-age-days: days-since-creation,
                course-duration-days: course-duration,
                funds-locked: (get amount escrow-data),
                platform-fee-amount: (get platform-fee escrow-data),
                net-school-amount: (get net-amount escrow-data),
                completion-status: (get completion-confirmed escrow-data),
                attendance-status: (get attendance-confirmed escrow-data)
            })
        )
        none
    )
)
