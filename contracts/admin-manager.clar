;; Admin Manager Contract
;; School and fee management, administrative functions

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u600))
(define-constant ERR-NOT-FOUND (err u601))
(define-constant ERR-ALREADY-EXISTS (err u602))
(define-constant ERR-INVALID-PARAMETERS (err u603))
(define-constant ERR-INSUFFICIENT-PRIVILEGES (err u604))
(define-constant ERR-SCHOOL-SUSPENDED (err u605))
(define-constant ERR-INVALID-FEE-STRUCTURE (err u606))

;; Data Variables
(define-data-var system-admin principal tx-sender)
(define-data-var total-registered-schools uint u0)
(define-data-var total-approved-schools uint u0)
(define-data-var min-course-fee uint u100)
(define-data-var max-course-fee uint u1000000)
(define-data-var platform-revenue uint u0)

;; Data Maps
(define-map registered-schools principal {
    name: (string-ascii 100),
    registration-number: (string-ascii 50),
    address: (string-ascii 200),
    city: (string-ascii 50),
    country: (string-ascii 50),
    contact-email: (string-ascii 100),
    phone: (string-ascii 20),
    website: (optional (string-ascii 200)),
    accreditation-body: (string-ascii 100),
    accreditation-status: (string-ascii 50),
    registration-date: uint,
    approval-date: uint,
    last-updated: uint,
    status: (string-ascii 20),
    approved-by: (optional principal),
    verification-documents: (list 5 (string-ascii 200)),
    total-students-enrolled: uint,
    total-courses-offered: uint,
    success-rate: uint,
    reputation-score: uint
})

(define-map course-catalog uint {
    school: principal,
    course-name: (string-ascii 200),
    course-code: (string-ascii 20),
    description: (string-ascii 500),
    category: (string-ascii 50),
    duration-weeks: uint,
    fee-amount: uint,
    prerequisites: (list 5 (string-ascii 100)),
    instructor: (string-ascii 100),
    max-students: uint,
    current-enrollments: uint,
    course-status: (string-ascii 20),
    created-date: uint,
    start-date: uint,
    end-date: uint,
    certification-offered: bool
})

(define-map fee-structures principal {
    base-fee: uint,
    registration-fee: uint,
    material-fee: uint,
    examination-fee: uint,
    certification-fee: uint,
    late-payment-penalty: uint,
    refund-policy-days: uint,
    partial-refund-percentage: uint,
    no-refund-threshold-days: uint,
    payment-plan-available: bool,
    discount-programs: (list 3 {
        program-name: (string-ascii 50),
        discount-percentage: uint,
        eligibility-criteria: (string-ascii 200)
    }),
    last-updated: uint,
    updated-by: principal
})

(define-map school-administrators principal (list 5 principal))
(define-map admin-privileges principal {
    school: principal,
    role: (string-ascii 50),
    can-approve-enrollments: bool,
    can-confirm-attendance: bool,
    can-issue-certificates: bool,
    can-process-refunds: bool,
    can-update-course-info: bool,
    can-manage-fees: bool,
    granted-by: principal,
    granted-date: uint,
    last-active: uint,
    status: (string-ascii 20)
})

(define-map school-performance principal {
    total-escrows-processed: uint,
    total-revenue-generated: uint,
    successful-completions: uint,
    refunds-issued: uint,
    disputes-resolved: uint,
    average-student-rating: uint,
    compliance-score: uint,
    last-audit-date: uint,
    audit-status: (string-ascii 20),
    improvement-areas: (list 3 (string-ascii 100))
})

(define-map pending-school-applications principal {
    application-data: {
        name: (string-ascii 100),
        registration-number: (string-ascii 50),
        accreditation-status: (string-ascii 50),
        contact-email: (string-ascii 100),
        documentation-urls: (list 3 (string-ascii 200))
    },
    submitted-date: uint,
    reviewer: (optional principal),
    review-status: (string-ascii 20),
    review-notes: (optional (string-ascii 500)),
    approval-conditions: (list 3 (string-ascii 200))
})

(define-map system-settings (string-ascii 50) {
    setting-value: (string-ascii 200),
    setting-type: (string-ascii 20),
    updated-by: principal,
    updated-date: uint,
    description: (string-ascii 300)
})

;; Public Functions

;; Submit school registration application
(define-public (submit-school-application 
    (name (string-ascii 100))
    (registration-number (string-ascii 50))
    (accreditation-status (string-ascii 50))
    (contact-email (string-ascii 100))
    (documentation-urls (list 3 (string-ascii 200))))
    (let ((caller tx-sender))
        (asserts! (is-none (map-get? pending-school-applications caller)) ERR-ALREADY-EXISTS)
        (asserts! (is-none (map-get? registered-schools caller)) ERR-ALREADY-EXISTS)
        (asserts! (> (len name) u0) ERR-INVALID-PARAMETERS)
        (asserts! (> (len registration-number) u0) ERR-INVALID-PARAMETERS)
        
        (map-set pending-school-applications caller {
            application-data: {
                name: name,
                registration-number: registration-number,
                accreditation-status: accreditation-status,
                contact-email: contact-email,
                documentation-urls: documentation-urls
            },
            submitted-date: stacks-block-height,
            reviewer: none,
            review-status: "pending",
            review-notes: none,
            approval-conditions: (list)
        })
        (ok true)
    )
)

;; Approve school registration (admin function)
(define-public (approve-school-registration 
    (school-principal principal)
    (address (string-ascii 200))
    (city (string-ascii 50))
    (country (string-ascii 50))
    (phone (string-ascii 20))
    (accreditation-body (string-ascii 100)))
    (let ((caller tx-sender)
          (application (unwrap! (map-get? pending-school-applications school-principal) ERR-NOT-FOUND))
          (app-data (get application-data application)))
        
        (asserts! (is-eq caller (var-get system-admin)) ERR-UNAUTHORIZED)
        (asserts! (is-eq (get review-status application) "pending") ERR-INVALID-PARAMETERS)
        
        ;; Create registered school record
        (map-set registered-schools school-principal {
            name: (get name app-data),
            registration-number: (get registration-number app-data),
            address: address,
            city: city,
            country: country,
            contact-email: (get contact-email app-data),
            phone: phone,
            website: none,
            accreditation-body: accreditation-body,
            accreditation-status: (get accreditation-status app-data),
            registration-date: (get submitted-date application),
            approval-date: stacks-block-height,
            last-updated: stacks-block-height,
            status: "approved",
            approved-by: (some caller),
            verification-documents: (get documentation-urls app-data),
            total-students-enrolled: u0,
            total-courses-offered: u0,
            success-rate: u85,
            reputation-score: u75
        })
        
        ;; Initialize school performance tracking
        (map-set school-performance school-principal {
            total-escrows-processed: u0,
            total-revenue-generated: u0,
            successful-completions: u0,
            refunds-issued: u0,
            disputes-resolved: u0,
            average-student-rating: u75,
            compliance-score: u80,
            last-audit-date: u0,
            audit-status: "not-audited",
            improvement-areas: (list)
        })
        
        ;; Initialize default fee structure
        (map-set fee-structures school-principal {
            base-fee: u1000,
            registration-fee: u100,
            material-fee: u200,
            examination-fee: u150,
            certification-fee: u100,
            late-payment-penalty: u50,
            refund-policy-days: u14,
            partial-refund-percentage: u70,
            no-refund-threshold-days: u7,
            payment-plan-available: true,
            discount-programs: (list),
            last-updated: stacks-block-height,
            updated-by: caller
        })
        
        ;; Update application status
        (map-set pending-school-applications school-principal 
            (merge application {
                reviewer: (some caller),
                review-status: "approved"
            }))
        
        ;; Make school principal an admin
        (map-set school-administrators school-principal (list school-principal))
        (map-set admin-privileges school-principal {
            school: school-principal,
            role: "primary-admin",
            can-approve-enrollments: true,
            can-confirm-attendance: true,
            can-issue-certificates: true,
            can-process-refunds: true,
            can-update-course-info: true,
            can-manage-fees: true,
            granted-by: caller,
            granted-date: stacks-block-height,
            last-active: stacks-block-height,
            status: "active"
        })
        
        ;; Update counters
        (var-set total-registered-schools (+ (var-get total-registered-schools) u1))
        (var-set total-approved-schools (+ (var-get total-approved-schools) u1))
        
        (ok true)
    )
)

;; Add course to catalog
(define-public (add-course-to-catalog
    (course-name (string-ascii 200))
    (course-code (string-ascii 20))
    (description (string-ascii 500))
    (category (string-ascii 50))
    (duration-weeks uint)
    (fee-amount uint)
    (instructor (string-ascii 100))
    (max-students uint)
    (start-date uint)
    (end-date uint))
    (let ((caller tx-sender)
          (school-record (unwrap! (map-get? registered-schools caller) ERR-NOT-FOUND))
          (admin-privs (unwrap! (map-get? admin-privileges caller) ERR-UNAUTHORIZED))
          (course-id (var-get total-registered-schools))) ;; Simple ID generation
        
        (asserts! (is-eq (get status school-record) "approved") ERR-SCHOOL-SUSPENDED)
        (asserts! (get can-update-course-info admin-privs) ERR-INSUFFICIENT-PRIVILEGES)
        (asserts! (> (len course-name) u0) ERR-INVALID-PARAMETERS)
        (asserts! (and (>= fee-amount (var-get min-course-fee)) (<= fee-amount (var-get max-course-fee))) ERR-INVALID-FEE-STRUCTURE)
        (asserts! (> end-date start-date) ERR-INVALID-PARAMETERS)
        (asserts! (> max-students u0) ERR-INVALID-PARAMETERS)
        
        (map-set course-catalog course-id {
            school: caller,
            course-name: course-name,
            course-code: course-code,
            description: description,
            category: category,
            duration-weeks: duration-weeks,
            fee-amount: fee-amount,
            prerequisites: (list),
            instructor: instructor,
            max-students: max-students,
            current-enrollments: u0,
            course-status: "active",
            created-date: stacks-block-height,
            start-date: start-date,
            end-date: end-date,
            certification-offered: true
        })
        
        ;; Update school record
        (map-set registered-schools caller 
            (merge school-record {
                total-courses-offered: (+ (get total-courses-offered school-record) u1),
                last-updated: stacks-block-height
            }))
        
        (ok course-id)
    )
)

;; Update fee structure
(define-public (update-fee-structure
    (base-fee uint)
    (registration-fee uint)
    (material-fee uint)
    (examination-fee uint)
    (certification-fee uint)
    (refund-policy-days uint)
    (partial-refund-percentage uint))
    (let ((caller tx-sender)
          (school-record (unwrap! (map-get? registered-schools caller) ERR-NOT-FOUND))
          (admin-privs (unwrap! (map-get? admin-privileges caller) ERR-UNAUTHORIZED)))
        
        (asserts! (is-eq (get status school-record) "approved") ERR-SCHOOL-SUSPENDED)
        (asserts! (get can-manage-fees admin-privs) ERR-INSUFFICIENT-PRIVILEGES)
        (asserts! (> base-fee u0) ERR-INVALID-FEE-STRUCTURE)
        (asserts! (<= partial-refund-percentage u100) ERR-INVALID-PARAMETERS)
        (asserts! (> refund-policy-days u0) ERR-INVALID-PARAMETERS)
        
        (map-set fee-structures caller {
            base-fee: base-fee,
            registration-fee: registration-fee,
            material-fee: material-fee,
            examination-fee: examination-fee,
            certification-fee: certification-fee,
            late-payment-penalty: u50,
            refund-policy-days: refund-policy-days,
            partial-refund-percentage: partial-refund-percentage,
            no-refund-threshold-days: u7,
            payment-plan-available: true,
            discount-programs: (list),
            last-updated: stacks-block-height,
            updated-by: caller
        })
        (ok true)
    )
)

;; Add school administrator
(define-public (add-school-administrator
    (new-admin principal)
    (role (string-ascii 50))
    (permissions-level uint))
    (let ((caller tx-sender)
          (school-record (unwrap! (map-get? registered-schools caller) ERR-NOT-FOUND))
          (caller-privs (unwrap! (map-get? admin-privileges caller) ERR-UNAUTHORIZED))
          (current-admins (default-to (list) (map-get? school-administrators caller))))
        
        (asserts! (is-eq (get status school-record) "approved") ERR-SCHOOL-SUSPENDED)
        (asserts! (is-eq (get role caller-privs) "primary-admin") ERR-INSUFFICIENT-PRIVILEGES)
        (asserts! (is-none (map-get? admin-privileges new-admin)) ERR-ALREADY-EXISTS)
        (asserts! (< (len current-admins) u5) ERR-INVALID-PARAMETERS)
        
        ;; Add admin privileges based on level
        (map-set admin-privileges new-admin {
            school: caller,
            role: role,
            can-approve-enrollments: (>= permissions-level u2),
            can-confirm-attendance: (>= permissions-level u1),
            can-issue-certificates: (>= permissions-level u3),
            can-process-refunds: (>= permissions-level u4),
            can-update-course-info: (>= permissions-level u3),
            can-manage-fees: (>= permissions-level u5),
            granted-by: caller,
            granted-date: stacks-block-height,
            last-active: stacks-block-height,
            status: "active"
        })
        
        ;; Update admin list
        (map-set school-administrators caller 
            (unwrap! (as-max-len? (append current-admins new-admin) u5) ERR-INVALID-PARAMETERS))
        
        (ok true)
    )
)

;; Suspend school (system admin only)
(define-public (suspend-school (school principal) (reason (string-ascii 200)))
    (let ((caller tx-sender)
          (school-record (unwrap! (map-get? registered-schools school) ERR-NOT-FOUND)))
        
        (asserts! (is-eq caller (var-get system-admin)) ERR-UNAUTHORIZED)
        (asserts! (not (is-eq (get status school-record) "suspended")) ERR-INVALID-PARAMETERS)
        (asserts! (> (len reason) u10) ERR-INVALID-PARAMETERS)
        
        (map-set registered-schools school 
            (merge school-record {
                status: "suspended",
                last-updated: stacks-block-height
            }))
        
        (ok true)
    )
)

;; Update school performance metrics (system admin only)
(define-public (update-school-performance
    (school principal)
    (successful-completions uint)
    (refunds-issued uint)
    (average-rating uint)
    (compliance-score uint))
    (let ((caller tx-sender)
          (current-performance (unwrap! (map-get? school-performance school) ERR-NOT-FOUND)))
        
        (asserts! (is-eq caller (var-get system-admin)) ERR-UNAUTHORIZED)
        (asserts! (<= average-rating u100) ERR-INVALID-PARAMETERS)
        (asserts! (<= compliance-score u100) ERR-INVALID-PARAMETERS)
        
        (map-set school-performance school 
            (merge current-performance {
                successful-completions: successful-completions,
                refunds-issued: refunds-issued,
                average-student-rating: average-rating,
                compliance-score: compliance-score,
                last-audit-date: stacks-block-height,
                audit-status: "completed"
            }))
        
        (ok true)
    )
)

;; Set system setting (admin only)
(define-public (set-system-setting
    (setting-key (string-ascii 50))
    (setting-value (string-ascii 200))
    (setting-type (string-ascii 20))
    (description (string-ascii 300)))
    (let ((caller tx-sender))
        
        (asserts! (is-eq caller (var-get system-admin)) ERR-UNAUTHORIZED)
        (asserts! (> (len setting-key) u0) ERR-INVALID-PARAMETERS)
        (asserts! (> (len setting-value) u0) ERR-INVALID-PARAMETERS)
        
        (map-set system-settings setting-key {
            setting-value: setting-value,
            setting-type: setting-type,
            updated-by: caller,
            updated-date: stacks-block-height,
            description: description
        })
        
        (ok true)
    )
)

;; Read-only Functions

;; Get registered school details
(define-read-only (get-registered-school (school principal))
    (map-get? registered-schools school)
)

;; Get pending application
(define-read-only (get-pending-application (school principal))
    (map-get? pending-school-applications school)
)

;; Get course details
(define-read-only (get-course-details (course-id uint))
    (map-get? course-catalog course-id)
)

;; Get fee structure
(define-read-only (get-fee-structure (school principal))
    (map-get? fee-structures school)
)

;; Get school administrators
(define-read-only (get-school-administrators (school principal))
    (map-get? school-administrators school)
)

;; Get admin privileges
(define-read-only (get-admin-privileges (admin principal))
    (map-get? admin-privileges admin)
)

;; Get school performance
(define-read-only (get-school-performance (school principal))
    (map-get? school-performance school)
)

;; Get system setting
(define-read-only (get-system-setting (setting-key (string-ascii 50)))
    (map-get? system-settings setting-key)
)

;; Get system statistics
(define-read-only (get-system-statistics)
    {
        total-registered-schools: (var-get total-registered-schools),
        total-approved-schools: (var-get total-approved-schools),
        min-course-fee: (var-get min-course-fee),
        max-course-fee: (var-get max-course-fee),
        platform-revenue: (var-get platform-revenue)
    }
)

;; Check if school is approved
(define-read-only (is-school-approved (school principal))
    (match (map-get? registered-schools school)
        school-record (is-eq (get status school-record) "approved")
        false
    )
)

;; Calculate school rating
(define-read-only (calculate-school-rating (school principal))
    (match (map-get? school-performance school)
        performance
        (let ((completion-rate (if (> (get total-escrows-processed performance) u0)
                (/ (* (get successful-completions performance) u100) (get total-escrows-processed performance))
                u0))
              (student-satisfaction (get average-student-rating performance))
              (compliance (get compliance-score performance))
              (overall-rating (/ (+ completion-rate student-satisfaction compliance) u3)))
            (some overall-rating)
        )
        none
    )
)
