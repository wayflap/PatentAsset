# PatentAsset Smart Contract

## Overview
A comprehensive escrow system for tokenized intellectual property (IP) transactions on the Stacks blockchain. This contract securely links the transfer of IP rights to the release of funds held in escrow.

## Features

### 1. IP Asset Registration
- Register intellectual property with metadata (name, patent number, description)
- Track ownership of IP assets on-chain
- Timestamped registration using block height

### 2. Escrow Management
- **Create Escrow**: Buyer deposits STX tokens into contract-held escrow
- **Confirm Transfer**: Seller transfers IP ownership to buyer
- **Release Funds**: Buyer confirms receipt and releases funds to seller
- **Cancel Escrow**: Buyer can cancel during pending status for refund
- **Dispute Resolution**: Contract owner can resolve disputes and allocate funds

### 3. Status Tracking
- `PENDING (0)`: Escrow created, awaiting IP transfer
- `IP_TRANSFERRED (1)`: Seller has transferred IP ownership
- `COMPLETED (2)`: Funds released, transaction complete
- `DISPUTED (3)`: Buyer has raised a dispute
- `CANCELLED (4)`: Escrow cancelled or dispute resolved with refund

## Key Functions

### Public Functions

#### `register-ip-asset`
Register a new IP asset with metadata.
- Parameters: `asset-id`, `name`, `patent-number`, `description`
- Returns: `(ok bool)`

#### `create-escrow`
Create an escrow transaction for IP transfer.
- Parameters: `asset-id`, `seller`, `amount`
- Transfers STX from buyer to contract
- Returns: `(ok escrow-id)`

#### `confirm-ip-transfer`
Seller confirms IP ownership transfer to buyer.
- Parameters: `escrow-id`
- Only callable by seller
- Updates IP asset owner
- Returns: `(ok true)`

#### `release-funds`
Buyer confirms receipt and releases escrowed funds to seller.
- Parameters: `escrow-id`
- Only callable by buyer
- Transfers STX from contract to seller
- Returns: `(ok true)`

#### `dispute-escrow`
Buyer raises a dispute on the transaction.
- Parameters: `escrow-id`
- Only callable by buyer
- Returns: `(ok true)`

#### `resolve-dispute`
Contract owner resolves disputes.
- Parameters: `escrow-id`, `release-to-seller` (bool)
- Only callable by contract owner
- Allocates funds to seller or refunds buyer
- Returns: `(ok true)`

#### `cancel-escrow`
Cancel pending escrow and refund buyer.
- Parameters: `escrow-id`
- Only callable by buyer in PENDING status
- Returns: `(ok true)`

### Read-Only Functions

- `get-ip-asset`: Get IP asset details
- `get-escrow`: Get escrow transaction details
- `get-asset-escrow`: Get escrow ID linked to an asset
- `has-active-escrow`: Check if user has an active escrow
- `get-next-escrow-id`: Get the next available escrow ID
- `get-contract-owner`: Get the contract owner principal

## Security Features

1. **Authorization Checks**: Functions verify caller identity (buyer/seller/owner)
2. **Status Validation**: Operations restricted based on escrow status
3. **Ownership Verification**: Seller must own IP asset to create escrow
4. **Amount Validation**: Escrow amounts must be greater than zero
5. **Atomic Operations**: Fund transfers and state updates are atomic

## Transaction Flow

1. **Seller** registers IP asset using `register-ip-asset`
2. **Buyer** creates escrow with `create-escrow` (STX deposited to contract)
3. **Seller** confirms IP transfer with `confirm-ip-transfer` (ownership changes)
4. **Buyer** releases funds with `release-funds` (STX sent to seller)
5. Escrow marked as completed

### Alternative Flow (Dispute)
3. **Buyer** disputes with `dispute-escrow`
4. **Contract Owner** resolves with `resolve-dispute`
5. Funds allocated based on resolution decision

## Error Codes

- `u100`: Not authorized
- `u101`: Escrow not found
- `u102`: Asset already exists
- `u103`: Invalid status for operation
- `u104`: Insufficient funds
- `u105`: Transfer failed
- `u106`: Not buyer
- `u107`: Not seller
- `u108`: Invalid amount

## Compilation Status

✅ Contract compiles successfully with Clarinet
✅ No syntax errors
⚠️  18 warnings (standard unchecked data warnings - expected behavior)

## Usage Example

```clarity
;; 1. Seller registers their patent
(contract-call? .PatentAsset register-ip-asset 
  u1 
  "AI Algorithm Patent" 
  "US1234567" 
  u"Advanced machine learning algorithm for data processing")

;; 2. Buyer creates escrow for 1000 STX
(contract-call? .PatentAsset create-escrow 
  u1 
  'ST1SELLER... 
  u1000000000)

;; 3. Seller confirms IP transfer
(contract-call? .PatentAsset confirm-ip-transfer u1)

;; 4. Buyer releases funds
(contract-call? .PatentAsset release-funds u1)
```

## Notes

- Uses Clarity 3 syntax
- Compatible with Stacks blockchain
- Timestamp uses `stacks-block-height`
- Contract owner set at deployment time
