# CorporatePolicy

A decentralized workplace democracy system built on Stacks blockchain that enables employees to propose, vote on, and implement company policies democratically through smart contracts.

## Overview

CorporatePolicy transforms traditional top-down corporate governance into a transparent, democratic process where employees can participate directly in shaping company policies and handbook updates. The system ensures fair voting, transparent results, and immutable policy records on the blockchain.

## Features

- **Democratic Policy Proposals**: Any active employee can propose new company policies
- **Transparent Voting System**: Secure, blockchain-based voting with configurable approval thresholds
- **Employee Registry**: Manage active employees with department tracking
- **Time-bound Voting**: Configurable voting periods to ensure timely decision-making
- **Policy Content Management**: Store full policy text with effective dates
- **Administrative Controls**: Owner-managed system parameters and employee registration
- **Vote Tracking**: Prevent double voting and maintain voting history
- **Automatic Policy Finalization**: Policies are automatically approved or rejected based on vote results

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 2.0
- **Epoch**: 2.5
- **Contract Version**: 1.0.0
- **Testing Framework**: Vitest with Clarinet SDK

### Key Parameters

- **Default Voting Period**: 1008 blocks (~1 week)
- **Minimum Votes Required**: 3 votes
- **Approval Threshold**: 51%
- **Maximum Policy Title**: 100 characters
- **Maximum Policy Description**: 500 characters
- **Maximum Policy Content**: 1000 characters

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) CLI tool
- Node.js 16+ and npm
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd CorporatePolicy
```

2. Navigate to the contract directory:
```bash
cd CorporatePolicy_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

5. Check contract syntax:
```bash
clarinet check
```

## Usage Examples

### Employee Registration

Only the contract owner can register employees:

```clarity
;; Register a new employee
(contract-call? .CorporatePolicy register-employee 'SP1ABCD... "Engineering")
```

### Proposing a Policy

Any active employee can propose a policy:

```clarity
;; Propose a new remote work policy
(contract-call? .CorporatePolicy propose-policy
    "Remote Work Policy"
    "Guidelines for remote work arrangements and expectations"
    "Employees may work remotely up to 3 days per week with manager approval...")
```

### Starting a Vote

The contract owner initiates voting on pending proposals:

```clarity
;; Start voting on policy ID 1
(contract-call? .CorporatePolicy start-voting u1)
```

### Voting on a Policy

Active employees can vote on policies during the voting period:

```clarity
;; Vote yes on policy ID 1
(contract-call? .CorporatePolicy vote-on-policy u1 true)

;; Vote no on policy ID 1
(contract-call? .CorporatePolicy vote-on-policy u1 false)
```

### Finalizing a Policy

After the voting period ends, the owner can finalize the policy:

```clarity
;; Finalize policy ID 1 (approves or rejects based on votes)
(contract-call? .CorporatePolicy finalize-policy u1)
```

## Contract Functions Documentation

### Employee Management

#### `register-employee`
- **Purpose**: Register a new employee in the system
- **Access**: Contract owner only
- **Parameters**:
  - `employee` (principal): Employee's Stacks address
  - `department` (string-ascii 50): Employee's department
- **Returns**: `(response bool uint)`

#### `deactivate-employee`
- **Purpose**: Deactivate an employee (prevents voting)
- **Access**: Contract owner only
- **Parameters**:
  - `employee` (principal): Employee's Stacks address
- **Returns**: `(response bool uint)`

### Policy Management

#### `propose-policy`
- **Purpose**: Submit a new policy proposal
- **Access**: Active employees only
- **Parameters**:
  - `title` (string-ascii 100): Policy title
  - `description` (string-ascii 500): Policy description
  - `content` (string-ascii 1000): Full policy text
- **Returns**: `(response uint uint)` - Policy ID if successful

#### `start-voting`
- **Purpose**: Begin the voting period for a pending policy
- **Access**: Contract owner only
- **Parameters**:
  - `policy-id` (uint): ID of the policy to start voting on
- **Returns**: `(response bool uint)`

#### `vote-on-policy`
- **Purpose**: Cast a vote on an active policy
- **Access**: Active employees only
- **Parameters**:
  - `policy-id` (uint): ID of the policy to vote on
  - `vote-yes` (bool): true for approval, false for rejection
- **Returns**: `(response bool uint)`

#### `finalize-policy`
- **Purpose**: Close voting and determine policy outcome
- **Access**: Contract owner only
- **Parameters**:
  - `policy-id` (uint): ID of the policy to finalize
- **Returns**: `(response bool uint)` - true if policy approved

### Administrative Functions

#### `update-voting-period`
- **Purpose**: Change the default voting period duration
- **Access**: Contract owner only
- **Parameters**:
  - `new-period` (uint): New voting period in blocks
- **Returns**: `(response bool uint)`

#### `update-min-votes`
- **Purpose**: Change the minimum votes required for policy finalization
- **Access**: Contract owner only
- **Parameters**:
  - `new-min` (uint): New minimum vote count
- **Returns**: `(response bool uint)`

#### `update-approval-threshold`
- **Purpose**: Change the approval percentage required
- **Access**: Contract owner only
- **Parameters**:
  - `new-threshold` (uint): New threshold (1-100)
- **Returns**: `(response bool uint)`

## Policy Status Flow

1. **PENDING** (1) - Policy proposed, waiting for admin to start voting
2. **VOTING** (3) - Active voting period
3. **APPROVED** (4) - Policy passed and becomes effective
4. **REJECTED** (5) - Policy failed to meet approval threshold

## Deployment Guide

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy and test functions:
```clarity
::deploy_contracts
::get_contracts
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`
2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`
2. Ensure thorough testing is complete
3. Deploy using Clarinet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

## Security Notes

### Access Controls
- **Contract Owner**: Can register/deactivate employees, start voting, finalize policies, and update system parameters
- **Active Employees**: Can propose policies and vote on active proposals
- **Inactive Employees**: Cannot vote or propose policies

### Voting Security
- **Double Voting Prevention**: Each employee can vote only once per policy
- **Time-bound Voting**: Votes can only be cast during the active voting period
- **Immutable Records**: All votes and policy changes are permanently recorded on-chain

### Data Integrity
- **Input Validation**: All string inputs are length-validated
- **Status Validation**: Policy operations are restricted based on current status
- **Threshold Validation**: Approval thresholds must be between 1-100%

### Potential Risks
- **Centralized Control**: Contract owner has significant control over the system
- **Block Height Dependency**: Voting periods are based on block height, which may vary
- **Storage Limits**: Policy content is limited to 1000 characters
- **No Policy Amendments**: Approved policies cannot be modified, only replaced with new proposals

## Error Codes

- `u100` - ERR_UNAUTHORIZED: Caller lacks required permissions
- `u101` - ERR_NOT_FOUND: Requested resource does not exist
- `u102` - ERR_ALREADY_EXISTS: Resource already exists
- `u103` - ERR_INVALID_PROPOSAL: Proposal data is invalid
- `u104` - ERR_VOTING_CLOSED: Voting period has ended or not started
- `u105` - ERR_ALREADY_VOTED: Employee has already voted on this policy
- `u106` - ERR_NOT_EMPLOYEE: Caller is not a registered active employee
- `u107` - ERR_INSUFFICIENT_VOTES: Not enough votes to finalize policy

## Contributing

1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Run the test suite: `npm test`
5. Submit a pull request

## License

This project is licensed under the ISC License.