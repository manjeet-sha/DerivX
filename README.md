# DerivX Protocol

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Clarity Version](https://img.shields.io/badge/Clarity-3.0-blue)](https://docs.stacks.co/clarity)
[![Tests](https://img.shields.io/badge/Tests-Vitest-green)](https://vitest.dev/)

> A sophisticated DeFi derivatives platform enabling trustless creation, trading, and settlement of tokenized options contracts with built-in risk management and oracle-driven pricing.

## 🚀 Overview

DerivX revolutionizes options trading by providing a fully decentralized marketplace where users can write, buy, and exercise options with algorithmic collateral management. The protocol features multi-token support, real-time price feeds, and automated settlement mechanisms for maximum capital efficiency.

### Key Features

- **🔒 Trustless Options Trading**: Write, buy, and exercise options without intermediaries
- **💰 Multi-Asset Support**: Trade options on any SIP-010 compliant token
- **🏦 Automated Collateral Management**: Intelligent collateral requirements and escrow
- **📊 Oracle Integration**: Real-time price feeds for accurate settlement
- **⚡ Instant Settlement**: Automated exercise and profit distribution
- **🛡️ Risk Management**: Built-in safeguards and validation mechanisms
- **📈 Portfolio Tracking**: Comprehensive position management for users

## 🏗️ Architecture

### Core Components

```mermaid
graph TB
    A[Options Writer] --> B[Write Option]
    C[Options Buyer] --> D[Buy Option]
    D --> E[Exercise Option]
    B --> F[Collateral Escrow]
    E --> G[Profit Settlement]
    H[Price Oracle] --> I[Real-time Pricing]
    I --> G
    J[Risk Manager] --> B
    J --> D
```

### Contract Structure

- **Options Registry**: Core mapping of option contracts with comprehensive metadata
- **User Positions**: Portfolio tracking for writers and holders
- **Token Whitelist**: Approved collateral assets management
- **Price Feeds**: Oracle integration for real-time market data
- **Administrative Controls**: Governance and protocol parameter management

## 📋 Protocol Specifications

### Option Types

- **Call Options**: Right to buy underlying asset at strike price
- **Put Options**: Right to sell underlying asset at strike price

### Collateral Requirements

- **Call Options**: Minimum collateral = Strike price
- **Put Options**: Minimum collateral = (Strike price × 100,000,000) / Current price

### Fee Structure

- **Protocol Fee**: Configurable up to 10% (1000 basis points)
- **Default Rate**: 1% (100 basis points)

## 🛠️ Installation & Setup

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) v2.0+
- [Node.js](https://nodejs.org/) v18+
- [Git](https://git-scm.com/)

### Quick Start

```bash
# Clone the repository
git clone https://github.com/manjeet-sha/DerivX.git
cd DerivX

# Install dependencies
npm install

# Run tests
npm test

# Check contract syntax
clarinet check

# Deploy to devnet
clarinet deploy --network devnet
```

## 🧪 Testing

The project includes comprehensive unit tests written in TypeScript using Vitest and the Clarinet SDK.

```bash
# Run all tests
npm test

# Run tests with coverage report
npm run test:report

# Watch mode for development
npm run test:watch
```

### Test Coverage

- ✅ Option writing and validation
- ✅ Option purchasing mechanics
- ✅ Exercise logic for calls and puts
- ✅ Collateral management
- ✅ Oracle price feed integration
- ✅ Administrative functions
- ✅ Error handling and edge cases

## 📖 API Reference

### Core Functions

#### `write-option`

Creates a new options contract with specified parameters.

```clarity
(write-option 
  (token <sip-010-trait>)
  (collateral-amount uint)
  (strike-price uint)
  (premium uint)
  (expiry uint)
  (option-type (string-ascii 4)))
```

**Parameters:**

- `token`: SIP-010 compliant token contract
- `collateral-amount`: Amount of collateral to lock
- `strike-price`: Exercise price for the option
- `premium`: Cost of the option
- `expiry`: Block height when option expires
- `option-type`: "CALL" or "PUT"

**Returns:** `(response uint uint)` - Option ID on success

#### `buy-option`

Purchases an existing option contract from the marketplace.

```clarity
(buy-option 
  (token <sip-010-trait>)
  (option-id uint))
```

**Parameters:**

- `token`: SIP-010 compliant token contract
- `option-id`: Unique identifier of the option to purchase

**Returns:** `(response bool uint)` - Success confirmation

#### `exercise-option`

Exercises an owned option contract at current market price.

```clarity
(exercise-option 
  (token <sip-010-trait>)
  (option-id uint))
```

**Parameters:**

- `token`: SIP-010 compliant token contract
- `option-id`: Unique identifier of the option to exercise

**Returns:** `(response bool uint)` - Exercise confirmation

### Read-Only Functions

#### `get-option`

Retrieves complete option details by ID.

```clarity
(get-option (option-id uint))
```

#### `get-user-position`

Fetches user's complete trading position.

```clarity
(get-user-position (user principal))
```

#### `get-protocol-fee-rate`

Returns current protocol fee rate in basis points.

```clarity
(get-protocol-fee-rate)
```

### Administrative Functions

#### `set-protocol-fee-rate`

Updates protocol fee rate (maximum 10%).

```clarity
(set-protocol-fee-rate (new-rate uint))
```

#### `update-price-feed`

Updates oracle price feed with validation.

```clarity
(update-price-feed 
  (symbol (string-ascii 10))
  (price uint)
  (timestamp uint))
```

#### `set-approved-token`

Manages token whitelist for collateral assets.

```clarity
(set-approved-token 
  (token principal)
  (approved bool))
```

## 🔧 Configuration

### Network Settings

The protocol supports deployment across multiple Stacks networks:

- **Devnet**: Local development and testing
- **Testnet**: Public testing environment
- **Mainnet**: Production deployment

Configuration files are located in the `settings/` directory.

### Supported Tokens

The protocol uses a whitelist approach for supported tokens:

- **Wrapped BTC** (critical system token)
- **Wrapped STX** (critical system token)
- Additional tokens can be added via governance

### Price Feeds

Oracle price feeds support various trading pairs:

- **BTC-USD** (critical price feed)
- **STX-USD** (critical price feed)
- Additional pairs configurable by protocol owner

## 🔒 Security Features

### Input Validation

- Comprehensive parameter validation for all public functions
- Principal address verification
- Token contract validation
- Symbol format checking

### Access Control

- Owner-only administrative functions
- Holder verification for option exercise
- Token approval requirements

### Risk Management

- Minimum collateral requirements
- Expiry validation
- Double-exercise prevention
- Critical token/symbol protection

### Error Handling

- Detailed error codes for different failure scenarios
- Graceful handling of edge cases
- Comprehensive assertion coverage

## 🚨 Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 1000 | `ERR-NOT-AUTHORIZED` | Insufficient permissions |
| 1001 | `ERR-INSUFFICIENT-BALANCE` | Insufficient token balance |
| 1002 | `ERR-INVALID-EXPIRY` | Invalid expiration date |
| 1003 | `ERR-INVALID-STRIKE-PRICE` | Invalid strike price |
| 1004 | `ERR-OPTION-NOT-FOUND` | Option does not exist |
| 1005 | `ERR-OPTION-EXPIRED` | Option has expired |
| 1006 | `ERR-INSUFFICIENT-COLLATERAL` | Insufficient collateral |
| 1007 | `ERR-ALREADY-EXERCISED` | Option already exercised |
| 1008 | `ERR-INVALID-PREMIUM` | Invalid premium amount |
| 1009 | `ERR-INVALID-TOKEN` | Token not approved |
| 1010 | `ERR-INVALID-SYMBOL` | Invalid price feed symbol |
| 1011 | `ERR-INVALID-TIMESTAMP` | Invalid timestamp |
| 1012 | `ERR-INVALID-ADDRESS` | Invalid principal address |
| 1013 | `ERR-ZERO-ADDRESS` | Zero address not allowed |
| 1014 | `ERR-EMPTY-SYMBOL` | Empty symbol not allowed |

## 🤝 Contributing

We welcome contributions to the DerivX Protocol! Please follow these guidelines:

1. **Fork** the repository
2. **Create** a feature branch (`git checkout -b feature/amazing-feature`)
3. **Commit** your changes (`git commit -m 'Add amazing feature'`)
4. **Push** to the branch (`git push origin feature/amazing-feature`)
5. **Open** a Pull Request

### Development Guidelines

- Follow Clarity coding standards
- Write comprehensive tests for new features
- Update documentation as needed
- Ensure all tests pass before submitting PR

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
