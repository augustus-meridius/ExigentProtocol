# ExigentProtocol

Critical-window voting platform for pressing community determinations and emergency protocols featuring compressed voting periods and oracle-verified urgency legitimacy.

## Overview

ExigentProtocol is a smart contract governance system built on the Stacks blockchain using Clarity. It enables communities to handle urgent proposals with time-sensitive voting mechanisms that scale based on urgency levels. The protocol includes oracle verification to ensure that urgency claims are legitimate, preventing abuse of expedited voting processes.

## Features

- **Urgency-Based Voting Durations**: Automatically calculates compressed voting periods based on urgency scores (10 blocks for critical issues up to 1000 blocks for low urgency)
- **Oracle Verification System**: Authorized oracles validate the legitimacy of urgency claims to prevent abuse
- **Transparent Voting**: On-chain vote tracking with immutable records
- **Flexible Proposal Management**: Create, vote, execute, and close proposals with proper state management
- **Multi-Tier Urgency Levels**: Four urgency tiers (Critical: 90+, High: 70+, Medium: 50+, Low: 30+)
- **Vote Weight System**: Structured voting with weight tracking for future governance enhancements
- **Execution Controls**: Proposals can only be executed after voting period ends and if they pass
- **Emergency Controls**: Contract owner can close proposals when necessary

## Technical Specifications

### Blockchain
- **Network**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Epoch**: Latest

### Constants

#### Error Codes
- `err-owner-only (u100)`: Action restricted to contract owner
- `err-not-found (u101)`: Proposal not found
- `err-already-voted (u102)`: Voter has already cast a vote
- `err-voting-closed (u103)`: Voting period has ended
- `err-voting-not-started (u104)`: Voting period hasn't begun
- `err-not-oracle (u105)`: Caller is not an authorized oracle
- `err-insufficient-urgency (u106)`: Urgency score below minimum threshold
- `err-proposal-exists (u107)`: Proposal ID already exists
- `err-invalid-duration (u108)`: Voting duration outside valid range

#### Urgency Thresholds
- **Critical**: 90+ (10 blocks voting period)
- **High**: 70+ (50 blocks voting period)
- **Medium**: 50+ (144 blocks voting period, ~1 day)
- **Low**: 30+ (1000 blocks voting period, ~1 week)

#### Voting Parameters
- **Minimum Voting Blocks**: 10
- **Maximum Voting Blocks**: 1000

### Data Structures

#### Proposals Map
```clarity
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
```

#### Votes Map
```clarity
{
  proposal-id: uint,
  voter: principal
} -> {
  vote: bool,
  weight: uint
}
```

#### Oracle Verifications Map
```clarity
{
  verified-at: uint,
  verifier: principal,
  legitimacy-score: uint
}
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (v14 or higher)
- A Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ExigentProtocol
```

2. Navigate to the contract directory:
```bash
cd ExigentProtocol_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract compiles:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Creating a Proposal

```clarity
;; Create a critical urgency proposal
(contract-call? .ExigentProtocol create-proposal
  "Emergency Security Patch"
  "Critical vulnerability discovered in module X. Immediate patch required."
  u95  ;; Critical urgency score
)
;; Returns: (ok u1) - proposal ID 1
```

### Oracle Verification

```clarity
;; Authorized oracle verifies the urgency claim
(contract-call? .ExigentProtocol verify-urgency
  u1   ;; proposal-id
  u92  ;; legitimacy-score confirming critical status
)
;; Returns: (ok true)
```

### Casting a Vote

```clarity
;; Vote in favor of proposal
(contract-call? .ExigentProtocol cast-vote
  u1    ;; proposal-id
  true  ;; vote-for (true = yes, false = no)
)
;; Returns: (ok true)
```

### Checking Voting Results

```clarity
;; Get current vote tallies
(contract-call? .ExigentProtocol get-voting-result u1)
;; Returns: (ok {
;;   votes-for: u45,
;;   votes-against: u12,
;;   total-votes: u57,
;;   passed: true
;; })
```

### Executing a Passed Proposal

```clarity
;; Execute after voting period ends
(contract-call? .ExigentProtocol execute-proposal u1)
;; Returns: (ok true)
```

## Contract Functions Documentation

### Read-Only Functions

#### `get-proposal (proposal-id uint)`
Retrieves complete proposal information by ID.
- **Parameters**: proposal-id (uint)
- **Returns**: (optional proposal-data)

#### `get-vote (proposal-id uint) (voter principal)`
Retrieves a specific vote record.
- **Parameters**: proposal-id (uint), voter (principal)
- **Returns**: (optional vote-data)

#### `get-proposal-count`
Returns the total number of proposals created.
- **Returns**: (ok uint)

#### `is-oracle-authorized (oracle principal)`
Checks if a principal is an authorized oracle.
- **Parameters**: oracle (principal)
- **Returns**: bool

#### `get-oracle-verification (proposal-id uint)`
Retrieves oracle verification record for a proposal.
- **Parameters**: proposal-id (uint)
- **Returns**: (optional verification-data)

#### `is-voting-active (proposal-id uint)`
Checks if voting is currently active for a proposal.
- **Parameters**: proposal-id (uint)
- **Returns**: bool

#### `get-voting-result (proposal-id uint)`
Returns vote tallies and pass/fail status.
- **Parameters**: proposal-id (uint)
- **Returns**: (ok result-data) or error

#### `calculate-voting-duration (urgency-score uint)`
Calculates compressed voting duration based on urgency.
- **Parameters**: urgency-score (uint)
- **Returns**: uint (number of blocks)

### Public Functions

#### `create-proposal (title string-ascii-256) (description string-ascii-1024) (urgency-score uint)`
Creates a new proposal with specified urgency level.
- **Parameters**:
  - title: string-ascii 256
  - description: string-ascii 1024
  - urgency-score: uint
- **Returns**: (ok proposal-id) or error
- **Access**: Public

#### `verify-urgency (proposal-id uint) (legitimacy-score uint)`
Oracle function to verify urgency claim legitimacy.
- **Parameters**:
  - proposal-id: uint
  - legitimacy-score: uint
- **Returns**: (ok true) or error
- **Access**: Authorized oracles only

#### `cast-vote (proposal-id uint) (vote-for bool)`
Cast a vote on an active proposal.
- **Parameters**:
  - proposal-id: uint
  - vote-for: bool (true = yes, false = no)
- **Returns**: (ok true) or error
- **Access**: Public (one vote per address)

#### `execute-proposal (proposal-id uint)`
Execute a proposal that has passed voting.
- **Parameters**: proposal-id (uint)
- **Returns**: (ok true) or error
- **Access**: Public (after voting ends, if passed)

#### `close-proposal (proposal-id uint)`
Manually close a proposal early.
- **Parameters**: proposal-id (uint)
- **Returns**: (ok true) or error
- **Access**: Contract owner only

#### `authorize-oracle (oracle principal)`
Grant oracle authorization to a principal.
- **Parameters**: oracle (principal)
- **Returns**: (ok true) or error
- **Access**: Contract owner only

#### `revoke-oracle (oracle principal)`
Revoke oracle authorization from a principal.
- **Parameters**: oracle (principal)
- **Returns**: (ok true) or error
- **Access**: Contract owner only

#### `set-oracle-address (new-oracle principal)`
Update the primary oracle address.
- **Parameters**: new-oracle (principal)
- **Returns**: (ok true) or error
- **Access**: Contract owner only

## Deployment Guide

### Local Development (Clarinet)

1. Start a local console:
```bash
clarinet console
```

2. Deploy the contract:
```bash
(contract-call? .ExigentProtocol create-proposal "Test" "Test proposal" u50)
```

### Testnet Deployment

1. Configure your deployment settings in `Clarinet.toml`

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Note the contract address for frontend integration

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Update network configuration:
```bash
clarinet deploy --mainnet
```

3. Verify contract deployment:
```bash
clarinet contracts
```

## Security Notes

### Access Controls
- **Contract Owner**: Has privileged access to close proposals and manage oracles
- **Oracles**: Can verify urgency legitimacy but cannot manipulate votes
- **Users**: Can create proposals and vote, each address limited to one vote per proposal

### Important Security Considerations

1. **Oracle Trust**: The system's integrity depends on honest oracles. Ensure oracles are:
   - Decentralized across multiple trusted entities
   - Regularly monitored and audited
   - Subject to revocation if compromised

2. **Urgency Gaming Prevention**:
   - Oracle verification prevents false urgency claims
   - Minimum urgency threshold (30) prevents spam
   - Contract owner can close abusive proposals

3. **Vote Integrity**:
   - One vote per address per proposal (enforced on-chain)
   - Votes are immutable once cast
   - Voting windows are time-bound and cannot be extended

4. **Proposal Execution**:
   - Execution only possible after voting period ends
   - Requires majority approval (votes-for > votes-against)
   - Proposals can only be executed once
   - Currently a placeholder for actual execution logic (requires implementation)

5. **Known Limitations**:
   - Simple majority voting (no quorum requirements)
   - Equal vote weight for all participants
   - No vote delegation mechanism
   - Execution logic is a placeholder and needs implementation
   - No mechanism to cancel votes once cast

### Recommended Practices

- Audit oracle activity regularly
- Monitor for unusual proposal patterns
- Implement multi-sig for owner functions in production
- Consider adding quorum requirements for critical proposals
- Implement timelocks for high-impact changes
- Test thoroughly on testnet before mainnet deployment
- Consider adding proposal deposits to prevent spam
- Implement emergency pause functionality for critical vulnerabilities

### Audit Status

This contract has not undergone a formal security audit. It is recommended to:
1. Conduct a professional security audit before mainnet deployment
2. Start with limited functionality and gradually expand
3. Implement a bug bounty program
4. Monitor contract activity closely post-deployment

## Contributing

Contributions are welcome. Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with detailed description

## License

[Specify your license here]

## Contact

[Add contact information or community links]

## Acknowledgments

Built with Clarinet and deployed on the Stacks blockchain.
