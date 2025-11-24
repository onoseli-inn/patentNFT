# patentNFT

A Clarity smart contract for the Stacks blockchain that enables minting patents as NFTs with fractionalized ownership and automated royalty distribution for derivative works.

## Overview

The patentNFT contract provides a decentralized framework for managing intellectual property rights as non-fungible tokens. It enables patent holders to fractionalize ownership through shares, register derivative works, and automatically distribute royalties to shareholders proportionally to their ownership stake.

## Features

- **Patent NFT Minting**: Create unique patent NFTs with customizable metadata including title, description, and royalty rates
- **Fractionalized Ownership**: Divide patent ownership into shares that can be distributed among multiple stakeholders
- **Share Transfers**: Transfer ownership shares between principals while maintaining accurate accounting
- **Derivative Work Registration**: Register derivative patents based on existing patents with automatic royalty collection
- **Automated Royalty Distribution**: Proportionally distribute royalties to shareholders based on their ownership percentage
- **Royalty Claiming**: Shareholders can claim their accumulated royalties at any time
- **Patent Status Management**: Creators can deactivate patents when needed
- **Transparent Royalty Tracking**: On-chain tracking of total royalties collected per patent

## Technical Specifications

### Blockchain Platform
- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Epoch**: Latest

### Contract Parameters

- **Maximum Royalty Rate**: 10% (1000 basis points)
- **Basis Points System**: 10000 basis points = 100%
- **Default Derivative Shares**: 1000 shares

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-found | Patent or resource not found |
| u102 | err-already-exists | Resource already exists |
| u103 | err-invalid-share | Invalid share amount or insufficient shares |
| u104 | err-unauthorized | Unauthorized operation |
| u105 | err-insufficient-funds | Insufficient funds for operation |
| u106 | err-invalid-royalty | Invalid royalty rate (exceeds maximum) |
| u107 | err-no-shares | No shares owned |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime for development and testing
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment and interaction

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd patentNFT
```

2. Navigate to the contract directory:
```bash
cd patentNFT_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Minting a Patent NFT

```clarity
;; Mint a patent with 1000 shares and 5% royalty rate
(contract-call? .patentNFT mint-patent
  "Blockchain-Based Data Storage"
  "A novel method for storing encrypted data on blockchain networks with improved efficiency"
  u500  ;; 5% royalty rate (500 basis points)
  u1000 ;; 1000 total shares
)
;; Returns: (ok u1) where u1 is the patent ID
```

### Transferring Shares

```clarity
;; Transfer 250 shares of patent #1 to another principal
(contract-call? .patentNFT transfer-shares
  u1  ;; patent-id
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; recipient
  u250  ;; share amount
)
;; Returns: (ok true)
```

### Registering a Derivative Work

```clarity
;; Register a derivative patent and pay royalties
(contract-call? .patentNFT register-derivative
  u1  ;; parent-patent-id
  "Enhanced Blockchain Storage"
  "An improvement to the original patent with advanced compression algorithms"
  u1000000  ;; payment amount in microSTX
)
;; Returns: (ok u2) where u2 is the new derivative patent ID
;; Automatically calculates and transfers required royalty based on parent's rate
```

### Updating and Claiming Royalties

```clarity
;; Update claimable royalties for a shareholder
(contract-call? .patentNFT update-claimable-royalties
  u1  ;; patent-id
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; shareholder
)

;; Claim accumulated royalties
(contract-call? .patentNFT claim-royalties
  u1  ;; patent-id
)
;; Returns: (ok <amount>) where amount is microSTX claimed
```

### Querying Patent Information

```clarity
;; Get patent details
(contract-call? .patentNFT get-patent u1)

;; Get shares owned by a principal
(contract-call? .patentNFT get-shares u1 tx-sender)

;; Get derivative information
(contract-call? .patentNFT get-derivative u2)

;; Get royalty pool total
(contract-call? .patentNFT get-royalty-pool u1)

;; Get claimable royalties for a shareholder
(contract-call? .patentNFT get-claimable-royalties u1 tx-sender)

;; Calculate royalty for a given amount
(contract-call? .patentNFT calculate-royalty u1 u1000000)
```

## Contract Functions Documentation

### Public Functions

#### mint-patent
```clarity
(define-public (mint-patent
  (title (string-ascii 100))
  (description (string-ascii 500))
  (royalty-rate uint)
  (total-shares uint)
))
```
Creates a new patent NFT with specified metadata and fractionalized shares.

**Parameters:**
- `title`: Patent title (max 100 ASCII characters)
- `description`: Patent description (max 500 ASCII characters)
- `royalty-rate`: Royalty rate in basis points (max 1000 = 10%)
- `total-shares`: Total number of shares for fractionalization

**Returns:** `(ok patent-id)` or error

**Requirements:**
- Total shares must be greater than 0
- Royalty rate must not exceed maximum (10%)

---

#### transfer-shares
```clarity
(define-public (transfer-shares
  (patent-id uint)
  (recipient principal)
  (share-amount uint)
))
```
Transfers shares from the sender to a recipient.

**Parameters:**
- `patent-id`: ID of the patent
- `recipient`: Principal receiving the shares
- `share-amount`: Number of shares to transfer

**Returns:** `(ok true)` or error

**Requirements:**
- Sender must own at least the specified share amount
- Share amount must be greater than 0

---

#### register-derivative
```clarity
(define-public (register-derivative
  (parent-patent-id uint)
  (derivative-title (string-ascii 100))
  (derivative-description (string-ascii 500))
  (payment-amount uint)
))
```
Registers a derivative work based on a parent patent and pays royalties.

**Parameters:**
- `parent-patent-id`: ID of the parent patent
- `derivative-title`: Title of the derivative work
- `derivative-description`: Description of the derivative work
- `payment-amount`: Payment amount in microSTX

**Returns:** `(ok derivative-id)` or error

**Requirements:**
- Parent patent must exist and be active
- Payment must be sufficient to cover calculated royalty
- Automatically transfers royalty to contract
- Creates new patent NFT for derivative

---

#### distribute-royalties
```clarity
(define-public (distribute-royalties (patent-id uint)))
```
Initiates royalty distribution for a patent (placeholder for future implementation).

**Parameters:**
- `patent-id`: ID of the patent

**Returns:** `(ok true)` or error

---

#### claim-royalties
```clarity
(define-public (claim-royalties (patent-id uint)))
```
Allows a shareholder to claim their accumulated royalties.

**Parameters:**
- `patent-id`: ID of the patent

**Returns:** `(ok amount)` where amount is the claimed royalties in microSTX

**Requirements:**
- Caller must have claimable royalties greater than 0
- Contract must have sufficient balance

---

#### update-claimable-royalties
```clarity
(define-public (update-claimable-royalties
  (patent-id uint)
  (shareholder principal)
))
```
Calculates and updates claimable royalties for a specific shareholder.

**Parameters:**
- `patent-id`: ID of the patent
- `shareholder`: Principal address of the shareholder

**Returns:** `(ok share-of-royalties)` where share-of-royalties is the calculated amount

**Note:** Must be called before a shareholder can claim royalties

---

#### deactivate-patent
```clarity
(define-public (deactivate-patent (patent-id uint)))
```
Deactivates a patent, preventing new derivatives from being registered.

**Parameters:**
- `patent-id`: ID of the patent to deactivate

**Returns:** `(ok true)` or error

**Requirements:**
- Only the patent creator can deactivate

---

### Read-Only Functions

#### get-patent
```clarity
(define-read-only (get-patent (patent-id uint)))
```
Returns complete patent metadata.

**Returns:** Optional patent data including title, description, creator, creation-time, royalty-rate, total-shares, and active status

---

#### get-shares
```clarity
(define-read-only (get-shares (patent-id uint) (owner principal)))
```
Returns the number of shares owned by a principal for a specific patent.

**Returns:** uint (number of shares, 0 if none)

---

#### get-derivative
```clarity
(define-read-only (get-derivative (derivative-id uint)))
```
Returns derivative work information.

**Returns:** Optional derivative data including parent-patent-id, creator, and royalty-paid

---

#### get-royalty-pool
```clarity
(define-read-only (get-royalty-pool (patent-id uint)))
```
Returns total royalties collected for a patent.

**Returns:** Optional pool data with total-collected amount

---

#### get-claimable-royalties
```clarity
(define-read-only (get-claimable-royalties (patent-id uint) (shareholder principal)))
```
Returns claimable royalties for a specific shareholder.

**Returns:** Optional data with claimable amount

---

#### get-owner
```clarity
(define-read-only (get-owner (patent-id uint)))
```
Returns the owner of a patent NFT.

**Returns:** `(ok (some principal))` or `(ok none)` if not found

---

#### get-last-patent-id
```clarity
(define-read-only (get-last-patent-id))
```
Returns the ID of the most recently minted patent.

**Returns:** `(ok uint)`

---

#### calculate-royalty
```clarity
(define-read-only (calculate-royalty (patent-id uint) (amount uint)))
```
Calculates the royalty amount for a given payment based on the patent's royalty rate.

**Parameters:**
- `patent-id`: ID of the patent
- `amount`: Payment amount to calculate royalty from

**Returns:** `(ok royalty-amount)` or error

---

## Deployment Guide

### Testnet Deployment

1. Configure your Stacks testnet wallet with STX tokens

2. Update the testnet settings:
```bash
cd patentNFT_contract
nano settings/Testnet.toml
```

3. Deploy to testnet:
```bash
clarinet deployments apply -p settings/Testnet.toml
```

### Mainnet Deployment

1. Ensure sufficient STX for deployment fees in your mainnet wallet

2. Review and update mainnet settings:
```bash
nano settings/Mainnet.toml
```

3. Thoroughly test on testnet before mainnet deployment

4. Deploy to mainnet:
```bash
clarinet deployments apply -p settings/Mainnet.toml
```

5. Verify the contract deployment on a Stacks explorer

### Devnet Deployment

For local development and testing:

```bash
clarinet integrate
```

This starts a local devnet with the contract deployed.

## Security Notes

### Best Practices

1. **Share Management**: Always verify share balances before transfers to prevent unauthorized share movements

2. **Royalty Calculation**: The contract uses basis points (10000 = 100%) to avoid rounding errors in royalty calculations

3. **Payment Verification**: The `register-derivative` function verifies that payments meet the minimum required royalty before processing

4. **Access Control**: Only patent creators can deactivate their patents, preventing unauthorized status changes

5. **Immutable Patent Data**: Once created, patent metadata (title, description) cannot be modified to maintain data integrity

### Security Considerations

1. **Royalty Distribution**: Shareholders must call `update-claimable-royalties` before claiming. Consider implementing automated distribution mechanisms

2. **Integer Arithmetic**: All calculations use Clarity's safe integer arithmetic, preventing overflow/underflow vulnerabilities

3. **STX Transfers**: The contract holds royalty payments and distributes them to shareholders. Ensure the contract has sufficient balance before claiming

4. **Reentrancy**: Clarity's design prevents reentrancy attacks by default

5. **Patent Deactivation**: Deactivating a patent prevents new derivatives but does not affect existing royalty claims

### Recommendations

- **Audit**: Conduct a professional security audit before mainnet deployment
- **Testing**: Implement comprehensive unit and integration tests
- **Monitoring**: Monitor contract activity and royalty pools regularly
- **Documentation**: Keep detailed records of patent IDs, shareholders, and transactions
- **Upgrades**: This contract does not include upgrade mechanisms. Plan for potential future versions

### Known Limitations

1. The `distribute-royalties` function is currently a placeholder and requires additional implementation for automatic distribution
2. Share transfers do not automatically update claimable royalties - shareholders must call `update-claimable-royalties` explicitly
3. No built-in dispute resolution mechanism for patent conflicts
4. Maximum string lengths are fixed (100 for titles, 500 for descriptions)

## Data Structures

### Patent Map
```clarity
{
  title: (string-ascii 100),
  description: (string-ascii 500),
  creator: principal,
  creation-time: uint,
  royalty-rate: uint,
  total-shares: uint,
  active: bool
}
```

### Patent Shares Map
```clarity
{patent-id: uint, owner: principal} => {shares: uint}
```

### Derivatives Map
```clarity
{
  parent-patent-id: uint,
  creator: principal,
  royalty-paid: uint
}
```

### Royalty Pool Map
```clarity
{total-collected: uint}
```

### Claimable Royalties Map
```clarity
{patent-id: uint, shareholder: principal} => {amount: uint}
```

## License

This project is provided as-is. Review and modify according to your specific licensing requirements.

## Contributing

Contributions are welcome. Please ensure all changes include appropriate tests and documentation.

## Support

For questions and support, please open an issue in the project repository.
