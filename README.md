
## Overview

Rental Vault transforms traditional paper-based lease agreements into verifiable on-chain records. Both parties digitally sign rental terms, creating an immutable audit trail that prevents misunderstandings and provides legal clarity. The system manages security deposits, rental payments, lease durations, and agreement terminations through transparent blockchain logic.

## Core Features

### Agreement Creation
Landlords initiate rental agreements by specifying property details, monthly rent amounts, security deposit requirements, and lease duration. Each agreement receives a unique identifier and remains in pending status until tenant acceptance.

### Dual-Party Verification
Tenants review proposed terms and digitally sign to activate the agreement. Both landlord and tenant signatures are cryptographically recorded, creating legally binding evidence of mutual consent.

### Deposit Management
Security deposits are tracked on-chain with exact amounts and timestamps. The system maintains clear records of when deposits were received and their current status, preventing disputes over financial obligations.

### Payment Tracking
Monthly rental payments are recorded with precision, including payment dates, amounts, and confirmation from both parties. The transparent ledger ensures accountability and simplifies accounting.

### Agreement Termination
Either party can initiate termination procedures with proper notice. The contract tracks termination requests, approval status, and final settlement details including deposit returns.

### Status Monitoring
Real-time queries reveal agreement states (pending, active, terminated), payment histories, outstanding balances, and compliance with lease terms.

## Technical Architecture

Built entirely in Clarity smart contract language, Rental Vault leverages Stacks blockchain security and Bitcoin finality. The contract uses maps for efficient data storage, principal types for identity verification, and uint types for financial precision.

### Data Structures
- Agreement records with comprehensive lease details
- Payment ledgers with timestamped transaction history
- Security deposit tracking with release mechanisms
- Signature verification for legal compliance

### Security Model
All state changes require proper authorization from relevant parties. Landlords control agreement creation and approval workflows, while tenants control payment submissions and acceptance confirmations. The contract enforces strict validation rules preventing unauthorized modifications.

## Use Cases

**Residential Leasing**: Apartment and house rentals with clear monthly obligations and deposit protection.

**Commercial Properties**: Office and retail space agreements with extended lease terms and complex payment structures.

**Short-Term Rentals**: Flexible agreements for temporary housing with accelerated payment schedules.

**Dispute Prevention**: Immutable records that serve as evidence in disagreements, reducing legal costs and resolution time.

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for deployment
- Basic understanding of Clarity smart contracts

### Installation
```bash
clarinet check
clarinet test
```

### Deployment
Deploy to Stacks testnet or mainnet using Clarinet deployment plans or directly through Stacks Explorer.

## Contract Interactions

Landlords call agreement creation functions with tenant principals and lease terms. Tenants accept agreements and submit payment confirmations. Both parties can query agreement status and payment histories at any time.

## Security Considerations

The contract validates all inputs, ensures proper authorization for sensitive operations, and maintains immutable records of all transactions. However, users should verify all agreement terms carefully before signing, as blockchain transactions cannot be reversed.

## Future Enhancements

Potential expansions include automated payment scheduling, integration with oracles for property verification, multi-unit property management, and escrow services for dispute resolution.

## License

MIT License - Free for commercial and personal use.

## Support

For questions, issues, or contributions, please refer to the project repository documentation.
