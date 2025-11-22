;; title: ConsensusGov
;; version: 1.0.0
;; summary: Decentralized platform for network validator governance and slashing decisions
;; description: Enables community oversight of consensus participation and penalty mechanisms

;; traits
;;

;; token definitions
;;

;; constants
;;

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-VALIDATOR-NOT-FOUND (err u101))
(define-constant ERR-VALIDATOR-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-STAKE-AMOUNT (err u103))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u104))
(define-constant ERR-ALREADY-VOTED (err u105))
(define-constant ERR-PROPOSAL-EXPIRED (err u106))
(define-constant ERR-PROPOSAL-NOT-PASSED (err u107))
(define-constant ERR-ALREADY-SLASHED (err u108))
(define-constant ERR-INSUFFICIENT-STAKE (err u109))
(define-constant ERR-INVALID-VOTING-PERIOD (err u110))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Governance parameters
(define-constant MIN-VALIDATOR-STAKE u1000000) ;; Minimum stake to become validator (1 STX in microstacks)
(define-constant VOTING-PERIOD u144) ;; Voting period in blocks (~24 hours)
(define-constant QUORUM-PERCENTAGE u30) ;; 30% quorum required
(define-constant APPROVAL-THRESHOLD u66) ;; 66% approval needed
(define-constant MAX-SLASH-PERCENTAGE u100) ;; Maximum 100% slashing

;; data vars
;;

(define-data-var proposal-nonce uint u0)
(define-data-var total-validator-stake uint u0)

;; data maps
;;

;; Validator registry
(define-map validators
    principal
    {
        stake: uint,
        total-blocks-validated: uint,
        missed-blocks: uint,
        is-active: bool,
        joined-at: uint,
        slashed-amount: uint
    }
)

;; Slashing proposals
(define-map slashing-proposals
    uint
    {
        validator: principal,
        proposer: principal,
        slash-percentage: uint,
        reason: (string-ascii 256),
        votes-for: uint,
        votes-against: uint,
        created-at: uint,
        expires-at: uint,
        executed: bool,
        passed: bool
    }
)

;; Track votes on proposals
(define-map proposal-votes
    { proposal-id: uint, voter: principal }
    { voted-for: bool }
)

;; Track validator voting power
(define-map validator-voting-power
    principal
    uint
)

;; public functions
;;

;; Register as a validator
(define-public (register-validator (stake-amount uint))
    (let
        (
            (caller tx-sender)
        )
        ;; Check stake amount meets minimum
        (asserts! (>= stake-amount MIN-VALIDATOR-STAKE) ERR-INVALID-STAKE-AMOUNT)

        ;; Check validator doesn't already exist
        (asserts! (is-none (map-get? validators caller)) ERR-VALIDATOR-ALREADY-EXISTS)

        ;; Register validator
        (map-set validators caller {
            stake: stake-amount,
            total-blocks-validated: u0,
            missed-blocks: u0,
            is-active: true,
            joined-at: stacks-block-height,
            slashed-amount: u0
        })

        ;; Update total stake
        (var-set total-validator-stake (+ (var-get total-validator-stake) stake-amount))

        ;; Set voting power
        (map-set validator-voting-power caller stake-amount)

        (ok true)
    )
)

;; Add stake to existing validator
(define-public (add-stake (additional-stake uint))
    (let
        (
            (caller tx-sender)
            (validator-data (unwrap! (map-get? validators caller) ERR-VALIDATOR-NOT-FOUND))
            (current-stake (get stake validator-data))
            (new-stake (+ current-stake additional-stake))
        )
        ;; Update validator stake
        (map-set validators caller (merge validator-data { stake: new-stake }))

        ;; Update total stake
        (var-set total-validator-stake (+ (var-get total-validator-stake) additional-stake))

        ;; Update voting power
        (map-set validator-voting-power caller new-stake)

        (ok new-stake)
    )
)

;; Report block validation
(define-public (report-block-validation (validated bool))
    (let
        (
            (caller tx-sender)
            (validator-data (unwrap! (map-get? validators caller) ERR-VALIDATOR-NOT-FOUND))
        )
        (if validated
            ;; Increment validated blocks
            (map-set validators caller
                (merge validator-data {
                    total-blocks-validated: (+ (get total-blocks-validated validator-data) u1)
                }))
            ;; Increment missed blocks
            (map-set validators caller
                (merge validator-data {
                    missed-blocks: (+ (get missed-blocks validator-data) u1)
                }))
        )
        (ok true)
    )
)

;; Create a slashing proposal
(define-public (propose-slashing (validator principal) (slash-percentage uint) (reason (string-ascii 256)))
    (let
        (
            (caller tx-sender)
            (proposal-id (+ (var-get proposal-nonce) u1))
            (validator-data (unwrap! (map-get? validators validator) ERR-VALIDATOR-NOT-FOUND))
            (proposer-data (unwrap! (map-get? validators caller) ERR-VALIDATOR-NOT-FOUND))
        )
        ;; Verify proposer is an active validator
        (asserts! (get is-active proposer-data) ERR-NOT-AUTHORIZED)

        ;; Verify slash percentage is valid
        (asserts! (<= slash-percentage MAX-SLASH-PERCENTAGE) ERR-NOT-AUTHORIZED)

        ;; Create proposal
        (map-set slashing-proposals proposal-id {
            validator: validator,
            proposer: caller,
            slash-percentage: slash-percentage,
            reason: reason,
            votes-for: u0,
            votes-against: u0,
            created-at: stacks-block-height,
            expires-at: (+ stacks-block-height VOTING-PERIOD),
            executed: false,
            passed: false
        })

        ;; Increment nonce
        (var-set proposal-nonce proposal-id)

        (ok proposal-id)
    )
)

;; Vote on a slashing proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
    (let
        (
            (caller tx-sender)
            (proposal (unwrap! (map-get? slashing-proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (validator-data (unwrap! (map-get? validators caller) ERR-VALIDATOR-NOT-FOUND))
            (voting-power (get stake validator-data))
        )
        ;; Check validator is active
        (asserts! (get is-active validator-data) ERR-NOT-AUTHORIZED)

        ;; Check proposal hasn't expired
        (asserts! (< stacks-block-height (get expires-at proposal)) ERR-PROPOSAL-EXPIRED)

        ;; Check hasn't already voted
        (asserts! (is-none (map-get? proposal-votes { proposal-id: proposal-id, voter: caller })) ERR-ALREADY-VOTED)

        ;; Record vote
        (map-set proposal-votes { proposal-id: proposal-id, voter: caller } { voted-for: vote-for })

        ;; Update vote counts
        (if vote-for
            (map-set slashing-proposals proposal-id
                (merge proposal { votes-for: (+ (get votes-for proposal) voting-power) }))
            (map-set slashing-proposals proposal-id
                (merge proposal { votes-against: (+ (get votes-against proposal) voting-power) }))
        )

        (ok true)
    )
)

;; Execute a slashing proposal
(define-public (execute-slashing-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? slashing-proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (validator (get validator proposal))
            (validator-data (unwrap! (map-get? validators validator) ERR-VALIDATOR-NOT-FOUND))
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
            (total-stake (var-get total-validator-stake))
            (quorum-met (>= (* total-votes u100) (* total-stake QUORUM-PERCENTAGE)))
            (approval-met (>= (* (get votes-for proposal) u100) (* total-votes APPROVAL-THRESHOLD)))
            (slash-amount (/ (* (get stake validator-data) (get slash-percentage proposal)) u100))
            (new-stake (- (get stake validator-data) slash-amount))
        )
        ;; Check proposal hasn't been executed
        (asserts! (not (get executed proposal)) ERR-ALREADY-SLASHED)

        ;; Check proposal has expired
        (asserts! (>= stacks-block-height (get expires-at proposal)) ERR-INVALID-VOTING-PERIOD)

        ;; Check quorum and approval
        (asserts! quorum-met ERR-PROPOSAL-NOT-PASSED)
        (asserts! approval-met ERR-PROPOSAL-NOT-PASSED)

        ;; Mark proposal as executed and passed
        (map-set slashing-proposals proposal-id
            (merge proposal { executed: true, passed: true }))

        ;; Apply slashing
        (map-set validators validator
            (merge validator-data {
                stake: new-stake,
                slashed-amount: (+ (get slashed-amount validator-data) slash-amount)
            }))

        ;; Update total stake
        (var-set total-validator-stake (- total-stake slash-amount))

        ;; Update voting power
        (map-set validator-voting-power validator new-stake)

        (ok slash-amount)
    )
)

;; Deactivate validator (self or by governance)
(define-public (deactivate-validator (validator principal))
    (let
        (
            (caller tx-sender)
            (validator-data (unwrap! (map-get? validators validator) ERR-VALIDATOR-NOT-FOUND))
        )
        ;; Only validator themselves or contract owner can deactivate
        (asserts! (or (is-eq caller validator) (is-eq caller CONTRACT-OWNER)) ERR-NOT-AUTHORIZED)

        ;; Deactivate validator
        (map-set validators validator
            (merge validator-data { is-active: false }))

        (ok true)
    )
)

;; Reactivate validator (requires minimum stake)
(define-public (reactivate-validator)
    (let
        (
            (caller tx-sender)
            (validator-data (unwrap! (map-get? validators caller) ERR-VALIDATOR-NOT-FOUND))
        )
        ;; Check stake meets minimum
        (asserts! (>= (get stake validator-data) MIN-VALIDATOR-STAKE) ERR-INSUFFICIENT-STAKE)

        ;; Reactivate validator
        (map-set validators caller
            (merge validator-data { is-active: true }))

        (ok true)
    )
)

;; read only functions
;;

;; Get validator info
(define-read-only (get-validator-info (validator principal))
    (ok (map-get? validators validator))
)

;; Get proposal details
(define-read-only (get-proposal-details (proposal-id uint))
    (ok (map-get? slashing-proposals proposal-id))
)

;; Check if address has voted on proposal
(define-read-only (has-voted (proposal-id uint) (voter principal))
    (ok (is-some (map-get? proposal-votes { proposal-id: proposal-id, voter: voter })))
)

;; Get total validator stake
(define-read-only (get-total-stake)
    (ok (var-get total-validator-stake))
)

;; Get current proposal nonce
(define-read-only (get-proposal-nonce)
    (ok (var-get proposal-nonce))
)

;; Calculate validator reputation score (0-100)
(define-read-only (get-validator-reputation (validator principal))
    (match (map-get? validators validator)
        validator-data
            (let
                (
                    (total-blocks (get total-blocks-validated validator-data))
                    (missed-blocks (get missed-blocks validator-data))
                    (total-attempts (+ total-blocks missed-blocks))
                )
                (if (is-eq total-attempts u0)
                    (ok u100) ;; New validator starts with perfect score
                    (ok (/ (* total-blocks u100) total-attempts))
                )
            )
        ERR-VALIDATOR-NOT-FOUND
    )
)

;; Check if proposal is active
(define-read-only (is-proposal-active (proposal-id uint))
    (match (map-get? slashing-proposals proposal-id)
        proposal
            (ok (and
                (< stacks-block-height (get expires-at proposal))
                (not (get executed proposal))
            ))
        ERR-PROPOSAL-NOT-FOUND
    )
)

;; Get governance parameters
(define-read-only (get-governance-params)
    (ok {
        min-validator-stake: MIN-VALIDATOR-STAKE,
        voting-period: VOTING-PERIOD,
        quorum-percentage: QUORUM-PERCENTAGE,
        approval-threshold: APPROVAL-THRESHOLD,
        max-slash-percentage: MAX-SLASH-PERCENTAGE
    })
)

;; private functions
;;
