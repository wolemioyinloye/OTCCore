# OTCCore - Decentralized OTC Trading Desk

A secure, decentralized over-the-counter (OTC) trading platform built on the Stacks blockchain. OTCCore enables peer-to-peer trading of digital assets with advanced order management, security features, and minimal fees.

# Features

### Core Trading Features
- **Peer-to-Peer Trading**: Direct asset exchange between users without intermediaries
- **Flexible Order Management**: Create, fill, and cancel orders with customizable parameters
- **Multi-Asset Support**: Trade any SIP-010 compliant tokens
- **Partial Order Fills**: Execute trades in multiple smaller transactions
- **Time-Based Expiration**: Orders automatically expire after specified block height

### Security & Risk Management
- **Token Locking**: Assets are securely locked during active orders
- **Authorization System**: Only whitelisted tokens can be traded
- **Self-Trade Prevention**: Users cannot fill their own orders
- **Balance Verification**: Comprehensive balance checks before order execution
- **Emergency Controls**: Admin functions for platform management

### Economic Model
- **Low Fees**: Configurable platform fees (default 2.5%)
- **Minimum Order Sizes**: Prevents spam and ensures meaningful trades
- **Fee Distribution**: Platform fees collected for protocol sustainability

## Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) for development and testing
- [Stacks CLI](https://docs.stacks.co/docs/command-line-interface) for deployment
- Node.js 16+ for frontend integration (optional)

## 🛠️ Installation & Setup

### 1. Clone the Repository
```bash
git clone https://github.com/wolemioyinloye/OTCCore.git
cd OTCCore
```

### 2. Initialize Clarinet Project
```bash
clarinet new otccore-project
cd otccore-project
```

### 3. Add Contract
Copy the `otccore.clar` file to `contracts/` directory and add it to `Clarinet.toml`:

```toml
[contracts.otccore]
path = "contracts/otccore.clar"
depends_on = []

[contracts.sip-010-trait]
path = "contracts/sip-010-trait.clar"
depends_on = []
```

### 4. Run Tests
```bash
clarinet test
```

## Usage Guide

### Creating an Order

```clarity
;; Create a sell order: 1000 STX for 500 USDC, expires in 144 blocks (~24 hours)
(contract-call? .otccore create-order 
  .stx-token 
  .usdc-token 
  u1000000000 
  u500000000 
  u144)
```

### Filling an Order

```clarity
;; Fill order #1 with 100 STX worth
(contract-call? .otccore fill-order u1 u100000000)
```

### Canceling an Order

```clarity
;; Cancel your order #1
(contract-call? .otccore cancel-order u1)
```

### Reading Order Data

```clarity
;; Get order details
(contract-call? .otccore get-order u1)

;; Get user's orders
(contract-call? .otccore get-user-orders 'SP1234567890ABCDEF)
```

## Contract Architecture

### Core Components

1. **Order Management**
   - `create-order`: Create new trading orders
   - `fill-order`: Execute trades against existing orders
   - `cancel-order`: Cancel active orders

2. **Token Management**
   - `lock-tokens`: Secure asset locking during orders
   - `unlock-tokens`: Release locked assets
   - `transfer-tokens`: Handle asset transfers

3. **Authorization System**
   - `set-authorized-token`: Whitelist trading pairs
   - `is-authorized-token`: Check token authorization

4. **Admin Functions**
   - `set-platform-fee-rate`: Adjust trading fees
   - `set-min-order-amount`: Set minimum trade sizes
   - `emergency-pause`: Platform emergency controls

### Data Structures

```clarity
;; Order Structure
{
  maker: principal,
  token-in: principal,
  token-out: principal,
  amount-in: uint,
  amount-out: uint,
  filled: uint,
  status: (string-ascii 10),
  created-at: uint,
  expires-at: uint
}
```

## Configuration

### Platform Parameters

| Parameter | Default Value | Description |
|-----------|---------------|-------------|
| `platform-fee-rate` | 250 (2.5%) | Trading fee in basis points |
| `min-order-amount` | 1,000,000 µSTX | Minimum order size |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | `ERR-NOT-AUTHORIZED` | Unauthorized operation |
| 101 | `ERR-INVALID-AMOUNT` | Invalid amount specified |
| 102 | `ERR-ORDER-NOT-FOUND` | Order does not exist |
| 103 | `ERR-ORDER-ALREADY-FILLED` | Order is already filled/cancelled |
| 104 | `ERR-INSUFFICIENT-BALANCE` | Insufficient token balance |
| 105 | `ERR-INVALID-PRICE` | Invalid price specified |
| 106 | `ERR-SELF-TRADE` | Cannot trade with yourself |
| 107 | `ERR-ORDER-EXPIRED` | Order has expired |
| 108 | `ERR-INVALID-TOKEN` | Token not authorized for trading |

## Testing

Run comprehensive tests with Clarinet:

```bash
# Run all tests
clarinet test

# Run specific test file
clarinet test tests/trading.test.ts

# Check contract syntax
clarinet check
```

### Test Coverage
- Order creation and validation
- Partial and full order fills
- Order cancellation
- Token authorization
- Fee calculations
- Error handling
- Edge cases and boundary conditions

## Deployment

### Testnet Deployment
```bash
# Deploy to testnet
clarinet deploy --testnet

# Verify deployment
stx call_read_only_function ST1234567890ABCDEF.otccore get-order-nonce --testnet
```

### Mainnet Deployment
```bash
# Deploy to mainnet (ensure thorough testing first)
clarinet deploy --mainnet
```

## Security Considerations

### Best Practices Implemented
- **Reentrancy Protection**: State changes before external calls
- **Integer Overflow Protection**: Safe arithmetic operations
- **Access Control**: Role-based permissions
- **Input Validation**: Comprehensive parameter checking
- **Token Authorization**: Whitelist-based asset support

### Audit Recommendations
- Third-party security audit before mainnet deployment
- Formal verification of critical functions
- Extensive testnet testing with real users
- Bug bounty program for vulnerability discovery

## Contributing

1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Open a Pull Request

### Development Guidelines
- Follow Clarity best practices
- Add comprehensive tests for new features
- Update documentation for API changes
- Ensure backward compatibility when possible


## Analytics

Track platform metrics:
- Total trading volume
- Active orders count
- Unique traders
- Fee collection
- Token pair popularity