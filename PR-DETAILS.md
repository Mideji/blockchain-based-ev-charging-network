## Description

This PR introduces the core smart contracts for the blockchain-based EV charging network. The implementation provides a decentralized infrastructure for managing EV charging stations and processing payments with automated rewards for energy contributors.

## Changes

### Charging Station Registry Contract
- Station registration with location coordinates and capacity tracking
- Owner verification and authorization controls
- Real-time availability management
- Support for both public and private charging stations
- Session counting and usage statistics
- Status management (active, inactive, maintenance, offline)

### Payment and Reward Contract
- Deposit and withdrawal functionality for user balances
- Charging session lifecycle management
- Automated payment processing with transparent billing
- 10% reward distribution to energy contributors
- Reward claiming mechanism with contribution tracking
- Complete payment history and session records

## Technical Details

**Contract Features:**
- 264 lines in charging-station-registry.clar
- 331 lines in payment-and-reward-contract.clar
- No cross-contract dependencies
- All functions use proper error handling
- Read-only functions for data queries
- Comprehensive data validation

**Data Structures:**
- Station registry with geo-location support
- Session management with energy tracking
- Balance and payment records
- Reward distribution system
- Contribution statistics

## Testing

All contracts have been validated with `clarinet check` and pass syntax verification.

## Impact

This implementation enables:
- Transparent and immutable charging station records
- Automated payment processing without intermediaries
- Fair reward distribution for energy sharing
- Real-time station availability tracking
- Comprehensive usage analytics

## Future Enhancements

- Integration with IoT charging hardware
- Dynamic pricing algorithms
- Multi-token payment support
- Enhanced geographic search capabilities
