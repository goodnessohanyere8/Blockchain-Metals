# Digital Precious Metals Vault and Tokenization Platform

## Overview

The Digital Precious Metals Vault and Tokenization Platform is a comprehensive smart contract system built on the Stacks blockchain that enables the tokenization of physical precious metals. The platform provides secure vault management, multi-metal support, and regulatory compliance features, allowing for fractional ownership of gold, silver, platinum, and palladium backed by certified physical reserves stored in audited vaults worldwide.

## Features

### Core Functionality
- **Multi-Metal Support**: Supports tokenization of gold, silver, platinum, and palladium
- **Fractional Ownership**: Enables fractional ownership of precious metals through tokenization
- **Vault-Backed Tokens**: All tokens are backed by certified physical reserves
- **Secure Vault Management**: Comprehensive vault registry with audit trails
- **Regulatory Compliance**: Built-in compliance features and authorization controls

### Security Features
- **Role-Based Access Control**: Separate authorization levels for minters, auditors, and vault operators
- **Emergency Pause System**: Contract-wide pause functionality for emergency situations
- **Vault Access Permissions**: Granular access control for individual vaults
- **Audit Trail**: Complete transaction and audit history

### Token Operations
- **Minting**: Authorized minting of precious metal tokens
- **Burning**: Token destruction to reduce supply
- **Transfers**: Standard and delegated transfer operations
- **Allowances**: Spending authorization system for third-party transfers

## Supported Precious Metals

| Metal     | ID | Description |
|-----------|----| ----------- |
| Gold      | 1  | Primary precious metal with highest value density |
| Silver    | 2  | Industrial and investment precious metal |
| Platinum  | 3  | Rare precious metal with industrial applications |
| Palladium | 4  | Precious metal primarily used in automotive industry |

## Contract Architecture

### State Variables
- `system-pause-status`: Global system pause state
- `registered-metals-counter`: Counter for registered metal types
- `vault-operation-fee-rate`: Fee percentage for vault operations (default: 2.5%)

### Data Maps
- `precious-metal-registry`: Core metal type information and metadata
- `user-token-balances`: User token balances across all metal types
- `token-spending-allowances`: Delegated spending permissions
- `physical-vault-registry`: Physical vault storage and certification data
- `authorized-token-minters`: Minting authorization registry
- `certified-vault-auditors`: Audit authorization registry
- `vault-access-permissions`: Granular vault access control

### Error Codes

#### Access Control (100-199)
- `ERR-OWNER-ONLY` (100): Operation requires contract owner privileges
- `ERR-UNAUTHORIZED-ACCESS` (101): Insufficient access permissions
- `ERR-MINTER-PERMISSION-REQUIRED` (102): Minting authorization required
- `ERR-AUDITOR-PERMISSION-REQUIRED` (103): Auditing authorization required
- `ERR-VAULT-ACCESS-DENIED` (104): Vault access permission denied

#### Balance and Transfer Operations (200-299)
- `ERR-INSUFFICIENT-TOKEN-BALANCE` (200): Insufficient token balance
- `ERR-INSUFFICIENT-VAULT-RESERVES` (201): Insufficient physical vault reserves
- `ERR-TRANSFER-TO-SELF-PROHIBITED` (202): Self-transfers not allowed
- `ERR-TRANSFER-OPERATION-FAILED` (203): Transfer operation failed
- `ERR-ALLOWANCE-EXCEEDED` (204): Spending allowance exceeded

#### Validation and Input (300-399)
- `ERR-INVALID-AMOUNT-SPECIFIED` (300): Invalid amount value
- `ERR-INVALID-RECIPIENT-ADDRESS` (301): Invalid recipient address
- `ERR-INVALID-PRINCIPAL-ADDRESS` (302): Invalid principal address
- `ERR-INVALID-STRING-INPUT` (303): Invalid string input
- `ERR-INVALID-BUFFER-LENGTH` (304): Invalid buffer length
- `ERR-INVALID-PRICE-VALUE` (305): Invalid price value
- `ERR-INVALID-VAULT-IDENTIFIER` (306): Invalid vault identifier

#### Resource Management (400-499)
- `ERR-METAL-TYPE-NOT-FOUND` (400): Metal type not found in registry
- `ERR-VAULT-NOT-FOUND` (401): Vault not found in registry
- `ERR-RESOURCE-ALREADY-EXISTS` (402): Resource already exists
- `ERR-METAL-TYPE-SUSPENDED` (403): Metal type trading suspended
- `ERR-VAULT-INACTIVE-STATUS` (404): Vault is inactive
- `ERR-CONTRACT-PAUSED-STATE` (405): Contract is paused

## Read-Only Functions

### Metal Type Information
- `get-metal-type-details(metal-identifier)`: Retrieve complete metal type information
- `get-total-circulating-supply(metal-identifier)`: Get total supply for metal type
- `get-registered-metals-count()`: Get count of registered metal types

### User Balance and Allowance Queries
- `get-user-token-balance(metal-identifier, account-holder)`: Query user's token balance
- `get-spending-allowance(metal-identifier, token-owner, authorized-spender)`: Check spending allowance

### Vault Information
- `get-vault-storage-details(vault-identifier)`: Retrieve comprehensive vault information
- `user-has-vault-access(user-address, vault-identifier)`: Check vault access permissions

### System Status
- `is-system-paused()`: Check system operational status
- `has-minting-authorization(user-address)`: Verify minting authorization
- `has-auditing-authorization(user-address)`: Verify auditing authorization
- `get-vault-fee-percentage()`: Get current vault operation fee
- `calculate-token-minting-fee(token-amount)`: Calculate minting fee for given amount

## Public Functions

### System Administration

#### Emergency Controls
```clarity
(activate-emergency-pause)
(deactivate-emergency-pause)
```

#### Configuration Management
```clarity
(configure-vault-fee-rate new-fee-percentage)
```

#### Authorization Management
```clarity
(authorize-token-minter minter-address)
(revoke-token-minter-authorization minter-address)
(authorize-vault-auditor auditor-address)
(revoke-vault-auditor-authorization auditor-address)
```

### Precious Metal Type Management

#### Metal Registration
```clarity
(register-precious-metal-type display-name trading-symbol metal-category purity-percentage decimal-precision initial-price-per-gram)
```

#### Metal Management
```clarity
(update-metal-market-price metal-identifier new-price-per-gram)
(suspend-metal-trading metal-identifier)
(resume-metal-trading metal-identifier)
```

### Physical Vault Management

#### Vault Registration
```clarity
(register-physical-vault vault-identifier stored-metal-type physical-weight-reserves storage-facility-location custodian-organization authenticity-certificate-hash)
```

#### Vault Operations
```clarity
(record-vault-audit-completion vault-identifier)
(grant-user-vault-access user-address vault-identifier)
(revoke-user-vault-access user-address vault-identifier)
```

### Token Operations

#### Minting and Burning
```clarity
(mint-precious-metal-tokens metal-identifier token-amount recipient-address)
(burn-precious-metal-tokens metal-identifier token-amount)
(mint-vault-backed-tokens vault-identifier token-amount recipient-address)
```

#### Transfer Operations
```clarity
(transfer-precious-metal-tokens metal-identifier token-amount recipient-address)
(approve-token-spending metal-identifier authorized-spender allowance-amount)
(transfer-tokens-from-allowance metal-identifier token-owner recipient-address token-amount)
```

## Configuration Limits

| Parameter | Value | Description |
|-----------|-------|-------------|
| Maximum Fee Percentage | 10% | Maximum allowable vault operation fee |
| Minimum Purity Threshold | 50% | Minimum metal purity requirement |
| Maximum Purity Limit | 100% | Maximum metal purity limit |
| Maximum Decimal Places | 8 | Maximum decimal precision for tokens |
| Maximum String Length | 100 | Maximum length for string inputs |
| Certificate Hash Length | 32 bytes | Required length for certificate hashes |

## Usage Examples

### Registering a New Metal Type
```clarity
(register-precious-metal-type 
  "Fine Gold" 
  "FGLD" 
  u1 
  u9999 
  u8 
  u50000000)
```

### Minting Tokens
```clarity
(mint-precious-metal-tokens u1 u1000000 'SP1ABCDEFGHIJKLMNOPQRSTUVWXYZ123456789)
```

### Transferring Tokens
```clarity
(transfer-precious-metal-tokens u1 u500000 'SP1RECIPIENT-ADDRESS)
```

### Registering a Vault
```clarity
(register-physical-vault 
  u1 
  u1 
  u1000000 
  "London Vault Facility" 
  "ABC Precious Metals Ltd" 
  0x1234567890abcdef1234567890abcdef12345678)
```

## Security Considerations

### Access Control
- Only the contract owner can perform administrative functions
- Minting requires specific authorization from the contract owner
- Vault auditing requires certified auditor status
- Vault access is controlled on a per-vault, per-user basis

### Operational Security
- Emergency pause functionality can halt all operations
- All operations are logged with detailed event information
- Physical reserves must back all vault-backed token minting
- Transfer restrictions prevent self-transfers and ensure valid recipients

### Validation
- Comprehensive input validation for all parameters
- Metal type existence checks before operations
- Balance sufficiency checks before transfers
- Vault operational status verification

## Events and Logging

The contract emits detailed events for all major operations:
- System pause/resume events
- Authorization changes
- Metal type registration and updates
- Vault registration and audit completions
- Token minting, burning, and transfer operations
- Vault access permission changes

## Contract Initialization

Upon deployment, the contract automatically:
- Sets the deployer as an authorized token minter
- Sets the deployer as a certified vault auditor
- Initializes the system in an unpaused state
- Sets the default vault operation fee to 2.5%