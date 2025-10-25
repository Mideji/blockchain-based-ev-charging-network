# Blockchain-Based EV Charging Network

A decentralized electric vehicle (EV) charging network for transparent billing and peer-to-peer energy sharing.

## Overview

This project implements a blockchain-based infrastructure for managing EV charging stations, enabling transparent billing, peer-to-peer energy sharing, and automated payments using smart contracts on the Stacks blockchain.

## Features

### Charging Station Registry
- Register public and private EV charging stations on the blockchain
- Verify station authenticity and operational status
- Track station locations, capacity, and availability
- Maintain immutable records of station ownership and specifications

### Payment and Reward System
- Automated payment processing for EV charging sessions
- Transparent billing based on energy consumption
- Reward mechanisms for energy contributors
- Support for peer-to-peer energy trading
- Real-time settlement of charging fees

## Smart Contracts

### 1. Charging Station Registry (`charging-station-registry.clar`)
Manages the registration and verification of EV charging stations across the network.

**Key Functions:**
- Station registration and deregistration
- Owner verification and authentication
- Station status updates
- Location and capacity tracking

### 2. Payment and Reward Contract (`payment-and-reward-contract.clar`)
Handles all financial transactions related to EV charging and energy contribution rewards.

**Key Functions:**
- Process charging payments
- Calculate and distribute rewards
- Track energy contributions
- Manage user balances

## Technology Stack

- **Blockchain:** Stacks
- **Smart Contract Language:** Clarity
- **Development Framework:** Clarinet
- **Testing:** Clarinet test suite

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js (for running tests)
- Git

### Installation

```bash
# Clone the repository
git clone https://github.com/Mideji/blockchain-based-ev-charging-network.git

# Navigate to project directory
cd blockchain-based-ev-charging-network

# Install dependencies
npm install

# Check contract syntax
clarinet check
```

### Testing

```bash
# Run all tests
clarinet test

# Run specific contract tests
clarinet test tests/charging-station-registry_test.ts
clarinet test tests/payment-and-reward-contract_test.ts
```

## Use Cases

1. **Public Charging Stations:** Municipal and commercial operators can register stations and receive automated payments
2. **Private Energy Sharing:** Homeowners can share their charging infrastructure and earn rewards
3. **Fleet Management:** Companies can track charging costs and manage multiple vehicles
4. **Transparent Billing:** Users receive clear, immutable records of all charging transactions
5. **Energy Trading:** Participants can trade excess renewable energy through the network

## Architecture

The system consists of two main smart contracts that work independently:

- **Registry Contract:** Maintains a decentralized database of all charging stations
- **Payment Contract:** Manages the economic layer of the network

Both contracts store data on-chain, ensuring transparency, immutability, and decentralization.

## Security Considerations

- All station registrations are verified and immutable
- Payments are processed atomically to prevent double-spending
- Owner-only functions are protected with proper authorization checks
- All transactions are publicly auditable on the blockchain

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

This project is open source and available under the MIT License.

## Contact

For questions or support, please open an issue in the GitHub repository.

## Roadmap

- [ ] Integration with physical charging station hardware
- [ ] Mobile application for users
- [ ] Dynamic pricing based on demand
- [ ] Integration with renewable energy certificates
- [ ] Cross-chain compatibility for broader adoption
