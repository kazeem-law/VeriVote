;; title: VeriVote
;; version: 1.0.0
;; summary: Decentralized endorsement platform for professional capabilities
;; description: Stake-weighted peer validation and on-chain reputation accreditation mechanics

;; =============================================
;; CONSTANTS
;; =============================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-REGISTERED (err u101))
(define-constant ERR-NOT-REGISTERED (err u102))
(define-constant ERR-INSUFFICIENT-STAKE (err u103))
(define-constant ERR-SELF-ENDORSEMENT (err u104))
(define-constant ERR-ALREADY-ENDORSED (err u105))
(define-constant ERR-SKILL-NOT-FOUND (err u106))
(define-constant ERR-INVALID-SKILL-ID (err u107))
(define-constant ERR-ENDORSEMENT-NOT-FOUND (err u108))
(define-constant ERR-CANNOT-REVOKE (err u109))
(define-constant ERR-INVALID-AMOUNT (err u110))

;; Platform constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MIN-STAKE-AMOUNT u1000000) ;; 1 STX minimum stake (in microSTX)
(define-constant MAX-SKILL-NAME-LENGTH u50)
(define-constant ENDORSEMENT-WEIGHT-MULTIPLIER u100) ;; Base multiplier for stake weight calculation

;; =============================================
;; DATA VARIABLES
;; =============================================

;; Global counters
(define-data-var skill-id-counter uint u0)
(define-data-var total-staked uint u0)
(define-data-var total-endorsements uint u0)

;; =============================================
;; DATA MAPS
;; =============================================

;; User profiles - tracks registered users and their stake
(define-map user-profiles
    principal
    {
        stake-amount: uint,
        reputation-score: uint,
        total-endorsements-given: uint,
        total-endorsements-received: uint,
        registered-at: uint
    }
)

;; Skills registry - catalog of endorsable skills
(define-map skills
    uint
    {
        name: (string-ascii 50),
        category: (string-ascii 30),
        created-by: principal,
        total-endorsements: uint,
        created-at: uint
    }
)

;; User skills - tracks which skills a user claims
(define-map user-skills
    { user: principal, skill-id: uint }
    {
        claimed-at: uint,
        endorsement-count: uint,
        weighted-score: uint
    }
)

;; Endorsements - records individual endorsements
(define-map endorsements
    { endorser: principal, endorsed: principal, skill-id: uint }
    {
        stake-weight: uint,
        timestamp: uint,
        active: bool
    }
)

;; Skill name to ID lookup
(define-map skill-name-to-id
    (string-ascii 50)
    uint
)

;; =============================================
;; PRIVATE FUNCTIONS
;; =============================================

;; Calculate endorsement weight based on stake amount
(define-private (calculate-weight (stake uint))
    (/ (* stake ENDORSEMENT-WEIGHT-MULTIPLIER) MIN-STAKE-AMOUNT)
)

;; Update reputation score for a user
(define-private (update-reputation (user principal) (additional-score uint))
    (match (map-get? user-profiles user)
        profile
        (map-set user-profiles user
            (merge profile { reputation-score: (+ (get reputation-score profile) additional-score) })
        )
        false
    )
)

;; =============================================
;; PUBLIC FUNCTIONS
;; =============================================

;; Register as a user on the platform with initial stake
(define-public (register-user (stake-amount uint))
    (let
        (
            (caller tx-sender)
        )
        ;; Check if already registered
        (asserts! (is-none (map-get? user-profiles caller)) ERR-ALREADY-REGISTERED)
        ;; Check minimum stake
        (asserts! (>= stake-amount MIN-STAKE-AMOUNT) ERR-INSUFFICIENT-STAKE)

        ;; Transfer stake to contract
        (try! (stx-transfer? stake-amount caller (as-contract tx-sender)))

        ;; Create user profile
        (map-set user-profiles caller {
            stake-amount: stake-amount,
            reputation-score: u0,
            total-endorsements-given: u0,
            total-endorsements-received: u0,
            registered-at: stacks-block-height
        })

        ;; Update total staked
        (var-set total-staked (+ (var-get total-staked) stake-amount))

        (ok true)
    )
)

;; Add additional stake to increase endorsement weight
(define-public (add-stake (amount uint))
    (let
        (
            (caller tx-sender)
            (profile (unwrap! (map-get? user-profiles caller) ERR-NOT-REGISTERED))
        )
        ;; Validate amount
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)

        ;; Transfer additional stake
        (try! (stx-transfer? amount caller (as-contract tx-sender)))

        ;; Update profile
        (map-set user-profiles caller
            (merge profile { stake-amount: (+ (get stake-amount profile) amount) })
        )

        ;; Update total staked
        (var-set total-staked (+ (var-get total-staked) amount))

        (ok true)
    )
)

;; Withdraw stake (partial withdrawal allowed, must maintain minimum)
(define-public (withdraw-stake (amount uint))
    (let
        (
            (caller tx-sender)
            (profile (unwrap! (map-get? user-profiles caller) ERR-NOT-REGISTERED))
            (current-stake (get stake-amount profile))
            (remaining-stake (- current-stake amount))
        )
        ;; Check sufficient stake and minimum remaining
        (asserts! (>= current-stake amount) ERR-INSUFFICIENT-STAKE)
        (asserts! (>= remaining-stake MIN-STAKE-AMOUNT) ERR-INSUFFICIENT-STAKE)

        ;; Transfer stake back to user
        (try! (as-contract (stx-transfer? amount tx-sender caller)))

        ;; Update profile
        (map-set user-profiles caller
            (merge profile { stake-amount: remaining-stake })
        )

        ;; Update total staked
        (var-set total-staked (- (var-get total-staked) amount))

        (ok true)
    )
)

;; Create a new skill category
(define-public (create-skill (name (string-ascii 50)) (category (string-ascii 30)))
    (let
        (
            (caller tx-sender)
            (new-id (+ (var-get skill-id-counter) u1))
        )
        ;; Verify user is registered
        (asserts! (is-some (map-get? user-profiles caller)) ERR-NOT-REGISTERED)
        ;; Check skill doesn't already exist
        (asserts! (is-none (map-get? skill-name-to-id name)) ERR-ALREADY-REGISTERED)

        ;; Create skill
        (map-set skills new-id {
            name: name,
            category: category,
            created-by: caller,
            total-endorsements: u0,
            created-at: stacks-block-height
        })

        ;; Set name to ID mapping
        (map-set skill-name-to-id name new-id)

        ;; Update counter
        (var-set skill-id-counter new-id)

        (ok new-id)
    )
)

;; Claim a skill (declare proficiency)
(define-public (claim-skill (skill-id uint))
    (let
        (
            (caller tx-sender)
        )
        ;; Verify user is registered
        (asserts! (is-some (map-get? user-profiles caller)) ERR-NOT-REGISTERED)
        ;; Verify skill exists
        (asserts! (is-some (map-get? skills skill-id)) ERR-SKILL-NOT-FOUND)
        ;; Check not already claimed
        (asserts! (is-none (map-get? user-skills { user: caller, skill-id: skill-id })) ERR-ALREADY-REGISTERED)

        ;; Create user skill claim
        (map-set user-skills { user: caller, skill-id: skill-id } {
            claimed-at: stacks-block-height,
            endorsement-count: u0,
            weighted-score: u0
        })

        (ok true)
    )
)

;; Endorse another user's skill
(define-public (endorse-skill (endorsed principal) (skill-id uint))
    (let
        (
            (endorser tx-sender)
            (endorser-profile (unwrap! (map-get? user-profiles endorser) ERR-NOT-REGISTERED))
            (endorsed-profile (unwrap! (map-get? user-profiles endorsed) ERR-NOT-REGISTERED))
            (user-skill (unwrap! (map-get? user-skills { user: endorsed, skill-id: skill-id }) ERR-SKILL-NOT-FOUND))
            (skill (unwrap! (map-get? skills skill-id) ERR-SKILL-NOT-FOUND))
            (stake-weight (calculate-weight (get stake-amount endorser-profile)))
        )
        ;; Cannot endorse yourself
        (asserts! (not (is-eq endorser endorsed)) ERR-SELF-ENDORSEMENT)
        ;; Check not already endorsed
        (asserts! (is-none (map-get? endorsements { endorser: endorser, endorsed: endorsed, skill-id: skill-id })) ERR-ALREADY-ENDORSED)

        ;; Create endorsement record
        (map-set endorsements { endorser: endorser, endorsed: endorsed, skill-id: skill-id } {
            stake-weight: stake-weight,
            timestamp: stacks-block-height,
            active: true
        })

        ;; Update user skill with new endorsement
        (map-set user-skills { user: endorsed, skill-id: skill-id }
            (merge user-skill {
                endorsement-count: (+ (get endorsement-count user-skill) u1),
                weighted-score: (+ (get weighted-score user-skill) stake-weight)
            })
        )

        ;; Update skill total endorsements
        (map-set skills skill-id
            (merge skill { total-endorsements: (+ (get total-endorsements skill) u1) })
        )

        ;; Update endorser profile
        (map-set user-profiles endorser
            (merge endorser-profile { total-endorsements-given: (+ (get total-endorsements-given endorser-profile) u1) })
        )

        ;; Update endorsed profile
        (map-set user-profiles endorsed
            (merge endorsed-profile {
                total-endorsements-received: (+ (get total-endorsements-received endorsed-profile) u1),
                reputation-score: (+ (get reputation-score endorsed-profile) stake-weight)
            })
        )

        ;; Update global counter
        (var-set total-endorsements (+ (var-get total-endorsements) u1))

        (ok stake-weight)
    )
)

;; Revoke an endorsement
(define-public (revoke-endorsement (endorsed principal) (skill-id uint))
    (let
        (
            (endorser tx-sender)
            (endorsement (unwrap! (map-get? endorsements { endorser: endorser, endorsed: endorsed, skill-id: skill-id }) ERR-ENDORSEMENT-NOT-FOUND))
            (user-skill (unwrap! (map-get? user-skills { user: endorsed, skill-id: skill-id }) ERR-SKILL-NOT-FOUND))
            (skill (unwrap! (map-get? skills skill-id) ERR-SKILL-NOT-FOUND))
            (endorsed-profile (unwrap! (map-get? user-profiles endorsed) ERR-NOT-REGISTERED))
            (stake-weight (get stake-weight endorsement))
        )
        ;; Check endorsement is active
        (asserts! (get active endorsement) ERR-CANNOT-REVOKE)

        ;; Deactivate endorsement
        (map-set endorsements { endorser: endorser, endorsed: endorsed, skill-id: skill-id }
            (merge endorsement { active: false })
        )

        ;; Update user skill
        (map-set user-skills { user: endorsed, skill-id: skill-id }
            (merge user-skill {
                endorsement-count: (- (get endorsement-count user-skill) u1),
                weighted-score: (- (get weighted-score user-skill) stake-weight)
            })
        )

        ;; Update skill total
        (map-set skills skill-id
            (merge skill { total-endorsements: (- (get total-endorsements skill) u1) })
        )

        ;; Update endorsed profile reputation
        (map-set user-profiles endorsed
            (merge endorsed-profile {
                total-endorsements-received: (- (get total-endorsements-received endorsed-profile) u1),
                reputation-score: (- (get reputation-score endorsed-profile) stake-weight)
            })
        )

        ;; Update global counter
        (var-set total-endorsements (- (var-get total-endorsements) u1))

        (ok true)
    )
)

;; =============================================
;; READ-ONLY FUNCTIONS
;; =============================================

;; Get user profile
(define-read-only (get-user-profile (user principal))
    (map-get? user-profiles user)
)

;; Get user's stake amount
(define-read-only (get-user-stake (user principal))
    (match (map-get? user-profiles user)
        profile (ok (get stake-amount profile))
        ERR-NOT-REGISTERED
    )
)

;; Get user's reputation score
(define-read-only (get-reputation-score (user principal))
    (match (map-get? user-profiles user)
        profile (ok (get reputation-score profile))
        ERR-NOT-REGISTERED
    )
)

;; Get skill details
(define-read-only (get-skill (skill-id uint))
    (map-get? skills skill-id)
)

;; Get skill ID by name
(define-read-only (get-skill-id-by-name (name (string-ascii 50)))
    (map-get? skill-name-to-id name)
)

;; Get user's skill claim with endorsements
(define-read-only (get-user-skill (user principal) (skill-id uint))
    (map-get? user-skills { user: user, skill-id: skill-id })
)

;; Get endorsement details
(define-read-only (get-endorsement (endorser principal) (endorsed principal) (skill-id uint))
    (map-get? endorsements { endorser: endorser, endorsed: endorsed, skill-id: skill-id })
)

;; Check if user has endorsed another for a skill
(define-read-only (has-endorsed (endorser principal) (endorsed principal) (skill-id uint))
    (match (map-get? endorsements { endorser: endorser, endorsed: endorsed, skill-id: skill-id })
        endorsement (get active endorsement)
        false
    )
)

;; Calculate current endorsement weight for a user
(define-read-only (get-endorsement-weight (user principal))
    (match (map-get? user-profiles user)
        profile (ok (calculate-weight (get stake-amount profile)))
        ERR-NOT-REGISTERED
    )
)

;; Get total skills count
(define-read-only (get-total-skills)
    (var-get skill-id-counter)
)

;; Get platform statistics
(define-read-only (get-platform-stats)
    {
        total-staked: (var-get total-staked),
        total-skills: (var-get skill-id-counter),
        total-endorsements: (var-get total-endorsements)
    }
)

;; Check if user is registered
(define-read-only (is-user-registered (user principal))
    (is-some (map-get? user-profiles user))
)

;; Get minimum stake amount
(define-read-only (get-minimum-stake)
    MIN-STAKE-AMOUNT
)
