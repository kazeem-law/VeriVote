# VeriVote

A decentralized endorsement platform for professional capabilities using stake-weighted peer validation and on-chain reputation accreditation mechanics built on the Stacks blockchain.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Data Structures](#data-structures)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

VeriVote is a trustless, decentralized platform that enables professionals to receive verifiable endorsements for their skills and capabilities. Unlike traditional endorsement systems, VeriVote uses stake-weighted validation where the credibility of an endorsement is proportional to the endorser's staked STX tokens. This creates economic incentives for honest, meaningful endorsements while building on-chain reputation that is transparent and immutable.

## Features

### Stake-Weighted Endorsements
- Endorsement credibility is weighted by the endorser's staked STX amount
- Higher stakes result in more influential endorsements
- Economic incentive alignment prevents spam and low-quality endorsements

### User Registration and Staking
- Users register with a minimum stake of 1 STX (1,000,000 microSTX)
- Stake can be increased at any time to boost endorsement weight
- Partial stake withdrawal supported while maintaining minimum balance

### Skill Registry
- Open skill catalog where any registered user can create new skills
- Skills organized by categories for easy discovery
- Unique skill identification prevents duplicates

### Reputation System
- On-chain reputation scores calculated from weighted endorsements
- Transparent tracking of endorsements given and received
- Cumulative weighted scores for each skill claim

### Endorsement Management
- Endorse other users' claimed skills
- Revoke endorsements when appropriate
- Active/inactive tracking for endorsement lifecycle

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Smart Contract Language | Clarity |
| Contract Version | 1.0.0 |
| Minimum Stake | 1 STX (1,000,000 microSTX) |
| Max Skill Name Length | 50 characters |
| Max Category Length | 30 characters |
| Endorsement Weight Multiplier | 100 |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks authorization |
| u101 | ERR-ALREADY-REGISTERED | User or skill already exists |
| u102 | ERR-NOT-REGISTERED | User not found in registry |
| u103 | ERR-INSUFFICIENT-STAKE | Stake below minimum requirement |
| u104 | ERR-SELF-ENDORSEMENT | Cannot endorse own skills |
| u105 | ERR-ALREADY-ENDORSED | Duplicate endorsement attempt |
| u106 | ERR-SKILL-NOT-FOUND | Skill ID does not exist |
| u107 | ERR-INVALID-SKILL-ID | Invalid skill identifier |
| u108 | ERR-ENDORSEMENT-NOT-FOUND | Endorsement record not found |
| u109 | ERR-CANNOT-REVOKE | Endorsement cannot be revoked |
| u110 | ERR-INVALID-AMOUNT | Invalid stake amount |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/VeriVote.git
cd VeriVote
```

2. Install dependencies:
```bash
cd VeriVote_contract
npm install
```

3. Run tests:
```bash
clarinet test
```

4. Start a local development console:
```bash
clarinet console
```

## Usage Examples

### Register as a User

Register on the platform with an initial stake of 5 STX:

```clarity
(contract-call? .VeriVote register-user u5000000)
```

### Add Additional Stake

Increase your stake to boost endorsement weight:

```clarity
(contract-call? .VeriVote add-stake u2000000)
```

### Create a New Skill

Create a skill category for others to claim and receive endorsements:

```clarity
(contract-call? .VeriVote create-skill "Smart Contract Development" "Blockchain")
```

### Claim a Skill

Declare proficiency in a skill (using skill ID 1):

```clarity
(contract-call? .VeriVote claim-skill u1)
```

### Endorse Another User

Endorse a user's claimed skill:

```clarity
(contract-call? .VeriVote endorse-skill 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1)
```

### Query User Reputation

Get a user's reputation score:

```clarity
(contract-call? .VeriVote get-reputation-score 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Get Platform Statistics

Retrieve overall platform metrics:

```clarity
(contract-call? .VeriVote get-platform-stats)
```

## Contract Functions

### Public Functions

#### User Management

| Function | Parameters | Returns | Description |
|----------|------------|---------|-------------|
| `register-user` | `stake-amount: uint` | `(response bool uint)` | Register as a platform user with initial stake |
| `add-stake` | `amount: uint` | `(response bool uint)` | Add additional stake to increase endorsement weight |
| `withdraw-stake` | `amount: uint` | `(response bool uint)` | Withdraw stake while maintaining minimum balance |

#### Skill Management

| Function | Parameters | Returns | Description |
|----------|------------|---------|-------------|
| `create-skill` | `name: string-ascii, category: string-ascii` | `(response uint uint)` | Create a new endorsable skill category |
| `claim-skill` | `skill-id: uint` | `(response bool uint)` | Claim proficiency in a registered skill |

#### Endorsement Operations

| Function | Parameters | Returns | Description |
|----------|------------|---------|-------------|
| `endorse-skill` | `endorsed: principal, skill-id: uint` | `(response uint uint)` | Endorse another user's skill claim |
| `revoke-endorsement` | `endorsed: principal, skill-id: uint` | `(response bool uint)` | Revoke a previously given endorsement |

### Read-Only Functions

| Function | Parameters | Returns | Description |
|----------|------------|---------|-------------|
| `get-user-profile` | `user: principal` | `(optional {...})` | Get complete user profile data |
| `get-user-stake` | `user: principal` | `(response uint uint)` | Get user's current stake amount |
| `get-reputation-score` | `user: principal` | `(response uint uint)` | Get user's reputation score |
| `get-skill` | `skill-id: uint` | `(optional {...})` | Get skill details by ID |
| `get-skill-id-by-name` | `name: string-ascii` | `(optional uint)` | Look up skill ID by name |
| `get-user-skill` | `user: principal, skill-id: uint` | `(optional {...})` | Get user's skill claim with endorsement data |
| `get-endorsement` | `endorser: principal, endorsed: principal, skill-id: uint` | `(optional {...})` | Get endorsement record details |
| `has-endorsed` | `endorser: principal, endorsed: principal, skill-id: uint` | `bool` | Check if active endorsement exists |
| `get-endorsement-weight` | `user: principal` | `(response uint uint)` | Calculate current endorsement weight |
| `get-total-skills` | none | `uint` | Get total number of registered skills |
| `get-platform-stats` | none | `{...}` | Get platform-wide statistics |
| `is-user-registered` | `user: principal` | `bool` | Check if user is registered |
| `get-minimum-stake` | none | `uint` | Get minimum stake requirement |

## Data Structures

### User Profile
```clarity
{
    stake-amount: uint,
    reputation-score: uint,
    total-endorsements-given: uint,
    total-endorsements-received: uint,
    registered-at: uint
}
```

### Skill
```clarity
{
    name: (string-ascii 50),
    category: (string-ascii 30),
    created-by: principal,
    total-endorsements: uint,
    created-at: uint
}
```

### User Skill
```clarity
{
    claimed-at: uint,
    endorsement-count: uint,
    weighted-score: uint
}
```

### Endorsement
```clarity
{
    stake-weight: uint,
    timestamp: uint,
    active: bool
}
```

## Deployment Guide

### Local Development

1. Start the Clarinet console:
```bash
cd VeriVote_contract
clarinet console
```

2. Deploy and interact with the contract in the console environment.

### Testnet Deployment

1. Configure your deployment settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Ensure you have sufficient STX for deployment fees

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

### Post-Deployment Verification

After deployment, verify the contract is operational:

```clarity
;; Check minimum stake requirement
(contract-call? '<deployer-address>.VeriVote get-minimum-stake)

;; Get initial platform stats
(contract-call? '<deployer-address>.VeriVote get-platform-stats)
```

## Security Notes

### Staking Mechanism
- All staked STX tokens are held by the contract
- Users must maintain minimum stake (1 STX) while registered
- Partial withdrawals are allowed above the minimum threshold

### Self-Endorsement Prevention
- The contract explicitly prevents users from endorsing their own skills
- This is enforced at the smart contract level with `ERR-SELF-ENDORSEMENT`

### Endorsement Integrity
- Each endorser can only endorse a specific user-skill combination once
- Endorsements can be revoked by the original endorser
- Revoked endorsements are marked inactive but not deleted

### Input Validation
- Skill names are limited to 50 ASCII characters
- Category names are limited to 30 ASCII characters
- Stake amounts must be positive and meet minimum requirements

### Access Control
- Contract owner is set at deployment time
- User registration requires stake transfer
- Only registered users can create skills, claim skills, or give endorsements

### Economic Security
- Stake-weighted endorsements create economic costs for spam
- Higher stakes increase endorsement influence, incentivizing commitment
- Withdrawal restrictions prevent stake manipulation around endorsements

### Recommendations
- Always verify transaction success before proceeding
- Monitor your stake balance to maintain platform access
- Review endorsement weights before giving endorsements
- Consider the economic implications of stake amounts on reputation

## License

This project is licensed under the MIT License - see the LICENSE file for details.

---

Built with Clarity on Stacks blockchain.
