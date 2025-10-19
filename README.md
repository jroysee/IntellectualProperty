# IntellectualProperty

A multi-signature wallet smart contract for managing intellectual property licensing on the Stacks blockchain. This contract enables secure IP licensing agreements requiring both licensor and licensee approval before execution.

## Overview

IntellectualProperty is a Clarity smart contract that facilitates the creation, approval, and management of intellectual property licenses. It implements a multi-signature approval mechanism where both the licensor (IP owner) and licensee must approve license terms before the agreement can be executed. The contract handles license fees, royalty payments, expiration tracking, and license lifecycle management.

## Features

- **Multi-Signature Approval**: Requires both licensor and licensee approval before license execution
- **License Creation**: Licensors can create new IP license agreements with customizable terms
- **Approval Management**: Both parties can approve or revoke their approval before execution
- **License Execution**: Automatic transfer of license fees upon successful execution
- **Royalty Payments**: Support for ongoing royalty payments from licensee to licensor
- **Expiration Tracking**: Block-height-based license expiration management
- **License Extension**: Licensors can extend active licenses
- **License Deactivation**: Licensors can deactivate licenses at any time
- **User License Tracking**: Track all licenses associated with each user
- **Payment History**: Complete payment tracking including total paid and last payment block

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Contract Version**: 1.0.0
- **Max Licenses per User**: 100
- **Royalty Percentage Range**: 0-100%
- **IP Description Length**: Up to 256 ASCII characters

### Data Structures

**License Structure**:
- `licensor`: Principal address of the IP owner
- `licensee`: Principal address of the license holder
- `ip-description`: Text description of the intellectual property (max 256 characters)
- `license-fee`: Initial fee in microSTX
- `royalty-percentage`: Ongoing royalty percentage (0-100)
- `expiration-block`: Block height when license expires
- `licensor-approved`: Approval status from licensor
- `licensee-approved`: Approval status from licensee
- `executed`: Whether the license has been executed
- `active`: Whether the license is currently active

**Payment Information**:
- `total-paid`: Total amount paid including fees and royalties
- `last-payment-block`: Block height of the most recent payment

### Error Codes

- `u100`: Owner only operation
- `u101`: License not found
- `u102`: Already approved
- `u103`: Not authorized
- `u104`: Already executed
- `u105`: Insufficient approvals
- `u106`: License expired
- `u107`: Invalid amount
- `u108`: Transfer failed

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment and testing

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd IntellectualProperty
```

2. Navigate to the contract directory:
```bash
cd IntellectualProperty_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify installation:
```bash
clarinet check
```

## Usage Examples

### Creating a License

```clarity
;; Licensor creates a new license agreement
(contract-call? .IntellectualProperty create-license
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; licensee address
    "Patent for AI Algorithm XYZ"                   ;; IP description
    u1000000                                         ;; license fee (1 STX)
    u10                                              ;; 10% royalty
    u52560                                           ;; ~1 year duration
)
```

### Approving a License

```clarity
;; Licensee approves the license (licensor auto-approves on creation)
(contract-call? .IntellectualProperty approve-license u0)
```

### Executing a License

```clarity
;; Execute license after both parties approve (transfers fee to licensor)
(contract-call? .IntellectualProperty execute-license u0)
```

### Paying Royalties

```clarity
;; Licensee makes a royalty payment
(contract-call? .IntellectualProperty pay-royalty u0 u500000)  ;; 0.5 STX
```

### Extending a License

```clarity
;; Licensor extends the license duration
(contract-call? .IntellectualProperty extend-license u0 u26280)  ;; ~6 months
```

### Revoking Approval

```clarity
;; Either party can revoke approval before execution
(contract-call? .IntellectualProperty revoke-approval u0)
```

### Deactivating a License

```clarity
;; Licensor deactivates an active license
(contract-call? .IntellectualProperty deactivate-license u0)
```

## Contract Functions Documentation

### Read-Only Functions

#### `get-license`
```clarity
(get-license (license-id uint))
```
Returns the complete license information for a given license ID.

**Parameters**:
- `license-id`: The unique identifier of the license

**Returns**: `(optional license-data)`

#### `get-license-payment-info`
```clarity
(get-license-payment-info (license-id uint))
```
Returns payment information for a specific license.

**Parameters**:
- `license-id`: The unique identifier of the license

**Returns**: `(optional payment-info)`

#### `get-user-licenses`
```clarity
(get-user-licenses (user principal))
```
Returns a list of all license IDs associated with a user (as licensor or licensee).

**Parameters**:
- `user`: The principal address of the user

**Returns**: `(list 100 uint)`

#### `get-license-nonce`
```clarity
(get-license-nonce)
```
Returns the current license nonce (next license ID to be created).

**Returns**: `uint`

#### `is-license-approved`
```clarity
(is-license-approved (license-id uint))
```
Checks if both parties have approved the license.

**Parameters**:
- `license-id`: The unique identifier of the license

**Returns**: `bool`

#### `is-license-active`
```clarity
(is-license-active (license-id uint))
```
Checks if a license is active and not expired.

**Parameters**:
- `license-id`: The unique identifier of the license

**Returns**: `bool`

### Public Functions

#### `create-license`
```clarity
(create-license (licensee principal) (ip-description (string-ascii 256))
                (license-fee uint) (royalty-percentage uint) (duration-blocks uint))
```
Creates a new IP license agreement. The creator (licensor) automatically approves the license.

**Parameters**:
- `licensee`: Principal address of the license recipient
- `ip-description`: Description of the intellectual property (max 256 ASCII chars)
- `license-fee`: Initial license fee in microSTX (must be > 0)
- `royalty-percentage`: Royalty percentage (0-100)
- `duration-blocks`: License duration in blocks

**Returns**: `(response uint uint)` - License ID on success

**Requirements**:
- License fee must be greater than 0
- Royalty percentage must be between 0 and 100

#### `approve-license`
```clarity
(approve-license (license-id uint))
```
Approves a license. Can be called by licensor or licensee.

**Parameters**:
- `license-id`: The unique identifier of the license

**Returns**: `(response bool uint)`

**Requirements**:
- Caller must be licensor or licensee
- License must not be already executed
- Caller must not have already approved

#### `revoke-approval`
```clarity
(revoke-approval (license-id uint))
```
Revokes approval for a license. Automatically deactivates the license.

**Parameters**:
- `license-id`: The unique identifier of the license

**Returns**: `(response bool uint)`

**Requirements**:
- Caller must be licensor or licensee
- License must not be executed

#### `execute-license`
```clarity
(execute-license (license-id uint))
```
Executes an approved license, transferring the license fee from licensee to licensor.

**Parameters**:
- `license-id`: The unique identifier of the license

**Returns**: `(response bool uint)`

**Requirements**:
- Both parties must have approved
- License must not be already executed
- License must not be expired
- Caller must have sufficient STX for the license fee

#### `pay-royalty`
```clarity
(pay-royalty (license-id uint) (amount uint))
```
Makes a royalty payment from licensee to licensor.

**Parameters**:
- `license-id`: The unique identifier of the license
- `amount`: Payment amount in microSTX (must be > 0)

**Returns**: `(response bool uint)`

**Requirements**:
- License must be active and executed
- License must not be expired
- Amount must be greater than 0
- Caller must have sufficient STX

#### `deactivate-license`
```clarity
(deactivate-license (license-id uint))
```
Deactivates an active license. Only callable by licensor.

**Parameters**:
- `license-id`: The unique identifier of the license

**Returns**: `(response bool uint)`

**Requirements**:
- Caller must be the licensor

#### `extend-license`
```clarity
(extend-license (license-id uint) (additional-blocks uint))
```
Extends the expiration of an active license. Only callable by licensor.

**Parameters**:
- `license-id`: The unique identifier of the license
- `additional-blocks`: Number of blocks to add to expiration

**Returns**: `(response bool uint)`

**Requirements**:
- Caller must be the licensor
- License must be active

## Deployment Guide

### Local Deployment (Clarinet)

1. Start the Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .IntellectualProperty get-license-nonce)
```

### Testnet Deployment

1. Configure your testnet wallet in `settings/Devnet.toml`

2. Generate a deployment plan:
```bash
clarinet deployment generate --testnet
```

3. Deploy to testnet:
```bash
clarinet deployment apply --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Generate mainnet deployment plan:
```bash
clarinet deployment generate --mainnet
```

3. Review the deployment plan carefully

4. Deploy to mainnet:
```bash
clarinet deployment apply --mainnet
```

5. Verify contract deployment on Stacks Explorer

## Testing

Run the test suite:
```bash
npm test
```

Run specific test files:
```bash
npm test -- tests/IntellectualProperty_test.ts
```

## Security Notes

### Best Practices

1. **Multi-Signature Protection**: The contract requires explicit approval from both licensor and licensee, preventing unilateral execution of license agreements.

2. **Expiration Checks**: Always verify license expiration before making royalty payments or performing license-related operations.

3. **Amount Validation**: The contract validates all monetary amounts to ensure they are greater than zero and within acceptable ranges.

4. **Authorization Checks**: All sensitive operations verify that the caller has the necessary permissions.

5. **Execution Prevention**: Once a license is executed, approvals cannot be changed, protecting the integrity of the agreement.

### Known Considerations

1. **Gas Costs**: License execution and royalty payments involve STX transfers which consume transaction fees. Ensure sufficient balance for both license fees and transaction costs.

2. **Block Height Dependencies**: License expiration is based on block height. Consider block time variability when setting durations (average ~10 minutes per block on Stacks).

3. **Irreversible Execution**: Once a license is executed, it cannot be un-executed. Ensure all terms are correct before approval.

4. **License Limit**: Each user can be associated with a maximum of 100 licenses. This includes both licenses they created and licenses they received.

5. **No Automatic Renewals**: Licenses do not automatically renew. The licensor must explicitly extend the license duration before expiration.

6. **Deactivation Rights**: The licensor has unilateral rights to deactivate a license at any time, which may impact the licensee's usage rights.

### Audit Recommendations

Before production deployment, consider:
- Independent security audit by Clarity smart contract experts
- Comprehensive testing of all edge cases
- Verification of economic parameters (fees, royalties)
- Legal review of license terms and conditions
- Monitoring and logging implementation for production environment

## License

This project is licensed under the terms specified in the LICENSE file.

## Support

For issues, questions, or contributions, please refer to the project repository.

## Version History

- **1.0.0**: Initial release with core licensing functionality
  - Multi-signature approval mechanism
  - License creation and execution
  - Royalty payment system
  - License lifecycle management
