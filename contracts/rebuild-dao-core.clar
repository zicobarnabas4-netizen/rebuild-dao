;; RebuildDAO - Blockchain Local Resilience DAO Smart Contract
;; A decentralized platform for funding community rebuilding initiatives

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-VOTED (err u102))
(define-constant ERR-VOTING-PERIOD-ENDED (err u103))
(define-constant ERR-VOTING-PERIOD-ACTIVE (err u104))
(define-constant ERR-INSUFFICIENT-VOTES (err u105))
(define-constant ERR-PROPOSAL-NOT-APPROVED (err u106))
(define-constant ERR-PROPOSAL-ALREADY-EXECUTED (err u107))
(define-constant ERR-INSUFFICIENT-FUNDS (err u108))
(define-constant ERR-INVALID-AMOUNT (err u109))
(define-constant ERR-MILESTONE-NOT-FOUND (err u110))
(define-constant ERR-MILESTONE-ALREADY-COMPLETED (err u111))
(define-constant ERR-NOT-PROPOSAL-OWNER (err u112))
(define-constant ERR-INVALID-DELEGATION (err u113))
(define-constant ERR-MINIMUM-BACKING-NOT-MET (err u114))
(define-constant ERR-PROPOSAL-EXPIRED (err u115))

;; Configuration constants
(define-constant VOTING-PERIOD-BLOCKS u1008) ;; Approximately 7 days
(define-constant MINIMUM-QUORUM u1000000) ;; Minimum voting power needed
(define-constant MINIMUM-BACKING-PERCENTAGE u5) ;; 5% backing required
(define-constant MAX-PROPOSAL-AMOUNT u100000000000) ;; Maximum 100,000 STX

;; Data Variables
(define-data-var proposal-counter uint u0)
(define-data-var treasury-balance uint u0)
(define-data-var total-voting-power uint u0)
(define-data-var dao-active bool true)

;; Data Maps

;; Member management
(define-map members
  principal
  {
    voting-power: uint,
    reputation-score: uint,
    proposals-submitted: uint,
    votes-cast: uint,
    joined-at-block: uint
  }
)

;; Voting delegation
(define-map delegations
  principal ;; delegator
  principal ;; delegatee
)

;; Proposal structure
(define-map proposals
  uint ;; proposal-id
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    funding-amount: uint,
    recipient: principal,
    start-block: uint,
    end-block: uint,
    votes-for: uint,
    votes-against: uint,
    executed: bool,
    approved: bool,
    total-milestones: uint,
    completed-milestones: uint,
    backing-count: uint
  }
)

;; Track votes per proposal
(define-map proposal-votes
  { proposal-id: uint, voter: principal }
  { vote: bool, voting-power: uint }
)

;; Milestone tracking
(define-map milestones
  { proposal-id: uint, milestone-id: uint }
  {
    description: (string-ascii 200),
    payment-amount: uint,
    completed: bool,
    completion-block: uint
  }
)

;; Treasury contributions tracking
(define-map contributions
  principal
  uint
)

;; Proposal backing (early support)
(define-map proposal-backing
  { proposal-id: uint, backer: principal }
  uint ;; backing amount
)

;; Private Functions

(define-private (get-voting-power (member principal))
  (let
    (
      (delegate (map-get? delegations member))
    )
    (if (is-some delegate)
      u0 ;; If delegated, no direct voting power
      (default-to u0 (get voting-power (map-get? members member)))
    )
  )
)

(define-private (get-effective-voting-power (member principal))
  (let
    (
      (direct-power (default-to u0 (get voting-power (map-get? members member))))
      (delegated-power (fold + (list u0) u0)) ;; Simplified for this implementation
    )
    direct-power
  )
)

(define-private (calculate-quorum (votes-for uint) (votes-against uint))
  (>= (+ votes-for votes-against) MINIMUM-QUORUM)
)

(define-private (is-proposal-approved (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) false))
      (votes-for (get votes-for proposal))
      (votes-against (get votes-against proposal))
    )
    (and
      (calculate-quorum votes-for votes-against)
      (> votes-for votes-against)
    )
  )
)

(define-private (update-member-reputation (member principal) (points uint))
  (let
    (
      (current-member (default-to
        { voting-power: u0, reputation-score: u0, proposals-submitted: u0, votes-cast: u0, joined-at-block: u0 }
        (map-get? members member)
      ))
    )
    (map-set members member (merge current-member { reputation-score: (+ (get reputation-score current-member) points) }))
  )
)

;; Public Functions

;; Register as a member or increase voting power
(define-public (register-member (initial-voting-power uint))
  (let
    (
      (existing-member (map-get? members tx-sender))
    )
    (if (is-some existing-member)
      (let
        (
          (current-member (unwrap-panic existing-member))
        )
        (map-set members tx-sender
          (merge current-member { voting-power: (+ (get voting-power current-member) initial-voting-power) })
        )
        (var-set total-voting-power (+ (var-get total-voting-power) initial-voting-power))
        (ok true)
      )
      (begin
        (map-set members tx-sender
          {
            voting-power: initial-voting-power,
            reputation-score: u0,
            proposals-submitted: u0,
            votes-cast: u0,
            joined-at-block: stacks-block-height
          }
        )
        (var-set total-voting-power (+ (var-get total-voting-power) initial-voting-power))
        (ok true)
      )
    )
  )
)

;; Delegate voting power to another member
(define-public (delegate-voting-power (delegatee principal))
  (begin
    (asserts! (not (is-eq tx-sender delegatee)) ERR-INVALID-DELEGATION)
    (asserts! (is-some (map-get? members delegatee)) ERR-NOT-AUTHORIZED)
    (map-set delegations tx-sender delegatee)
    (ok true)
  )
)

;; Remove delegation
(define-public (remove-delegation)
  (begin
    (map-delete delegations tx-sender)
    (ok true)
  )
)

;; Submit a new proposal
(define-public (submit-proposal
  (title (string-ascii 100))
  (description (string-ascii 500))
  (funding-amount uint)
  (recipient principal)
  (total-milestones uint)
)
  (let
    (
      (proposal-id (+ (var-get proposal-counter) u1))
      (member-info (unwrap! (map-get? members tx-sender) ERR-NOT-AUTHORIZED))
    )
    (asserts! (var-get dao-active) ERR-NOT-AUTHORIZED)
    (asserts! (> funding-amount u0) ERR-INVALID-AMOUNT)
    (asserts! (<= funding-amount MAX-PROPOSAL-AMOUNT) ERR-INVALID-AMOUNT)
    
    (map-set proposals proposal-id
      {
        proposer: tx-sender,
        title: title,
        description: description,
        funding-amount: funding-amount,
        recipient: recipient,
        start-block: stacks-block-height,
        end-block: (+ stacks-block-height VOTING-PERIOD-BLOCKS),
        votes-for: u0,
        votes-against: u0,
        executed: false,
        approved: false,
        total-milestones: total-milestones,
        completed-milestones: u0,
        backing-count: u0
      }
    )
    
    ;; Update member stats
    (map-set members tx-sender
      (merge member-info { proposals-submitted: (+ (get proposals-submitted member-info) u1) })
    )
    
    (var-set proposal-counter proposal-id)
    (update-member-reputation tx-sender u10)
    (ok proposal-id)
  )
)

;; Back a proposal (show early support)
(define-public (back-proposal (proposal-id uint) (backing-amount uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
      (member-power (get-voting-power tx-sender))
    )
    (asserts! (> member-power u0) ERR-NOT-AUTHORIZED)
    (asserts! (< stacks-block-height (get end-block proposal)) ERR-VOTING-PERIOD-ENDED)
    
    (map-set proposal-backing { proposal-id: proposal-id, backer: tx-sender } backing-amount)
    (map-set proposals proposal-id
      (merge proposal { backing-count: (+ (get backing-count proposal) u1) })
    )
    
    (ok true)
  )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
      (voter-power (get-voting-power tx-sender))
      (member-info (unwrap! (map-get? members tx-sender) ERR-NOT-AUTHORIZED))
      (existing-vote (map-get? proposal-votes { proposal-id: proposal-id, voter: tx-sender }))
    )
    (asserts! (is-none existing-vote) ERR-ALREADY-VOTED)
    (asserts! (> voter-power u0) ERR-NOT-AUTHORIZED)
    (asserts! (< stacks-block-height (get end-block proposal)) ERR-VOTING-PERIOD-ENDED)
    (asserts! (>= stacks-block-height (get start-block proposal)) ERR-NOT-AUTHORIZED)
    
    ;; Record vote
    (map-set proposal-votes
      { proposal-id: proposal-id, voter: tx-sender }
      { vote: vote-for, voting-power: voter-power }
    )
    
    ;; Update proposal vote counts
    (if vote-for
      (map-set proposals proposal-id
        (merge proposal { votes-for: (+ (get votes-for proposal) voter-power) })
      )
      (map-set proposals proposal-id
        (merge proposal { votes-against: (+ (get votes-against proposal) voter-power) })
      )
    )
    
    ;; Update member stats and reputation
    (map-set members tx-sender
      (merge member-info { votes-cast: (+ (get votes-cast member-info) u1) })
    )
    (update-member-reputation tx-sender u5)
    
    (ok true)
  )
)

;; Execute an approved proposal
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
    )
    (asserts! (>= stacks-block-height (get end-block proposal)) ERR-VOTING-PERIOD-ACTIVE)
    (asserts! (not (get executed proposal)) ERR-PROPOSAL-ALREADY-EXECUTED)
    (asserts! (is-proposal-approved proposal-id) ERR-PROPOSAL-NOT-APPROVED)
    (asserts! (>= (var-get treasury-balance) (get funding-amount proposal)) ERR-INSUFFICIENT-FUNDS)
    
    ;; Mark as approved and executed
    (map-set proposals proposal-id
      (merge proposal { executed: true, approved: true })
    )
    
    (ok true)
  )
)

;; Add milestone to a proposal
(define-public (add-milestone
  (proposal-id uint)
  (milestone-id uint)
  (description (string-ascii 200))
  (payment-amount uint)
)
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get proposer proposal)) ERR-NOT-PROPOSAL-OWNER)
    (asserts! (not (get executed proposal)) ERR-PROPOSAL-ALREADY-EXECUTED)
    
    (map-set milestones
      { proposal-id: proposal-id, milestone-id: milestone-id }
      {
        description: description,
        payment-amount: payment-amount,
        completed: false,
        completion-block: u0
      }
    )
    
    (ok true)
  )
)

;; Claim milestone payment
(define-public (claim-milestone-payment (proposal-id uint) (milestone-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
      (milestone (unwrap! (map-get? milestones { proposal-id: proposal-id, milestone-id: milestone-id }) ERR-MILESTONE-NOT-FOUND))
    )
    (asserts! (get approved proposal) ERR-PROPOSAL-NOT-APPROVED)
    (asserts! (not (get completed milestone)) ERR-MILESTONE-ALREADY-COMPLETED)
    (asserts! (>= (var-get treasury-balance) (get payment-amount milestone)) ERR-INSUFFICIENT-FUNDS)
    
    ;; Transfer funds
    (var-set treasury-balance (- (var-get treasury-balance) (get payment-amount milestone)))
    
    ;; Mark milestone as completed
    (map-set milestones
      { proposal-id: proposal-id, milestone-id: milestone-id }
      (merge milestone { completed: true, completion-block: stacks-block-height })
    )
    
    ;; Update proposal milestone count
    (map-set proposals proposal-id
      (merge proposal { completed-milestones: (+ (get completed-milestones proposal) u1) })
    )
    
    (update-member-reputation (get proposer proposal) u20)
    (ok true)
  )
)

;; Contribute to treasury
(define-public (contribute-to-treasury (amount uint))
  (begin
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update treasury balance
    (var-set treasury-balance (+ (var-get treasury-balance) amount))
    
    ;; Track contributor
    (map-set contributions tx-sender
      (+ (default-to u0 (map-get? contributions tx-sender)) amount)
    )
    
    (update-member-reputation tx-sender u15)
    (ok true)
  )
)

;; Read-only functions

(define-read-only (get-proposal-details (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (get-voting-status (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) (err ERR-PROPOSAL-NOT-FOUND)))
    )
    (ok {
      votes-for: (get votes-for proposal),
      votes-against: (get votes-against proposal),
      voting-ended: (>= stacks-block-height (get end-block proposal)),
      is-approved: (is-proposal-approved proposal-id)
    })
  )
)

(define-read-only (get-treasury-balance)
  (ok (var-get treasury-balance))
)

(define-read-only (get-member-voting-power (member principal))
  (ok (get-voting-power member))
)

(define-read-only (get-member-info (member principal))
  (map-get? members member)
)

(define-read-only (get-total-proposals)
  (ok (var-get proposal-counter))
)

(define-read-only (get-milestone-details (proposal-id uint) (milestone-id uint))
  (map-get? milestones { proposal-id: proposal-id, milestone-id: milestone-id })
)

(define-read-only (has-voted (proposal-id uint) (voter principal))
  (is-some (map-get? proposal-votes { proposal-id: proposal-id, voter: voter }))
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? proposal-votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-delegation (delegator principal))
  (map-get? delegations delegator)
)

(define-read-only (get-contribution (contributor principal))
  (ok (default-to u0 (map-get? contributions contributor)))
)

(define-read-only (get-proposal-backing (proposal-id uint) (backer principal))
  (map-get? proposal-backing { proposal-id: proposal-id, backer: backer })
)

(define-read-only (is-dao-active)
  (ok (var-get dao-active))
)

;; private functions
;;

