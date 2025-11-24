# PatentAsset

A secure escrow system for tokenized intellectual property (IP) transactions on the Stacks blockchain. This smart contract enables trustless transfer of IP rights by linking them to escrow-held funds, ensuring both parties are protected throughout the transaction process.

## Overview

PatentAsset provides a decentralized platform for buying and selling intellectual property rights. The contract acts as a trusted intermediary that holds funds in escrow while IP ownership is transferred, releasing payment only when both parties fulfill their obligations.

## Features

- **IP Asset Registration**: Register and track intellectual property assets with patent numbers and metadata
- **Secure Escrow System**: Funds are held in escrow until IP transfer is confirmed
- **Multi-Stage Transaction Flow**: Clear status tracking from pending to completion
- **Dispute Resolution**: Built-in dispute mechanism with contract owner arbitration
- **Ownership Transfer**: Automated IP ownership updates upon successful transactions
- **Cancellation Support**: Buyers can cancel pending transactions with automatic refunds
- **Transaction History**: Complete audit trail of all escrow activities
- **User Tracking**: Monitor active escrows for all participants

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Contract Version**: 1.0.0
- **Clarity Version**: 3
- **Epoch**: Latest

### Status Types

The contract supports five transaction statuses:

- `STATUS_PENDING (0)`: Escrow created, awaiting IP transfer
- `STATUS_IP_TRANSFERRED (1)`: Seller has confirmed IP transfer
- `STATUS_COMPLETED (2)`: Transaction completed, funds released
- `STATUS_DISPUTED (3)`: Buyer has disputed the transaction
- `STATUS_CANCELLED (4)`: Transaction cancelled with refund

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR_NOT_AUTHORIZED | Caller not authorized for this action |
| u101 | ERR_ESCROW_NOT_FOUND | Escrow or asset not found |
| u102 | ERR_ALREADY_EXISTS | Asset ID already registered |
| u103 | ERR_INVALID_STATUS | Invalid status for requested operation |
| u104 | ERR_INSUFFICIENT_FUNDS | Insufficient funds for transaction |
| u105 | ERR_TRANSFER_FAILED | STX transfer failed |
| u106 | ERR_NOT_BUYER | Caller is not the buyer |
| u107 | ERR_NOT_SELLER | Caller is not the seller |
| u108 | ERR_INVALID_AMOUNT | Invalid amount specified |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) v16 or higher
- [Stacks Wallet](https://www.hiro.so/wallet) for testnet/mainnet deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd PatentAsset
```

2. Install Clarinet (if not already installed):
```bash
# macOS
brew install clarinet

# Other platforms - see https://github.com/hirosystems/clarinet
```

3. Install dependencies:
```bash
npm install
```

4. Verify installation:
```bash
clarinet --version
```

### Running Tests

```bash
# Run all tests
npm test

# Run with Clarinet directly
clarinet test
```

## Usage Examples

### 1. Register an IP Asset

The IP owner must first register their patent or intellectual property:

```clarity
(contract-call? .PatentAsset register-ip-asset
    u1  ;; asset-id
    "Innovative Widget Technology"  ;; name
    "US123456789"  ;; patent-number
    u"A revolutionary widget that improves efficiency by 300%"  ;; description
)
```

### 2. Create an Escrow

A buyer creates an escrow by depositing STX tokens:

```clarity
(contract-call? .PatentAsset create-escrow
    u1  ;; asset-id
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; seller principal
    u1000000  ;; amount in microSTX (1 STX = 1,000,000 microSTX)
)
```

### 3. Confirm IP Transfer

The seller confirms they have transferred the IP rights:

```clarity
(contract-call? .PatentAsset confirm-ip-transfer
    u1  ;; escrow-id
)
```

### 4. Release Funds

The buyer confirms receipt of IP rights and releases payment:

```clarity
(contract-call? .PatentAsset release-funds
    u1  ;; escrow-id
)
```

### 5. Dispute an Escrow

If issues arise, the buyer can dispute the transaction:

```clarity
(contract-call? .PatentAsset dispute-escrow
    u1  ;; escrow-id
)
```

### 6. Cancel Escrow

A buyer can cancel a pending escrow:

```clarity
(contract-call? .PatentAsset cancel-escrow
    u1  ;; escrow-id
)
```

### Reading Data

Query IP asset information:

```clarity
(contract-call? .PatentAsset get-ip-asset u1)
```

Query escrow details:

```clarity
(contract-call? .PatentAsset get-escrow u1)
```

Check if user has an active escrow:

```clarity
(contract-call? .PatentAsset has-active-escrow
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    u1
)
```

## Contract Functions Documentation

### Public Functions

#### register-ip-asset
```clarity
(register-ip-asset (asset-id uint) (name string-ascii) (patent-number string-ascii) (description string-utf8))
```
Registers a new IP asset with the contract.

**Parameters:**
- `asset-id`: Unique identifier for the asset
- `name`: Asset name (max 100 ASCII characters)
- `patent-number`: Patent or registration number (max 50 ASCII characters)
- `description`: Detailed description (max 500 UTF-8 characters)

**Returns:** `(ok true)` on success

**Authorization:** Any user can register an asset

---

#### create-escrow
```clarity
(create-escrow (asset-id uint) (seller principal) (amount uint))
```
Creates an escrow transaction and deposits funds.

**Parameters:**
- `asset-id`: ID of the registered IP asset
- `seller`: Principal address of the asset owner
- `amount`: Amount in microSTX to escrow

**Returns:** `(ok escrow-id)` with the new escrow ID

**Authorization:** Buyer (caller must have sufficient STX)

**Side Effects:**
- Transfers STX from buyer to contract
- Creates escrow record
- Links asset to escrow

---

#### confirm-ip-transfer
```clarity
(confirm-ip-transfer (escrow-id uint))
```
Seller confirms IP rights have been transferred to buyer.

**Parameters:**
- `escrow-id`: ID of the escrow transaction

**Returns:** `(ok true)` on success

**Authorization:** Seller only

**Requirements:** Escrow must be in PENDING status

**Side Effects:**
- Updates IP asset owner to buyer
- Changes escrow status to IP_TRANSFERRED

---

#### release-funds
```clarity
(release-funds (escrow-id uint))
```
Buyer confirms receipt of IP rights and releases payment to seller.

**Parameters:**
- `escrow-id`: ID of the escrow transaction

**Returns:** `(ok true)` on success

**Authorization:** Buyer only

**Requirements:** Escrow must be in IP_TRANSFERRED status

**Side Effects:**
- Transfers STX from contract to seller
- Changes escrow status to COMPLETED
- Deactivates user escrows

---

#### dispute-escrow
```clarity
(dispute-escrow (escrow-id uint))
```
Buyer raises a dispute about the transaction.

**Parameters:**
- `escrow-id`: ID of the escrow transaction

**Returns:** `(ok true)` on success

**Authorization:** Buyer only

**Requirements:** Escrow must be in PENDING or IP_TRANSFERRED status

**Side Effects:** Changes escrow status to DISPUTED

---

#### resolve-dispute
```clarity
(resolve-dispute (escrow-id uint) (release-to-seller bool))
```
Contract owner resolves a disputed transaction.

**Parameters:**
- `escrow-id`: ID of the escrow transaction
- `release-to-seller`: true to release funds to seller, false to refund buyer

**Returns:** `(ok true)` on success

**Authorization:** Contract owner only

**Requirements:** Escrow must be in DISPUTED status

**Side Effects:**
- Transfers STX to seller or buyer based on resolution
- Changes status to COMPLETED or CANCELLED
- Deactivates user escrows

---

#### cancel-escrow
```clarity
(cancel-escrow (escrow-id uint))
```
Cancels a pending escrow and refunds the buyer.

**Parameters:**
- `escrow-id`: ID of the escrow transaction

**Returns:** `(ok true)` on success

**Authorization:** Buyer only

**Requirements:** Escrow must be in PENDING status

**Side Effects:**
- Refunds STX to buyer
- Changes escrow status to CANCELLED
- Deactivates user escrows

---

### Read-Only Functions

#### get-ip-asset
```clarity
(get-ip-asset (asset-id uint))
```
Retrieves IP asset details.

**Returns:** `(ok (optional {...}))` with asset data or none

---

#### get-escrow
```clarity
(get-escrow (escrow-id uint))
```
Retrieves escrow transaction details.

**Returns:** `(ok (optional {...}))` with escrow data or none

---

#### get-asset-escrow
```clarity
(get-asset-escrow (asset-id uint))
```
Gets the escrow ID associated with an asset.

**Returns:** `(ok (optional {...}))` with escrow link or none

---

#### has-active-escrow
```clarity
(has-active-escrow (user principal) (escrow-id uint))
```
Checks if a user has an active escrow.

**Returns:** `bool` - true if active, false otherwise

---

#### get-next-escrow-id
```clarity
(get-next-escrow-id)
```
Gets the next available escrow ID.

**Returns:** `(ok uint)` with next ID

---

#### get-contract-owner
```clarity
(get-contract-owner)
```
Returns the contract owner's principal.

**Returns:** `(ok principal)` with owner address

## Deployment Guide

### Deploy to Testnet

1. Configure your testnet account in `settings/Testnet.toml`:
```toml
[accounts.deployer]
mnemonic = "your mnemonic phrase here"
```

2. Deploy the contract:
```bash
clarinet integrate
```

3. Verify deployment in [Stacks Explorer (Testnet)](https://explorer.stacks.co/?chain=testnet)

### Deploy to Mainnet

1. Review and audit the contract thoroughly

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy using Clarinet:
```bash
clarinet deploy --mainnet
```

4. Verify on [Stacks Explorer (Mainnet)](https://explorer.stacks.co/)

### Post-Deployment

After deployment, note your contract identifier:
```
<deployer-address>.<contract-name>
```

Example: `SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7.PatentAsset`

## Transaction Flow

```
1. Seller registers IP asset
   |
   v
2. Buyer creates escrow (deposits STX)
   |
   v
3. Seller confirms IP transfer
   |
   v
4. Buyer releases funds
   |
   v
5. Transaction complete

Alternative paths:
- Buyer can cancel at step 2 (pending only)
- Buyer can dispute at steps 2-3
- Contract owner resolves disputes
```

## Security Notes

### Best Practices

1. **Verify Asset Ownership**: Always verify the seller owns the IP asset before creating an escrow
2. **Validate Patent Numbers**: Confirm patent numbers are legitimate through official registries
3. **Document Transfers**: Maintain off-chain records of IP transfer documentation
4. **Amount Verification**: Double-check escrow amounts before creating transactions
5. **Dispute Evidence**: Gather evidence before initiating disputes

### Security Considerations

- **Contract Owner Powers**: The contract owner can resolve disputes. Choose a trusted deployer
- **Immutable Registration**: Once an asset is registered, its ID cannot be reused
- **Non-Reversible Releases**: Fund releases are final and cannot be reversed
- **STX Transfer Risks**: Ensure sufficient STX balance before creating escrows
- **Status Validation**: The contract enforces strict status transitions to prevent invalid operations

### Known Limitations

1. **Single Escrow Per Asset**: Each asset can only have one active escrow at a time
2. **No Partial Releases**: Funds must be released in full; partial releases are not supported
3. **Manual Dispute Resolution**: Disputes require manual intervention by contract owner
4. **No Time Locks**: No automatic timeout mechanisms for pending transactions
5. **Limited Metadata**: Asset descriptions are limited to 500 UTF-8 characters

### Audit Recommendations

Before production use, consider:
- Professional smart contract audit
- Extended testnet testing period
- Multi-signature owner account for dispute resolution
- Integration with off-chain legal frameworks
- Implementing time-lock mechanisms for automatic resolution

## Development

### Project Structure

```
PatentAsset/
├── PatentAsset_contract/
│   ├── contracts/
│   │   └── PatentAsset.clar      # Main contract
│   ├── tests/
│   │   └── PatentAsset.test.ts   # Contract tests
│   ├── settings/
│   │   ├── Testnet.toml          # Testnet configuration
│   │   └── Mainnet.toml          # Mainnet configuration
│   └── Clarinet.toml             # Project configuration
├── package.json
├── vitest.config.js
└── README.md
```

### Running the REPL

```bash
clarinet console
```

### Check Contract

```bash
clarinet check
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new features
4. Ensure all tests pass
5. Submit a pull request

## License

This project is provided as-is for educational and commercial purposes. Review the license file for complete terms.

## Support

For issues, questions, or contributions:
- Open an issue on the project repository
- Review existing documentation
- Check the Clarity language documentation at [docs.stacks.co](https://docs.stacks.co)

## Acknowledgments

Built with Clarity on the Stacks blockchain. Special thanks to the Stacks Foundation and the Clarity language developers.

---

**Disclaimer**: This smart contract is provided as-is. Users should conduct their own security audits and legal reviews before using in production. The contract owner has significant powers in dispute resolution.
