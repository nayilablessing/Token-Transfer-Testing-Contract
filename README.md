# 🪙 Token Transfer Testing Contract

A simple fungible token implementation with comprehensive testing capabilities using Clarinet.

## 🎯 Features

- ✨ Fungible token creation
- 💸 Token transfers
- 🏦 Minting capabilities
- 🔥 Token burning
- 📊 Balance checking
- 🔍 Token information queries

## 🚀 Getting Started

1. Install Clarinet
2. Clone this repository
3. Run tests:
```bash
clarinet test
```

## 📋 Contract Functions

### Administrative Functions
- `initialize`: Set token metadata
- `mint`: Create new tokens
- `burn`: Destroy tokens

### User Functions
- `transfer`: Transfer tokens between accounts
- `get-balance`: Check account balance
- `get-token-balance`: Alternative balance check

### Information Functions
- `get-name`: Token name
- `get-symbol`: Token symbol
- `get-decimals`: Token decimals
- `get-token-uri`: Token URI
- `get-total-supply`: Total supply

## 🔒 Security

- Owner-only functions protected
- Balance checks implemented
- Amount validation included

## 🧪 Testing

Run the test suite to verify:
- Token minting
- Transfer functionality
- Balance tracking
- Burning mechanism
```

Git commit message:
```
feat: implement fungible token contract with testing infrastructure
```

PR Title:
```
Add Fungible Token Contract with Test Suite
```

PR Description:
```
This PR introduces a new fungible token contract designed for testing purposes:

- Implements basic FT functionality (mint, burn, transfer)
- Includes metadata management
- Adds balance tracking
- Implements security checks
- Ready for Clarinet testing suite

The contract serves as a foundation for learning token testing patterns in Clarity.


