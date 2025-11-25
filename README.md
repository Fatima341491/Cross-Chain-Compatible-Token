# Cross-Chain Compatible Token (CCT)

A production-ready, SIP-010 compliant fungible token smart contract built on the Stacks blockchain with integrated cross-chain bridge capabilities.

## Overview

The Cross-Chain Token (CCT) is a fully-featured fungible token implementation that extends the standard SIP-010 token functionality with secure bridge operations for cross-chain interoperability. This allows tokens to be transferred between the Stacks blockchain and other supported blockchain networks.

## Features

### Core Token Features
- **SIP-010 Compliant**: Fully implements the SIP-010 fungible token standard
- **Standard Operations**: Transfer, mint, and burn functionality
- **Configurable Metadata**: Customizable token name, symbol, decimals, and URI
- **Supply Management**: 1 trillion token maximum supply with 6 decimal places

### Cross-Chain Bridge Features
- **Bridge Out**: Lock/burn tokens on Stacks and receive them on destination chains
- **Bridge In**: Mint tokens on Stacks from other chain transactions
- **Transaction Tracking**: Complete audit trail of all bridge operations
- **Authorized Bridges**: Whitelist system for trusted bridge operators
- **Emergency Controls**: Pause mechanism for security incidents
- **Nonce System**: Prevents replay attacks and duplicate transactions

### Security Features
- **Access Control**: Owner-only administrative functions
- **Bridge Authorization**: Only approved bridges can mint tokens
- **Pause Mechanism**: Emergency stop for bridge operations
- **Transaction Deduplication**: Prevents double-spending across chains
- **Comprehensive Error Handling**: Clear error codes for all failure scenarios

## Technical Specifications

### Token Details
- **Name**: CrossChainToken
- **Symbol**: CCT
- **Decimals**: 6
- **Max Supply**: 1,000,000,000,000 (1 trillion)
- **Initial Supply**: 1,000,000,000 (minted to contract owner)

### Error Codes
- `u100` - Unauthorized operation
- `u101` - Insufficient balance
- `u102` - Invalid amount (must be > 0)
- `u103` - Bridge operations paused
- `u104` - Bridge not authorized
- `u105` - Transaction already exists
- `u106` - Transaction not found

## Usage

### Basic Token Operations

#### Transfer Tokens
```clarity
(contract-call? .cross-chain-token transfer u1000000 tx-sender 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 none)
```

#### Check Balance
```clarity
(contract-call? .cross-chain-token get-balance 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### Get Total Supply
```clarity
(contract-call? .cross-chain-token get-total-supply)
```

### Cross-Chain Operations

#### Bridge Tokens to Another Chain
```clarity
;; Bridge 100 CCT to Ethereum (chain-id: 1)
(contract-call? .cross-chain-token bridge-out 
  u100000000 
  u1 
  0x742d35cc6634c0532925a3b844bc9e7595f0abcd)
```

#### Bridge Tokens from Another Chain (Bridge Operator Only)
```clarity
(contract-call? .cross-chain-token bridge-in
  u100000000
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
  u1
  0x1234567890abcdef...)
```

### Administrative Operations

#### Authorize a Bridge
```clarity
(contract-call? .cross-chain-token authorize-bridge 'SP1234...BRIDGE)
```

#### Pause Bridge Operations
```clarity
(contract-call? .cross-chain-token toggle-bridge-pause)
```

#### Mint New Tokens (Owner Only)
```clarity
(contract-call? .cross-chain-token mint u1000000000 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Bridge Architecture

### Outbound Flow (Stacks → Other Chain)
1. User calls `bridge-out` with amount, destination chain, and recipient address
2. Tokens are burned from user's balance on Stacks
3. Transaction is recorded with unique hash
4. Event is emitted for bridge operators to monitor
5. Bridge operator validates and mints tokens on destination chain

### Inbound Flow (Other Chain → Stacks)
1. User initiates bridge transaction on source chain
2. Authorized bridge operator monitors the source chain
3. Bridge operator calls `bridge-in` with proof of source transaction
4. Tokens are minted to recipient on Stacks
5. Transaction is recorded to prevent replay

### Security Model
- Only authorized bridge operators can call `bridge-in`
- Each bridge transaction is tracked to prevent duplicates
- Nonce system prevents replay attacks
- Emergency pause can halt all bridge operations
- Contract owner can authorize/revoke bridge operators

## Deployment

### Prerequisites
- Clarinet development environment
- Stacks wallet for deployment
- STX for deployment gas fees

### Steps
1. Clone the repository
2. Configure network in `Clarinet.toml`
3. Test the contract: `clarinet test`
4. Deploy: `clarinet deploy`
5. Verify deployment on Stacks explorer

### Post-Deployment Configuration
1. Authorize bridge operators using `authorize-bridge`
2. Set token URI using `set-token-uri` (optional)
3. Mint initial supply if needed
4. Configure off-chain bridge infrastructure

## Testing

Run the test suite:
```bash
clarinet test
```

Check contract syntax:
```bash
clarinet check
```

Console testing:
```bash
clarinet console
```

## Integration Guide

### For DApp Developers
1. Import the SIP-010 trait interface
2. Use standard token functions (transfer, get-balance, etc.)
3. Listen for bridge events if implementing cross-chain features
4. Handle error codes appropriately in your UI

### For Bridge Operators
1. Get authorized by contract owner
2. Monitor source chains for bridge-out events
3. Validate transactions on source chains
4. Call `bridge-in` with verified transaction data
5. Implement proper security and validation checks

## Governance

The contract implements a simple owner-based governance model:
- **Contract Owner**: Can mint tokens, authorize bridges, pause operations
- **Bridge Operators**: Can mint tokens only via `bridge-in` function
- **Users**: Can transfer and bridge-out tokens

For production deployments, consider implementing DAO-based governance or multi-sig controls.

## Security Considerations

### Auditing
- This contract should undergo professional security audit before mainnet deployment
- Pay special attention to bridge authorization and transaction validation
- Test extensively on testnet with various edge cases

### Best Practices
- Never share bridge operator private keys
- Implement rate limiting on bridge operations
- Monitor bridge transactions for anomalies
- Have incident response procedures ready
- Keep emergency pause function accessible

### Known Limitations
- Bridge operators are trusted entities
- No built-in slashing for malicious bridge operators
- Simple pause mechanism (consider timelocks for production)

## Roadmap

- [ ] Multi-signature bridge authorization
- [ ] Governance token integration
- [ ] Fee mechanism for bridge operations
- [ ] Support for additional chains
- [ ] Light client verification
- [ ] Automated bridge operator rotation

## Contributing

Contributions are welcome! Please:
1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## Support

- GitHub Issues: Report bugs and request features
- Documentation: Check inline code comments
- Community: Join Stacks Discord for discussions

## Disclaimer

This smart contract is provided as-is. Users should conduct their own security audits and due diligence before using in production. The authors assume no liability for any losses incurred through use of this contract.
