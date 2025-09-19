# PolicyImpact

PolicyImpact is a synthetic assets smart contract tracking government policy changes and regulatory environment effects. Built on the Stacks blockchain using Clarity, this contract enables the creation and trading of assets whose values are directly tied to policy impact scores, allowing users to hedge against or speculate on regulatory environment changes.

## Features

- **Policy Tracking**: Create and manage government policies with impact scores (0-100 scale)
- **Synthetic Asset Creation**: Generate assets tied to specific policies with configurable base values
- **Dynamic Value Calculation**: Asset values automatically adjust based on policy impact scores through multipliers
- **Authorized Updates**: Role-based access control for policy score updates
- **Asset Transfer System**: Secure transfer of synthetic assets between users
- **Balance Management**: Track asset holdings across multiple users and assets
- **Administrative Controls**: Admin functions for user authorization and contract management

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 2.0
- **Epoch**: 2.5
- **Token Standard**: Fungible tokens for synthetic assets
- **Architecture**: Map-based data storage with role-based access control

### Data Structures

- **Policies**: Store policy metadata, impact scores, and status
- **Synthetic Assets**: Link assets to policies with base values and multipliers
- **Asset Balances**: Track user holdings for each asset
- **Authorized Updaters**: Manage permissions for policy updates

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Stacks smart contract development tool
- Node.js (v16 or higher)
- npm or yarn package manager

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd PolicyImpact
```

2. Navigate to the contract directory:
```bash
cd PolicyImpact_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

## Usage Examples

### Creating a Policy

```clarity
;; Create a new policy with initial impact score
(contract-call? .PolicyImpact create-policy
  "Clean Energy Act"
  "Federal legislation promoting renewable energy adoption"
  u75)
```

### Creating a Synthetic Asset

```clarity
;; Create an asset tied to policy ID 1 with base value 1000
(contract-call? .PolicyImpact create-synthetic-asset
  "CLEAN-ENERGY-TOKEN"
  u1
  u1000
  u10000)
```

### Transferring Assets

```clarity
;; Transfer 100 units of asset ID 1 to another user
(contract-call? .PolicyImpact transfer-asset
  u1
  u100
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Updating Policy Scores

```clarity
;; Update policy impact score (authorized users only)
(contract-call? .PolicyImpact update-policy-score u1 u85)
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions

- `set-admin(new-admin: principal)` - Transfer admin rights to a new principal
- `authorize-updater(updater: principal)` - Grant policy update permissions
- `revoke-updater(updater: principal)` - Remove policy update permissions

#### Policy Management

- `create-policy(name, description, initial-score)` - Create a new policy entry
- `update-policy-score(policy-id, new-score)` - Update policy impact score (0-100)

#### Asset Management

- `create-synthetic-asset(name, policy-id, base-value, initial-supply)` - Create new synthetic asset
- `transfer-asset(asset-id, amount, recipient)` - Transfer asset between users
- `update-asset-multiplier(asset-id)` - Recalculate asset multiplier based on policy score

### Read-Only Functions

- `get-policy(policy-id)` - Retrieve policy details
- `get-synthetic-asset(asset-id)` - Retrieve asset information
- `get-asset-balance(asset-id, holder)` - Check user's asset balance
- `get-asset-value(asset-id)` - Calculate current asset value
- `get-total-policies()` - Get total number of policies
- `get-total-assets()` - Get total number of assets
- `is-authorized-updater(user)` - Check if user can update policies
- `get-admin()` - Get current contract administrator

### Value Calculation

Asset values are calculated using the formula:
```
Current Value = Base Value × Current Multiplier
```

Where the multiplier ranges from 50-150 (0.5x to 1.5x) based on policy impact scores:
```
Multiplier = 50 + Policy Impact Score
```

## Deployment Guide

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract:
```clarity
::deploy_contracts
```

3. Test contract functions:
```clarity
(contract-call? .PolicyImpact get-admin)
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

## Testing

The project includes comprehensive test coverage using Vitest and Clarinet SDK:

```bash
# Run all tests
npm test

# Run tests with coverage report
npm run test:report

# Watch mode for development
npm run test:watch
```

Test files are located in the `tests/` directory and cover:
- Policy creation and management
- Asset creation and transfers
- Authorization and access control
- Value calculations and multipliers
- Error handling and edge cases

## Security Notes

### Access Control

- Only the contract admin can authorize/revoke updaters
- Policy scores can only be updated by admin or authorized updaters
- Asset transfers require sufficient balance verification
- All critical functions include proper authorization checks

### Input Validation

- Policy scores are constrained to 0-100 range
- Asset amounts must be positive values
- All user inputs are validated before processing
- Proper error handling for edge cases

### Best Practices

- Use read-only functions for data queries to avoid state changes
- Always check function return values for error handling
- Validate policy and asset existence before operations
- Monitor contract state through event logs and read-only functions

### Known Limitations

- Policy scores are manually updated (no automatic oracle integration)
- Asset multipliers require manual recalculation after policy updates
- No built-in slashing or penalty mechanisms for malicious updates

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

This project is licensed under the ISC License.

## Support

For questions, issues, or contributions, please refer to the project's issue tracker or documentation.