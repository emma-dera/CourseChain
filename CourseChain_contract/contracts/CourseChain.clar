;; title: CourseChain
;; version: 1.0.0
;; summary: Academic content governance with teaching methodology approval
;; description: A decentralized platform for managing academic content and approving teaching methodologies through community governance

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-not-educator (err u106))
(define-constant err-not-reviewer (err u107))
(define-constant err-voting-closed (err u108))

;; data vars
(define-data-var course-nonce uint u0)
(define-data-var methodology-nonce uint u0)
(define-data-var voting-period uint u1440) ;; ~10 days in blocks (assuming 10 min blocks)
(define-data-var approval-threshold uint u66) ;; 66% approval needed

;; data maps

;; Educator registry
(define-map educators
    principal
    {
        registered: bool,
        reputation: uint,
        courses-created: uint
    }
)

;; Reviewer registry (can vote on methodologies)
(define-map reviewers
    principal
    {
        approved: bool,
        reviews-completed: uint
    }
)

;; Course content
(define-map courses
    uint
    {
        creator: principal,
        title: (string-ascii 100),
        description: (string-utf8 500),
        content-hash: (string-ascii 64), ;; IPFS or similar hash
        methodology-id: uint,
        status: (string-ascii 20), ;; "draft", "submitted", "approved", "rejected"
        created-at: uint,
        updated-at: uint
    }
)

;; Teaching methodologies
(define-map methodologies
    uint
    {
        proposer: principal,
        name: (string-ascii 100),
        description: (string-utf8 500),
        methodology-hash: (string-ascii 64),
        status: (string-ascii 20), ;; "proposed", "approved", "rejected"
        votes-for: uint,
        votes-against: uint,
        voting-ends: uint,
        created-at: uint
    }
)

;; Methodology votes tracking
(define-map methodology-votes
    { methodology-id: uint, voter: principal }
    { vote: bool } ;; true = for, false = against
)

;; Course reviews
(define-map course-reviews
    { course-id: uint, reviewer: principal }
    {
        approved: bool,
        feedback: (string-utf8 500),
        reviewed-at: uint
    }
)

;; public functions

;; Register as an educator
(define-public (register-educator)
    (let
        (
            (existing-educator (map-get? educators tx-sender))
        )
        (if (is-some existing-educator)
            (err err-already-exists)
            (ok (map-set educators tx-sender {
                registered: true,
                reputation: u0,
                courses-created: u0
            }))
        )
    )
)

;; Register/approve a reviewer (only contract owner)
(define-public (register-reviewer (reviewer principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set reviewers reviewer {
            approved: true,
            reviews-completed: u0
        }))
    )
)

;; Create a new course
(define-public (create-course (title (string-ascii 100)) (description (string-utf8 500)) (content-hash (string-ascii 64)) (methodology-id uint))
    (let
        (
            (educator (map-get? educators tx-sender))
            (course-id (+ (var-get course-nonce) u1))
        )
        (asserts! (is-some educator) err-not-educator)
        (asserts! (get registered (unwrap-panic educator)) err-not-educator)

        ;; Create the course
        (map-set courses course-id {
            creator: tx-sender,
            title: title,
            description: description,
            content-hash: content-hash,
            methodology-id: methodology-id,
            status: "draft",
            created-at: stacks-block-height,
            updated-at: stacks-block-height
        })

        ;; Update educator stats
        (map-set educators tx-sender (merge (unwrap-panic educator) {
            courses-created: (+ (get courses-created (unwrap-panic educator)) u1)
        }))

        ;; Increment nonce
        (var-set course-nonce course-id)
        (ok course-id)
    )
)

;; Submit course for review
(define-public (submit-course (course-id uint))
    (let
        (
            (course (unwrap! (map-get? courses course-id) err-not-found))
        )
        (asserts! (is-eq (get creator course) tx-sender) err-unauthorized)
        (asserts! (is-eq (get status course) "draft") err-invalid-status)

        (ok (map-set courses course-id (merge course {
            status: "submitted",
            updated-at: stacks-block-height
        })))
    )
)

;; Propose a new teaching methodology
(define-public (propose-methodology (name (string-ascii 100)) (description (string-utf8 500)) (methodology-hash (string-ascii 64)))
    (let
        (
            (educator (map-get? educators tx-sender))
            (methodology-id (+ (var-get methodology-nonce) u1))
            (voting-end (+ stacks-block-height (var-get voting-period)))
        )
        (asserts! (is-some educator) err-not-educator)

        (map-set methodologies methodology-id {
            proposer: tx-sender,
            name: name,
            description: description,
            methodology-hash: methodology-hash,
            status: "proposed",
            votes-for: u0,
            votes-against: u0,
            voting-ends: voting-end,
            created-at: stacks-block-height
        })

        (var-set methodology-nonce methodology-id)
        (ok methodology-id)
    )
)

;; Vote on a methodology (reviewers only)
(define-public (vote-methodology (methodology-id uint) (vote-for bool))
    (let
        (
            (methodology (unwrap! (map-get? methodologies methodology-id) err-not-found))
            (reviewer (unwrap! (map-get? reviewers tx-sender) err-not-reviewer))
            (existing-vote (map-get? methodology-votes { methodology-id: methodology-id, voter: tx-sender }))
        )
        (asserts! (get approved reviewer) err-not-reviewer)
        (asserts! (is-none existing-vote) err-already-voted)
        (asserts! (< stacks-block-height (get voting-ends methodology)) err-voting-closed)
        (asserts! (is-eq (get status methodology) "proposed") err-invalid-status)

        ;; Record the vote
        (map-set methodology-votes
            { methodology-id: methodology-id, voter: tx-sender }
            { vote: vote-for }
        )

        ;; Update vote counts
        (if vote-for
            (map-set methodologies methodology-id (merge methodology {
                votes-for: (+ (get votes-for methodology) u1)
            }))
            (map-set methodologies methodology-id (merge methodology {
                votes-against: (+ (get votes-against methodology) u1)
            }))
        )

        (ok true)
    )
)

;; Finalize methodology voting
(define-public (finalize-methodology-vote (methodology-id uint))
    (let
        (
            (methodology (unwrap! (map-get? methodologies methodology-id) err-not-found))
            (total-votes (+ (get votes-for methodology) (get votes-against methodology)))
            (approval-rate (if (> total-votes u0)
                (/ (* (get votes-for methodology) u100) total-votes)
                u0
            ))
        )
        (asserts! (>= stacks-block-height (get voting-ends methodology)) err-voting-closed)
        (asserts! (is-eq (get status methodology) "proposed") err-invalid-status)

        (if (>= approval-rate (var-get approval-threshold))
            (ok (map-set methodologies methodology-id (merge methodology {
                status: "approved"
            })))
            (ok (map-set methodologies methodology-id (merge methodology {
                status: "rejected"
            })))
        )
    )
)

;; Review a course (reviewers only)
(define-public (review-course (course-id uint) (approved bool) (feedback (string-utf8 500)))
    (let
        (
            (course (unwrap! (map-get? courses course-id) err-not-found))
            (reviewer (unwrap! (map-get? reviewers tx-sender) err-not-reviewer))
            (methodology (unwrap! (map-get? methodologies (get methodology-id course)) err-not-found))
        )
        (asserts! (get approved reviewer) err-not-reviewer)
        (asserts! (is-eq (get status course) "submitted") err-invalid-status)
        (asserts! (is-eq (get status methodology) "approved") err-invalid-status)

        ;; Record the review
        (map-set course-reviews
            { course-id: course-id, reviewer: tx-sender }
            {
                approved: approved,
                feedback: feedback,
                reviewed-at: stacks-block-height
            }
        )

        ;; Update course status
        (map-set courses course-id (merge course {
            status: (if approved "approved" "rejected"),
            updated-at: stacks-block-height
        }))

        ;; Update reviewer stats
        (map-set reviewers tx-sender (merge reviewer {
            reviews-completed: (+ (get reviews-completed reviewer) u1)
        }))

        ;; Update creator reputation
        (let
            (
                (educator (unwrap-panic (map-get? educators (get creator course))))
            )
            (map-set educators (get creator course) (merge educator {
                reputation: (if approved
                    (+ (get reputation educator) u10)
                    (get reputation educator)
                )
            }))
        )

        (ok true)
    )
)

;; Update voting parameters (owner only)
(define-public (update-voting-period (new-period uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set voting-period new-period))
    )
)

(define-public (update-approval-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-threshold u100) err-invalid-status)
        (ok (var-set approval-threshold new-threshold))
    )
)

;; read only functions

;; Get educator info
(define-read-only (get-educator (educator principal))
    (ok (map-get? educators educator))
)

;; Get reviewer info
(define-read-only (get-reviewer (reviewer principal))
    (ok (map-get? reviewers reviewer))
)

;; Get course details
(define-read-only (get-course (course-id uint))
    (ok (map-get? courses course-id))
)

;; Get methodology details
(define-read-only (get-methodology (methodology-id uint))
    (ok (map-get? methodologies methodology-id))
)

;; Get course review
(define-read-only (get-course-review (course-id uint) (reviewer principal))
    (ok (map-get? course-reviews { course-id: course-id, reviewer: reviewer }))
)

;; Get methodology vote
(define-read-only (get-methodology-vote (methodology-id uint) (voter principal))
    (ok (map-get? methodology-votes { methodology-id: methodology-id, voter: voter }))
)

;; Get voting parameters
(define-read-only (get-voting-period)
    (ok (var-get voting-period))
)

(define-read-only (get-approval-threshold)
    (ok (var-get approval-threshold))
)

;; Get current course nonce
(define-read-only (get-course-count)
    (ok (var-get course-nonce))
)

;; Get current methodology nonce
(define-read-only (get-methodology-count)
    (ok (var-get methodology-nonce))
)

;; Check if methodology voting is active
(define-read-only (is-methodology-voting-active (methodology-id uint))
    (match (map-get? methodologies methodology-id)
        methodology (ok (and
            (< stacks-block-height (get voting-ends methodology))
            (is-eq (get status methodology) "proposed")
        ))
        (err err-not-found)
    )
)
