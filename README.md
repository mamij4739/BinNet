A blockchain-based smart waste management system that incentivizes proper waste disposal and collection through verified collection events and automatic payments.

## Overview

BinNet is a decentralized waste management platform built on the Stacks blockchain using Clarity smart contracts. The system connects waste bin owners, collectors, and municipalities in a transparent, incentivized network that promotes efficient waste collection and environmental responsibility.

## Core Features

### 🗂️ Smart Bin Registration
- Bin owners can register their waste bins with location data and capacity information
- Each bin receives a unique identifier and status tracking
- Registration requires a small deposit to prevent spam

### 💰 Automated Payments
- Collectors earn rewards for verified waste collection events
- Payments are automatically distributed based on collection verification
- Bin owners can fund their bins with STX tokens for collection rewards

### ✅ Collection Verification
- Multi-party verification system ensures legitimate collection events
- Collectors must provide proof of collection (timestamp, location verification)
- Dispute resolution mechanism for contested collections

### 📊 Network Statistics
- Track total bins registered, collections completed, and rewards distributed
- Monitor network health and participation metrics
- Transparent reporting for all stakeholders

## Smart Contract Architecture

The BinNet system consists of a single, comprehensive smart contract that manages:

1. **Bin Management**: Registration, funding, and status updates
2. **Collection Events**: Verification and reward distribution
3. **User Roles**: Bin owners, collectors, and verifiers
4. **Payment System**: Automatic STX distribution for collections
5. **Network Governance**: Fee management and system parameters

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Stacks wallet for testing

### Installation

1. Clone the repository
2. Install dependencies:
   ```bash
   npm install
   ```
3. Check contract syntax:
   ```bash
   clarinet check
   ```
4. Run tests:
   ```bash
   clarinet test
   ```

### Usage

#### For Bin Owners
1. Register your bin with location and capacity data
2. Fund your bin with STX tokens for collection rewards
3. Monitor collection events and verify legitimate collections

#### For Collectors
1. Browse available bins in your area
2. Collect waste and submit collection proof
3. Earn automatic rewards for verified collections

#### For Municipalities
1. Monitor waste collection efficiency in your area
2. Access transparent data on collection rates
3. Incentivize proper waste management through the platform

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Token Standard**: Native STX
- **Minimum Collection Reward**: 1000 micro-STX
- **Registration Fee**: 10000 micro-STX
- **Maximum Bin Capacity**: 1000 units

## Contract Functions

### Public Functions
- `register-bin`: Register a new waste bin
- `fund-bin`: Add STX tokens to a bin for collection rewards
- `collect-bin`: Submit a collection event for verification
- `verify-collection`: Verify a collection event (for authorized verifiers)
- `dispute-collection`: Challenge a collection event

### Read-Only Functions
- `get-bin-info`: Retrieve information about a specific bin
- `get-collection-info`: Get details about a collection event
- `get-network-stats`: View overall network statistics
- `is-collector`: Check if an address is a registered collector
- `is-verifier`: Check if an address is an authorized verifier

## Security Features

- Multi-signature verification for high-value collections
- Time-based collection windows to prevent fraud
- Deposit requirements to prevent spam registrations
- Role-based access control for sensitive operations

## Environmental Impact

BinNet promotes environmental sustainability by:
- Incentivizing regular waste collection
- Reducing overflow and improper disposal
- Providing data for optimized collection routes
- Encouraging community participation in waste management

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes and add tests
4. Run `clarinet check` to validate syntax
5. Submit a pull request

## License

MIT License - see LICENSE file for details

## Support

For technical support or questions about the BinNet system:
- Create an issue in the GitHub repository
- Contact the development team
- Join our community Discord

---

**Built with ❤️ for a cleaner, more sustainable future**