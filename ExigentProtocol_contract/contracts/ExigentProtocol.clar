;; ExigentProtocol - Critical-window voting platform for pressing community determinations
;; Implements compressed voting periods and oracle-verified urgency legitimacy

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-voted (err u102))
(define-constant err-voting-closed (err u103))
(define-constant err-voting-not-started (err u104))
(define-constant err-not-oracle (err u105))
(define-constant err-insufficient-urgency (err u106))
(define-constant err-proposal-exists (err u107))
(define-constant err-invalid-duration (err u108))

;; Urgency thresholds
(define-constant urgency-critical u90)
(define-constant urgency-high u70)
(define-constant urgency-medium u50)
(define-constant urgency-low u30)

;; Voting duration limits (in blocks)
(define-constant min-voting-blocks u10)
(define-constant max-voting-blocks u1000)

;; Data Variables
(define-data-var proposal-count uint u0)
(define-data-var oracle-address principal contract-owner)

;; Data Maps

;; Proposal structure
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 256),
    description: (string-ascii 1024),
    start-block: uint,
    end-block: uint,
    urgency-score: uint,
    oracle-verified: bool,
    votes-for: uint,
    votes-against: uint,
    executed: bool,
    active: bool
  }
)

;; Track votes per address per proposal
(define-map votes
  {proposal-id: uint, voter: principal}
  {vote: bool, weight: uint}
)

;; Oracle verification records
(define-map oracle-verifications
  uint
  {
    verified-at: uint,
    verifier: principal,
    legitimacy-score: uint
  }
)

;; Authorized oracles
(define-map authorized-oracles
  principal
  bool
)

;; Read-Only Functions

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes {proposal-id: proposal-id, voter: voter})
)

(define-read-only (get-proposal-count)
  (ok (var-get proposal-count))
)

(define-read-only (is-oracle-authorized (oracle principal))
  (default-to false (map-get? authorized-oracles oracle))
)

(define-read-only (get-oracle-verification (proposal-id uint))
  (map-get? oracle-verifications proposal-id)
)

(define-read-only (is-voting-active (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
      (and
        (get active proposal)
        (>= stacks-block-height (get start-block proposal))
        (<= stacks-block-height (get end-block proposal))
      )
    false
  )
)

(define-read-only (get-voting-result (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
      (ok {
        votes-for: (get votes-for proposal),
        votes-against: (get votes-against proposal),
        total-votes: (+ (get votes-for proposal) (get votes-against proposal)),
        passed: (> (get votes-for proposal) (get votes-against proposal))
      })
    err-not-found
  )
)

;; Calculate compressed voting duration based on urgency
(define-read-only (calculate-voting-duration (urgency-score uint))
  (if (>= urgency-score urgency-critical)
    u10   ;; 10 blocks for critical
    (if (>= urgency-score urgency-high)
      u50   ;; 50 blocks for high
      (if (>= urgency-score urgency-medium)
        u144  ;; ~1 day for medium
        u1000 ;; ~1 week for low
      )
    )
  )
)

;; Public Functions

;; Create a new proposal with urgency assessment
(define-public (create-proposal
    (title (string-ascii 256))
    (description (string-ascii 1024))
    (urgency-score uint)
  )
  (let
    (
      (proposal-id (+ (var-get proposal-count) u1))
      (voting-duration (calculate-voting-duration urgency-score))
      (start-block (+ stacks-block-height u1))
      (end-block (+ start-block voting-duration))
    )
    (asserts! (<= voting-duration max-voting-blocks) err-invalid-duration)
    (asserts! (>= voting-duration min-voting-blocks) err-invalid-duration)

    (map-set proposals proposal-id {
      proposer: tx-sender,
      title: title,
      description: description,
      start-block: start-block,
      end-block: end-block,
      urgency-score: urgency-score,
      oracle-verified: false,
      votes-for: u0,
      votes-against: u0,
      executed: false,
      active: true
    })

    (var-set proposal-count proposal-id)
    (ok proposal-id)
  )
)

;; Oracle verification of urgency legitimacy
(define-public (verify-urgency (proposal-id uint) (legitimacy-score uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
    )
    (asserts! (is-oracle-authorized tx-sender) err-not-oracle)
    (asserts! (>= legitimacy-score urgency-low) err-insufficient-urgency)

    ;; Record oracle verification
    (map-set oracle-verifications proposal-id {
      verified-at: stacks-block-height,
      verifier: tx-sender,
      legitimacy-score: legitimacy-score
    })

    ;; Update proposal verification status
    (map-set proposals proposal-id
      (merge proposal {oracle-verified: true})
    )

    (ok true)
  )
)

;; Cast vote on a proposal
(define-public (cast-vote (proposal-id uint) (vote-for bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
      (existing-vote (map-get? votes {proposal-id: proposal-id, voter: tx-sender}))
    )
    ;; Ensure proposal is active and within voting window
    (asserts! (get active proposal) err-voting-closed)
    (asserts! (>= stacks-block-height (get start-block proposal)) err-voting-not-started)
    (asserts! (<= stacks-block-height (get end-block proposal)) err-voting-closed)

    ;; Ensure voter hasn't already voted
    (asserts! (is-none existing-vote) err-already-voted)

    ;; Record the vote with weight of 1
    (map-set votes
      {proposal-id: proposal-id, voter: tx-sender}
      {vote: vote-for, weight: u1}
    )

    ;; Update proposal vote counts
    (if vote-for
      (map-set proposals proposal-id
        (merge proposal {votes-for: (+ (get votes-for proposal) u1)})
      )
      (map-set proposals proposal-id
        (merge proposal {votes-against: (+ (get votes-against proposal) u1)})
      )
    )

    (ok true)
  )
)

;; Execute a passed proposal (placeholder for actual execution logic)
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
    )
    ;; Ensure voting has ended
    (asserts! (> stacks-block-height (get end-block proposal)) err-voting-closed)

    ;; Ensure proposal passed
    (asserts! (> (get votes-for proposal) (get votes-against proposal)) (err u109))

    ;; Ensure not already executed
    (asserts! (not (get executed proposal)) (err u110))

    ;; Mark as executed
    (map-set proposals proposal-id
      (merge proposal {executed: true, active: false})
    )

    (ok true)
  )
)

;; Close proposal early (only owner)
(define-public (close-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)

    (map-set proposals proposal-id
      (merge proposal {active: false})
    )

    (ok true)
  )
)

;; Admin Functions

;; Authorize an oracle
(define-public (authorize-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-oracles oracle true)
    (ok true)
  )
)

;; Revoke oracle authorization
(define-public (revoke-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-oracles oracle false)
    (ok true)
  )
)

;; Update oracle address
(define-public (set-oracle-address (new-oracle principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set oracle-address new-oracle)
    (ok true)
  )
)

;; Initialize contract - authorize initial oracle
(begin
  (map-set authorized-oracles contract-owner true)
)
