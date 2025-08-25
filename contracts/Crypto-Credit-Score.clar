;; Crypto Credit Score Smart Contract
;; Tracks borrowing and lending history to calculate credit scores

;; Constants
(define-constant ERR_UNAUTHORIZED (err u401))
(define-constant ERR_INVALID_AMOUNT (err u402))
(define-constant ERR_USER_NOT_FOUND (err u404))

;; Data Variables
(define-data-var contract-owner principal tx-sender)

;; Data Maps
(define-map user-borrow-history 
    principal 
    {
        total-borrowed: uint,
        total-repaid: uint,
        active-loans: uint,
        defaults: uint,
        borrow-count: uint
    }
)

(define-map user-lend-history 
    principal 
    {
        total-lent: uint,
        total-repaid-to-lender: uint,
        active-loans-given: uint,
        defaults-received: uint,
        lend-count: uint
    }
)

(define-map loan-records
    uint
    {
        borrower: principal,
        lender: principal,
        amount: uint,
        repaid-amount: uint,
        is-active: bool,
        is-defaulted: bool,
        created-at: uint
    }
)

(define-data-var next-loan-id uint u1)

;; Private Functions
(define-private (get-or-create-borrow-history (user principal))
    (default-to 
        {
            total-borrowed: u0,
            total-repaid: u0,
            active-loans: u0,
            defaults: u0,
            borrow-count: u0
        }
        (map-get? user-borrow-history user)
    )
)

(define-private (get-or-create-lend-history (user principal))
    (default-to 
        {
            total-lent: u0,
            total-repaid-to-lender: u0,
            active-loans-given: u0,
            defaults-received: u0,
            lend-count: u0
        }
        (map-get? user-lend-history user)
    )
)

(define-private (calculate-credit-score-internal (borrow-history (tuple (total-borrowed uint) (total-repaid uint) (active-loans uint) (defaults uint) (borrow-count uint))) (lend-history (tuple (total-lent uint) (total-repaid-to-lender uint) (active-loans-given uint) (defaults-received uint) (lend-count uint))))
    (let (
        (repayment-ratio (if (is-eq (get total-borrowed borrow-history) u0) 
                            u100 
                            (/ (* (get total-repaid borrow-history) u100) (get total-borrowed borrow-history))))
        (default-penalty (if (> (get defaults borrow-history) u0) 
                            (- u100 (* (get defaults borrow-history) u20)) 
                            u100))
        (lending-bonus (if (> (get total-lent lend-history) u0) u20 u0))
        (activity-bonus (if (> (+ (get borrow-count borrow-history) (get lend-count lend-history)) u5) u10 u0))
    )
    (let (
        (base-score (+ repayment-ratio lending-bonus activity-bonus))
        (final-score (/ (* base-score default-penalty) u100))
    )
    (if (> final-score u850) u850 final-score)
    ))
)

;; Public Functions
(define-public (record-loan (borrower principal) (lender principal) (amount uint))
    (let (
        (loan-id (var-get next-loan-id))
        (current-borrow-history (get-or-create-borrow-history borrower))
        (current-lend-history (get-or-create-lend-history lender))
    )
    (begin
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)

        (map-set loan-records loan-id {
            borrower: borrower,
            lender: lender,
            amount: amount,
            repaid-amount: u0,
            is-active: true,
            is-defaulted: false,
            created-at: block-height
        })

        (map-set user-borrow-history borrower {
            total-borrowed: (+ (get total-borrowed current-borrow-history) amount),
            total-repaid: (get total-repaid current-borrow-history),
            active-loans: (+ (get active-loans current-borrow-history) u1),
            defaults: (get defaults current-borrow-history),
            borrow-count: (+ (get borrow-count current-borrow-history) u1)
        })

        (map-set user-lend-history lender {
            total-lent: (+ (get total-lent current-lend-history) amount),
            total-repaid-to-lender: (get total-repaid-to-lender current-lend-history),
            active-loans-given: (+ (get active-loans-given current-lend-history) u1),
            defaults-received: (get defaults-received current-lend-history),
            lend-count: (+ (get lend-count current-lend-history) u1)
        })

        (var-set next-loan-id (+ loan-id u1))
        (ok loan-id)
    ))
)

(define-public (record-repayment (loan-id uint) (repayment-amount uint))
    (let (
        (loan-data (unwrap! (map-get? loan-records loan-id) ERR_USER_NOT_FOUND))
        (borrower (get borrower loan-data))
        (lender (get lender loan-data))
        (current-borrow-history (get-or-create-borrow-history borrower))
        (current-lend-history (get-or-create-lend-history lender))
        (new-repaid-amount (+ (get repaid-amount loan-data) repayment-amount))
        (is-fully-repaid (>= new-repaid-amount (get amount loan-data)))
    )
    (begin
        (asserts! (> repayment-amount u0) ERR_INVALID_AMOUNT)
        (asserts! (get is-active loan-data) ERR_UNAUTHORIZED)

        (map-set loan-records loan-id (merge loan-data {
            repaid-amount: new-repaid-amount,
            is-active: (not is-fully-repaid)
        }))

        (map-set user-borrow-history borrower {
            total-borrowed: (get total-borrowed current-borrow-history),
            total-repaid: (+ (get total-repaid current-borrow-history) repayment-amount),
            active-loans: (if is-fully-repaid 
                             (- (get active-loans current-borrow-history) u1) 
                             (get active-loans current-borrow-history)),
            defaults: (get defaults current-borrow-history),
            borrow-count: (get borrow-count current-borrow-history)
        })

        (map-set user-lend-history lender {
            total-lent: (get total-lent current-lend-history),
            total-repaid-to-lender: (+ (get total-repaid-to-lender current-lend-history) repayment-amount),
            active-loans-given: (if is-fully-repaid 
                                   (- (get active-loans-given current-lend-history) u1) 
                                   (get active-loans-given current-lend-history)),
            defaults-received: (get defaults-received current-lend-history),
            lend-count: (get lend-count current-lend-history)
        })

        (ok is-fully-repaid)
    ))
)

(define-public (record-default (loan-id uint))
    (let (
        (loan-data (unwrap! (map-get? loan-records loan-id) ERR_USER_NOT_FOUND))
        (borrower (get borrower loan-data))
        (lender (get lender loan-data))
        (current-borrow-history (get-or-create-borrow-history borrower))
        (current-lend-history (get-or-create-lend-history lender))
    )
    (begin
        (asserts! (get is-active loan-data) ERR_UNAUTHORIZED)

        (map-set loan-records loan-id (merge loan-data {
            is-active: false,
            is-defaulted: true
        }))

        (map-set user-borrow-history borrower {
            total-borrowed: (get total-borrowed current-borrow-history),
            total-repaid: (get total-repaid current-borrow-history),
            active-loans: (- (get active-loans current-borrow-history) u1),
            defaults: (+ (get defaults current-borrow-history) u1),
            borrow-count: (get borrow-count current-borrow-history)
        })

        (map-set user-lend-history lender {
            total-lent: (get total-lent current-lend-history),
            total-repaid-to-lender: (get total-repaid-to-lender current-lend-history),
            active-loans-given: (- (get active-loans-given current-lend-history) u1),
            defaults-received: (+ (get defaults-received current-lend-history) u1),
            lend-count: (get lend-count current-lend-history)
        })

        (ok true)
    ))
)

;; Read-Only Functions
(define-read-only (get-credit-score (user principal))
    (let (
        (borrow-history (get-or-create-borrow-history user))
        (lend-history (get-or-create-lend-history user))
    )
    (calculate-credit-score-internal borrow-history lend-history)
    )
)

(define-read-only (get-user-borrow-history (user principal))
    (get-or-create-borrow-history user)
)

(define-read-only (get-user-lend-history (user principal))
    (get-or-create-lend-history user)
)

(define-read-only (get-loan-details (loan-id uint))
    (map-get? loan-records loan-id)
)

(define-read-only (get-user-full-profile (user principal))
    (let (
        (borrow-history (get-or-create-borrow-history user))
        (lend-history (get-or-create-lend-history user))
        (credit-score (calculate-credit-score-internal borrow-history lend-history))
    )
    {
        borrow-history: borrow-history,
        lend-history: lend-history,
        credit-score: credit-score
    }
    )
)