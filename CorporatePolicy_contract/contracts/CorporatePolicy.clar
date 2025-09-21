
;; title: CorporatePolicy
;; version: 1.0.0
;; summary: A workplace democracy system for company rule-making and employee handbook updates
;; description: This contract enables employees to propose, vote on, and implement company policies democratically

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_PROPOSAL (err u103))
(define-constant ERR_VOTING_CLOSED (err u104))
(define-constant ERR_ALREADY_VOTED (err u105))
(define-constant ERR_NOT_EMPLOYEE (err u106))
(define-constant ERR_INSUFFICIENT_VOTES (err u107))

;; Policy status constants
(define-constant STATUS_PENDING u1)
(define-constant STATUS_ACTIVE u2)
(define-constant STATUS_VOTING u3)
(define-constant STATUS_APPROVED u4)
(define-constant STATUS_REJECTED u5)

;; Data Variables
(define-data-var next-policy-id uint u1)
(define-data-var voting-period uint u1008) ;; blocks (~1 week)
(define-data-var min-votes-required uint u3)
(define-data-var approval-threshold uint u51) ;; 51% approval required

;; Data Maps
;; Employee registry
(define-map employees
    principal
    {
        is-active: bool,
        department: (string-ascii 50),
        join-block: uint
    }
)

;; Policy storage
(define-map policies
    uint
    {
        title: (string-ascii 100),
        description: (string-ascii 500),
        proposer: principal,
        status: uint,
        created-at: uint,
        voting-ends-at: (optional uint),
        votes-for: uint,
        votes-against: uint,
        total-votes: uint
    }
)

;; Vote tracking
(define-map votes
    {policy-id: uint, voter: principal}
    {
        vote: bool, ;; true for yes, false for no
        voted-at: uint
    }
)

;; Company handbook/policy content
(define-map policy-content
    uint
    {
        content: (string-ascii 1000),
        effective-date: (optional uint)
    }
)

;; Public Functions

;; Employee Management Functions
(define-public (register-employee (employee principal) (department (string-ascii 50)))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (is-none (map-get? employees employee)) ERR_ALREADY_EXISTS)
        (map-set employees employee {
            is-active: true,
            department: department,
            join-block: block-height
        })
        (ok true)
    )
)

(define-public (deactivate-employee (employee principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (match (map-get? employees employee)
            employee-data (begin
                (map-set employees employee (merge employee-data {is-active: false}))
                (ok true)
            )
            ERR_NOT_FOUND
        )
    )
)

;; Policy Proposal Functions
(define-public (propose-policy
    (title (string-ascii 100))
    (description (string-ascii 500))
    (content (string-ascii 1000))
)
    (let
        (
            (policy-id (var-get next-policy-id))
            (employee-data (unwrap! (map-get? employees tx-sender) ERR_NOT_EMPLOYEE))
        )
        (asserts! (get is-active employee-data) ERR_NOT_EMPLOYEE)
        (asserts! (> (len title) u0) ERR_INVALID_PROPOSAL)
        (asserts! (> (len description) u0) ERR_INVALID_PROPOSAL)

        ;; Create policy record
        (map-set policies policy-id {
            title: title,
            description: description,
            proposer: tx-sender,
            status: STATUS_PENDING,
            created-at: block-height,
            voting-ends-at: none,
            votes-for: u0,
            votes-against: u0,
            total-votes: u0
        })

        ;; Store policy content
        (map-set policy-content policy-id {
            content: content,
            effective-date: none
        })

        ;; Increment policy ID counter
        (var-set next-policy-id (+ policy-id u1))
        (ok policy-id)
    )
)

(define-public (start-voting (policy-id uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (match (map-get? policies policy-id)
            policy-data (begin
                (asserts! (is-eq (get status policy-data) STATUS_PENDING) ERR_INVALID_PROPOSAL)
                (map-set policies policy-id (merge policy-data {
                    status: STATUS_VOTING,
                    voting-ends-at: (some (+ block-height (var-get voting-period)))
                }))
                (ok true)
            )
            ERR_NOT_FOUND
        )
    )
)

;; Voting Functions
(define-public (vote-on-policy (policy-id uint) (vote-yes bool))
    (let
        (
            (employee-data (unwrap! (map-get? employees tx-sender) ERR_NOT_EMPLOYEE))
            (policy-data (unwrap! (map-get? policies policy-id) ERR_NOT_FOUND))
            (vote-key {policy-id: policy-id, voter: tx-sender})
        )
        (asserts! (get is-active employee-data) ERR_NOT_EMPLOYEE)
        (asserts! (is-eq (get status policy-data) STATUS_VOTING) ERR_VOTING_CLOSED)
        (asserts! (is-none (map-get? votes vote-key)) ERR_ALREADY_VOTED)

        ;; Check if voting period has ended
        (match (get voting-ends-at policy-data)
            voting-end-block (asserts! (<= block-height voting-end-block) ERR_VOTING_CLOSED)
            false ;; Should not happen for voting status
        )

        ;; Record the vote
        (map-set votes vote-key {
            vote: vote-yes,
            voted-at: block-height
        })

        ;; Update vote counts
        (let
            (
                (new-votes-for (if vote-yes (+ (get votes-for policy-data) u1) (get votes-for policy-data)))
                (new-votes-against (if vote-yes (get votes-against policy-data) (+ (get votes-against policy-data) u1)))
                (new-total-votes (+ (get total-votes policy-data) u1))
            )
            (map-set policies policy-id (merge policy-data {
                votes-for: new-votes-for,
                votes-against: new-votes-against,
                total-votes: new-total-votes
            }))
        )
        (ok true)
    )
)

;; Policy Finalization Functions
(define-public (finalize-policy (policy-id uint))
    (let
        (
            (policy-data (unwrap! (map-get? policies policy-id) ERR_NOT_FOUND))
            (min-votes (var-get min-votes-required))
            (threshold (var-get approval-threshold))
        )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status policy-data) STATUS_VOTING) ERR_INVALID_PROPOSAL)

        ;; Check if voting period has ended
        (match (get voting-ends-at policy-data)
            voting-end-block (asserts! (> block-height voting-end-block) ERR_VOTING_CLOSED)
            false ;; Should not happen for voting status
        )

        ;; Check if minimum votes reached
        (asserts! (>= (get total-votes policy-data) min-votes) ERR_INSUFFICIENT_VOTES)

        ;; Calculate approval percentage (multiply by 100 to avoid decimals)
        (let
            (
                (approval-percentage (/ (* (get votes-for policy-data) u100) (get total-votes policy-data)))
                (policy-approved (>= approval-percentage threshold))
                (new-status (if policy-approved STATUS_APPROVED STATUS_REJECTED))
            )
            ;; Update policy status
            (map-set policies policy-id (merge policy-data {status: new-status}))

            ;; If approved, set effective date for policy content
            (if policy-approved
                (match (map-get? policy-content policy-id)
                    content-data (map-set policy-content policy-id
                        (merge content-data {effective-date: (some block-height)}))
                    false
                )
                true
            )
            (ok policy-approved)
        )
    )
)

;; Administrative Functions
(define-public (update-voting-period (new-period uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (> new-period u0) ERR_INVALID_PROPOSAL)
        (var-set voting-period new-period)
        (ok true)
    )
)

(define-public (update-min-votes (new-min uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (> new-min u0) ERR_INVALID_PROPOSAL)
        (var-set min-votes-required new-min)
        (ok true)
    )
)

(define-public (update-approval-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (and (> new-threshold u0) (<= new-threshold u100)) ERR_INVALID_PROPOSAL)
        (var-set approval-threshold new-threshold)
        (ok true)
    )
)
