# ConsensusGov

Decentralized platform for network validator governance and slashing decisions enabling community oversight of consensus participation and penalty mechanisms.

## Overview

ConsensusGov is a Clarity smart contract designed for the Stacks blockchain that provides a decentralized governance framework for managing network validators. The platform enables community-driven oversight of validator performance through transparent slashing proposals, stake-weighted voting, and automated penalty execution.

## Features

- **Validator Registration**: Permissionless validator registration with configurable minimum stake requirements
- **Stake Management**: Dynamic stake adjustment with automated voting power calculations
- **Performance Tracking**: On-chain validation metrics including blocks validated and missed
- **Community Governance**: Decentralized slashing proposals with quorum and approval thresholds
- **Stake-Weighted Voting**: Voting power proportional to validator stake amounts
- **Automated Slashing**: Execution of passed proposals with automatic stake reduction
- **Reputation System**: Real-time reputation scoring based on validation performance
- **Validator Lifecycle**: Activation and deactivation mechanisms for validator management
- **Transparent Audit Trail**: Complete on-chain history of proposals, votes, and executions

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Language**: Clarity
- **Clarity Version**: 3.0
- **Epoch**: Latest

### Governance Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| MIN-VALIDATOR-STAKE | 1,000,000 | Minimum stake required to become a validator (1 STX) |
| VOTING-PERIOD | 144 blocks | Duration for proposal voting (~24 hours) |
| QUORUM-PERCENTAGE | 30% | Minimum participation required for valid proposals |
| APPROVAL-THRESHOLD | 66% | Percentage of votes needed to pass a proposal |
| MAX-SLASH-PERCENTAGE | 100% | Maximum percentage of stake that can be slashed |

### Data Structures

#### Validators Map
```clarity
{
    stake: uint,
    total-blocks-validated: uint,
    missed-blocks: uint,
    is-active: bool,
    joined-at: uint,
    slashed-amount: uint
}
```

#### Slashing Proposals Map
```clarity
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
```

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-VALIDATOR-NOT-FOUND | Validator does not exist |
| u102 | ERR-VALIDATOR-ALREADY-EXISTS | Validator already registered |
| u103 | ERR-INVALID-STAKE-AMOUNT | Stake below minimum requirement |
| u104 | ERR-PROPOSAL-NOT-FOUND | Proposal ID does not exist |
| u105 | ERR-ALREADY-VOTED | Voter has already cast vote |
| u106 | ERR-PROPOSAL-EXPIRED | Voting period has ended |
| u107 | ERR-PROPOSAL-NOT-PASSED | Proposal failed quorum or approval |
| u108 | ERR-ALREADY-SLASHED | Proposal already executed |
| u109 | ERR-INSUFFICIENT-STAKE | Stake below required threshold |
| u110 | ERR-INVALID-VOTING-PERIOD | Invalid voting timeline |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher (for testing)
- Stacks wallet (for deployment and interaction)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ConsensusGov
```

2. Install dependencies:
```bash
cd ConsensusGov_contract
npm install
```

3. Verify installation:
```bash
clarinet --version
```

4. Run contract checks:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Registering as a Validator

Register with the minimum required stake (1 STX = 1,000,000 microstacks):

```clarity
(contract-call? .ConsensusGov register-validator u1000000)
```

Register with higher stake for increased voting power:

```clarity
(contract-call? .ConsensusGov register-validator u5000000)
```

### Adding Stake

Increase your stake to boost voting power:

```clarity
(contract-call? .ConsensusGov add-stake u2000000)
```

### Reporting Block Validation

Report successful block validation:

```clarity
(contract-call? .ConsensusGov report-block-validation true)
```

Report missed block:

```clarity
(contract-call? .ConsensusGov report-block-validation false)
```

### Creating a Slashing Proposal

Propose slashing a validator for poor performance:

```clarity
(contract-call? .ConsensusGov propose-slashing
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    u25
    "Excessive missed blocks - 40% failure rate over 30 days")
```

### Voting on Proposals

Vote in favor of a slashing proposal:

```clarity
(contract-call? .ConsensusGov vote-on-proposal u1 true)
```

Vote against a slashing proposal:

```clarity
(contract-call? .ConsensusGov vote-on-proposal u1 false)
```

### Executing Slashing Proposals

Execute a passed proposal after the voting period:

```clarity
(contract-call? .ConsensusGov execute-slashing-proposal u1)
```

### Querying Validator Information

Get validator details:

```clarity
(contract-call? .ConsensusGov get-validator-info 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

Check validator reputation score:

```clarity
(contract-call? .ConsensusGov get-validator-reputation 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Querying Proposal Information

Get proposal details:

```clarity
(contract-call? .ConsensusGov get-proposal-details u1)
```

Check if proposal is active:

```clarity
(contract-call? .ConsensusGov is-proposal-active u1)
```

Check if address has voted:

```clarity
(contract-call? .ConsensusGov has-voted u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Managing Validator Status

Deactivate a validator (self or contract owner):

```clarity
(contract-call? .ConsensusGov deactivate-validator 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

Reactivate your validator account:

```clarity
(contract-call? .ConsensusGov reactivate-validator)
```

## Contract Functions Documentation

### Public Functions

#### register-validator
```clarity
(define-public (register-validator (stake-amount uint)))
```
Registers a new validator with the specified stake amount.

**Parameters:**
- `stake-amount`: Amount of STX to stake (must be >= MIN-VALIDATOR-STAKE)

**Returns:** `(ok true)` on success

**Requirements:**
- Stake amount must meet minimum requirement
- Caller must not already be registered

---

#### add-stake
```clarity
(define-public (add-stake (additional-stake uint)))
```
Adds additional stake to an existing validator, increasing voting power.

**Parameters:**
- `additional-stake`: Amount of STX to add to existing stake

**Returns:** `(ok new-stake)` with updated total stake

**Requirements:**
- Caller must be a registered validator

---

#### report-block-validation
```clarity
(define-public (report-block-validation (validated bool)))
```
Records block validation performance for reputation tracking.

**Parameters:**
- `validated`: `true` if block was successfully validated, `false` if missed

**Returns:** `(ok true)` on success

**Requirements:**
- Caller must be a registered validator

---

#### propose-slashing
```clarity
(define-public (propose-slashing (validator principal) (slash-percentage uint) (reason (string-ascii 256))))
```
Creates a new slashing proposal for community voting.

**Parameters:**
- `validator`: Principal address of validator to slash
- `slash-percentage`: Percentage of stake to slash (0-100)
- `reason`: Text explanation for the slashing proposal (max 256 characters)

**Returns:** `(ok proposal-id)` with the new proposal ID

**Requirements:**
- Caller must be an active validator
- Target validator must exist
- Slash percentage must be <= MAX-SLASH-PERCENTAGE

---

#### vote-on-proposal
```clarity
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool)))
```
Casts a vote on an active slashing proposal.

**Parameters:**
- `proposal-id`: ID of the proposal to vote on
- `vote-for`: `true` to approve, `false` to reject

**Returns:** `(ok true)` on success

**Requirements:**
- Caller must be an active validator
- Proposal must exist and be active
- Caller must not have already voted
- Voting period must not have expired

---

#### execute-slashing-proposal
```clarity
(define-public (execute-slashing-proposal (proposal-id uint)))
```
Executes a passed slashing proposal, reducing the validator's stake.

**Parameters:**
- `proposal-id`: ID of the proposal to execute

**Returns:** `(ok slash-amount)` with the amount of stake slashed

**Requirements:**
- Proposal must exist
- Voting period must have ended
- Proposal must not have been executed
- Quorum must be met (30% of total stake voted)
- Approval threshold must be met (66% voted in favor)

---

#### deactivate-validator
```clarity
(define-public (deactivate-validator (validator principal)))
```
Deactivates a validator, preventing them from voting or proposing.

**Parameters:**
- `validator`: Principal address of validator to deactivate

**Returns:** `(ok true)` on success

**Requirements:**
- Caller must be the validator themselves or the contract owner

---

#### reactivate-validator
```clarity
(define-public (reactivate-validator))
```
Reactivates a deactivated validator account.

**Returns:** `(ok true)` on success

**Requirements:**
- Caller must be a registered validator
- Validator's stake must meet minimum requirement

---

### Read-Only Functions

#### get-validator-info
```clarity
(define-read-only (get-validator-info (validator principal)))
```
Retrieves complete information about a validator.

**Returns:** Optional validator data structure

---

#### get-proposal-details
```clarity
(define-read-only (get-proposal-details (proposal-id uint)))
```
Retrieves complete information about a slashing proposal.

**Returns:** Optional proposal data structure

---

#### has-voted
```clarity
(define-read-only (has-voted (proposal-id uint) (voter principal)))
```
Checks if a specific address has voted on a proposal.

**Returns:** `(ok bool)` indicating vote status

---

#### get-total-stake
```clarity
(define-read-only (get-total-stake))
```
Returns the total amount of stake across all validators.

**Returns:** `(ok uint)` with total stake amount

---

#### get-proposal-nonce
```clarity
(define-read-only (get-proposal-nonce))
```
Returns the current proposal counter.

**Returns:** `(ok uint)` with current proposal count

---

#### get-validator-reputation
```clarity
(define-read-only (get-validator-reputation (validator principal)))
```
Calculates reputation score (0-100) based on validation performance.

**Returns:** `(ok uint)` with reputation percentage

**Formula:** `(total-blocks-validated * 100) / (total-blocks-validated + missed-blocks)`

---

#### is-proposal-active
```clarity
(define-read-only (is-proposal-active (proposal-id uint)))
```
Checks if a proposal is currently accepting votes.

**Returns:** `(ok bool)` indicating active status

---

#### get-governance-params
```clarity
(define-read-only (get-governance-params))
```
Returns all governance parameters and thresholds.

**Returns:** Tuple containing all configuration constants

---

## Deployment Guide

### Local Development (Devnet)

1. Start the local development environment:
```bash
clarinet integrate
```

2. Deploy the contract:
```bash
clarinet deployments generate --devnet
clarinet deployments apply --devnet
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Generate deployment plan:
```bash
clarinet deployments generate --testnet
```

3. Review the deployment plan in `deployments/default.testnet-plan.yaml`

4. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

5. Verify deployment:
```bash
clarinet deployments check --testnet
```

### Mainnet Deployment

1. Update configuration in `settings/Mainnet.toml`

2. Perform security audit of the contract code

3. Generate mainnet deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Review and test deployment plan thoroughly

5. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

6. Verify contract on explorer and document contract address

### Post-Deployment Verification

After deployment, verify the contract is functioning correctly:

```bash
# Check contract deployment
clarinet deployments check

# Verify contract exists on-chain
stx-cli balance <contract-address>

# Test read-only function
stx-cli contract-call <contract-address> get-governance-params
```

## Security Notes

### Access Control

- **Validator Registration**: Permissionless - any address meeting minimum stake can register
- **Proposal Creation**: Restricted to active validators only
- **Voting**: Restricted to active validators with stake
- **Execution**: Permissionless - any address can execute passed proposals
- **Deactivation**: Restricted to validator themselves or contract owner

### Security Considerations

1. **Stake Requirements**: The minimum stake (1 STX) creates an economic barrier to Sybil attacks while remaining accessible

2. **Voting Power**: Stake-weighted voting prevents majority attacks by small validators but requires consideration of centralization risks

3. **Quorum and Approval**: Combined 30% quorum and 66% approval requirements balance decisiveness with protection against rushed decisions

4. **Voting Period**: 144-block voting period (~24 hours) provides sufficient time for community participation

5. **Immutable Votes**: Votes cannot be changed once cast, preventing last-minute manipulation

6. **Single Execution**: Proposals can only be executed once, preventing double-slashing

7. **No Emergency Controls**: Contract has no pause or upgrade mechanisms - governance operates entirely through proposals

8. **Reputation Impact**: On-chain reputation tracking provides transparency but relies on honest reporting

### Known Limitations

1. **Self-Reporting**: Block validation reporting is self-reported by validators and not cryptographically verified

2. **No Stake Withdrawal**: Contract does not include mechanisms for validators to withdraw stake

3. **No Proposal Cancellation**: Proposals cannot be cancelled after creation, even by the proposer

4. **Fixed Parameters**: Governance parameters are hardcoded and cannot be changed without contract upgrade

5. **No Delegation**: Validators cannot delegate their voting power to other addresses

6. **Limited Slashing Context**: Proposal reasons are limited to 256 ASCII characters

### Best Practices

1. **Due Diligence**: Thoroughly research proposals before voting
2. **Stake Management**: Only stake amounts you're willing to have locked indefinitely
3. **Reputation Monitoring**: Regularly check validator reputation scores
4. **Proposal Participation**: Active participation in voting prevents governance capture
5. **Multi-signature Setup**: Consider using multi-sig for high-value validator accounts

### Audit Status

This contract has not undergone a professional security audit. Users should exercise appropriate caution and conduct their own security review before deploying or interacting with this contract on mainnet.

### Bug Reporting

To report security vulnerabilities, please contact the project maintainers privately before public disclosure.

## License

This project is provided as-is for educational and development purposes.

## Contributing

Contributions are welcome. Please submit pull requests or open issues for bugs, features, or improvements.

## Support

For questions, issues, or discussions about ConsensusGov, please open an issue in the project repository.
