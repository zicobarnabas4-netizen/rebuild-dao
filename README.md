RebuildDAO is a decentralized autonomous organization designed to fund community rebuilding initiatives through transparent, blockchain-based governance. The platform enables communities to propose, vote on, and fund local resilience projects after natural disasters, economic hardships, or infrastructure failures.

## Core Features

### Proposal System
- Community members can submit rebuilding proposals with detailed budgets
- Each proposal includes project description, funding amount, timeline, and milestones
- Proposals require minimum backing before entering voting phase

### Governance & Voting
- Token-weighted voting system for proposal approval
- Voting periods with configurable duration
- Quorum requirements to ensure adequate participation
- Support for delegation to trusted community representatives

### Treasury Management
- Secure fund collection and storage
- Milestone-based fund disbursement
- Transparent tracking of all treasury movements
- Emergency withdrawal mechanisms for critical situations

### Member Management
- Membership tiers based on contribution and participation
- Reputation system rewarding active governance participation
- Delegation capabilities for voting rights

### Project Tracking
- Active monitoring of funded projects
- Milestone completion verification
- Progress reporting requirements
- Community feedback and rating system

## Technical Architecture

The smart contract implements:
- STX-based treasury management
- Proposal lifecycle (draft → voting → execution → completion)
- Multi-signature approval for large disbursements
- Time-locked voting periods
- Weighted voting based on governance token holdings

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Setup
```bash
clarinet check
clarinet test
```

### Deployment
Deploy to Stacks blockchain using Clarinet deployment plans.

## Contract Functions

### Public Functions
- `submit-proposal`: Submit new rebuilding proposal
- `vote-on-proposal`: Cast vote on active proposal
- `execute-proposal`: Execute approved proposal
- `contribute-to-treasury`: Add funds to DAO treasury
- `claim-milestone-payment`: Request payment for completed milestone
- `delegate-voting-power`: Delegate votes to another member

### Read-Only Functions
- `get-proposal-details`: Retrieve proposal information
- `get-voting-status`: Check current voting status
- `get-treasury-balance`: View treasury balance
- `get-member-voting-power`: Check voting power of member
- `get-active-proposals`: List all active proposals

## Governance Model

1. **Proposal Submission**: Members submit proposals with minimum 5% community backing
2. **Voting Period**: 7-day voting window for all stakeholders
3. **Execution**: Approved proposals execute automatically or via milestone claims
4. **Accountability**: Projects report progress and complete milestones for fund release

## Use Cases

- Post-disaster infrastructure rebuilding
- Community facility restoration
- Economic recovery programs
- Public space rehabilitation
- Emergency relief coordination

## Security Considerations

- Multi-signature requirements for large transactions
- Time-locks on critical operations
- Transparent audit trail
- Emergency pause functionality
- Maximum funding caps per proposal

## Contributing

Community contributions welcome through proposal submissions and governance participation.

## License

MIT License
