SendFi is a decentralized peer-to-peer micro-remittance platform built on the Stacks blockchain using Clarity smart contracts. It enables low-cost, cross-border money transfers with minimal fees and instant settlement.

## Overview

SendFi revolutionizes international money transfers by eliminating traditional banking intermediaries and reducing transaction costs. Users can send money globally using STX tokens with transparent, minimal fees.

## Key Features

- **Peer-to-Peer Transfers**: Direct transfers between users without intermediaries
- **Low-Cost Transactions**: Minimal fees (0.1% - 0.5% of transfer amount)
- **Instant Settlement**: Near-instant transfers using blockchain technology
- **User Management**: Registration and profile management system
- **Fee Structure**: Transparent and competitive fee model
- **Transfer Limits**: Daily and per-transaction limits for security
- **Transaction History**: Complete audit trail of all transfers

## Architecture

### Core Components

1. **User Management**: Registration, profiles, and verification status
2. **Transfer Engine**: Core remittance functionality with fee calculation
3. **Fee System**: Dynamic fee structure based on transfer amount
4. **Security**: Daily limits and transaction controls
5. **History Tracking**: Complete transaction audit trail

### Smart Contract Structure

- **sendfi-core.clar**: Main contract handling all remittance operations

## Technical Specifications

### Transfer Fees
- Micro transfers (< 100 STX): 0.1%
- Small transfers (100-1000 STX): 0.3%
- Regular transfers (> 1000 STX): 0.5%
- Minimum fee: 0.01 STX

### Daily Limits
- Default daily limit: 10,000 STX
- Verified users: 50,000 STX
- Premium users: 100,000 STX

### Supported Operations
- User registration and profile management
- Send remittances with automatic fee calculation
- Receive transfers with instant notification
- Query transaction history
- Update daily limits
- Fee collection and management

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet with STX tokens
- Node.js and npm (for testing)

### Installation

1. Clone the repository
```bash
git clone <repository-url>
cd sendfi
```

2. Install dependencies
```bash
npm install
```

3. Check contract syntax
```bash
clarinet check
```

4. Run tests
```bash
npm test
```

### Usage

#### Register as a User
```clarity
(contract-call? .sendfi-core register-user "John Doe" "john@example.com")
```

#### Send Remittance
```clarity
(contract-call? .sendfi-core send-remittance 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 u1000000)
```

#### Check Balance
```clarity
(contract-call? .sendfi-core get-user-balance tx-sender)
```

## Contract Functions

### Public Functions
- `register-user`: Register a new user
- `send-remittance`: Send money to another user
- `update-daily-limit`: Update user's daily transfer limit
- `verify-user`: Mark user as verified (admin only)

### Read-Only Functions
- `get-user-profile`: Get user information
- `get-user-balance`: Get user's current balance
- `get-transfer-history`: Get user's transaction history
- `calculate-fee`: Calculate fee for a transfer amount
- `get-daily-usage`: Get user's daily transfer usage

## Security Features

- **Daily Limits**: Configurable daily transfer limits
- **User Verification**: KYC status tracking
- **Admin Controls**: Administrative functions for platform management
- **Transfer Validation**: Comprehensive input validation
- **Balance Checks**: Automatic balance verification before transfers

## Development

### Running Tests
```bash
clarinet test
```

### Local Development
```bash
clarinet integrate
```

### Deployment
```bash
clarinet deploy --network testnet
```

## Fee Structure Details

| Transfer Amount (STX) | Fee Percentage | Minimum Fee |
|----------------------|----------------|-------------|
| 0 - 100              | 0.1%          | 0.01 STX    |
| 100 - 1,000          | 0.3%          | 0.30 STX    |
| 1,000+               | 0.5%          | 5.00 STX    |

## Roadmap

- [ ] Multi-currency support
- [ ] Mobile app integration
- [ ] Liquidity pools
- [ ] Stablecoin integration
- [ ] Advanced analytics dashboard

## Contributing

1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## License

MIT License - see LICENSE file for details

## Support

For support, email support@sendfi.io or create an issue in this repository.