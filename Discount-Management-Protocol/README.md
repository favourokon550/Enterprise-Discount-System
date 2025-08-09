# Enterprise Digital Discount System Smart Contract

A comprehensive blockchain-based digital discount management platform designed for enterprise marketing campaigns. This system enables businesses to create, distribute, and manage promotional discount codes with sophisticated features on the Stacks blockchain.

## Features

### Core Capabilities
- **Multi-tier discount strategies** - Support for both percentage-based and fixed-amount discounts
- **Time-bound promotional campaigns** - Blockchain-precise campaign scheduling with start/end blocks
- **Granular access control** - Fine-grained user permissions and authorization management
- **Usage analytics & tracking** - Comprehensive redemption analytics and customer engagement metrics
- **Configurable purchase requirements** - Set minimum purchase thresholds for targeted promotions
- **Complete audit trails** - Immutable logging for compliance and regulatory requirements
- **Real-time monitoring** - Dynamic campaign adjustment and monitoring capabilities
- **Secure & transparent** - Blockchain-based immutable discount lifecycle management

## Installation

Deploy this contract to the Stacks blockchain using Clarinet or similar deployment tools.

```bash
# Using Clarinet
clarinet deploy --network testnet
```

## Contract Overview

### Constants & Configuration

```clarity
;; Discount Types
percentage-based-discount: u0
fixed-amount-discount: u1

;; Usage Limits
unlimited-redemptions: u0
maximum-percentage-value: u100

;; Processing Limits
discount-processing-batch-limit: u200
```

### Key Data Structures

- **discount-code-registry** - Primary storage for discount configurations
- **customer-discount-usage-history** - Tracks individual customer redemption patterns
- **discount-code-access-permissions** - Manages user-specific access controls
- **administrative-operations-log** - Complete audit trail for compliance

## Core Functions

### Administrative Functions

#### `create-new-discount-campaign`
Creates a new discount campaign with comprehensive configuration options.

```clarity
(create-new-discount-campaign 
    discount-code-string 
    discount-type-method 
    discount-amount-value 
    campaign-duration-in-blocks 
    maximum-usage-limit 
    minimum-purchase-threshold)
```

**Parameters:**
- `discount-code-string` - Unique identifier (max 32 characters)
- `discount-type-method` - Type: 0 (percentage) or 1 (fixed amount)
- `discount-amount-value` - Discount value (percentage 1-100 or fixed amount)
- `campaign-duration-in-blocks` - Campaign duration in blockchain blocks
- `maximum-usage-limit` - Total usage limit (0 = unlimited)
- `minimum-purchase-threshold` - Minimum purchase requirement

#### `configure-user-access-permissions`
Manages customer-specific access permissions for discount codes.

```clarity
(configure-user-access-permissions 
    discount-code-string 
    target-customer-wallet 
    grant-access-permission)
```

#### `deactivate-discount-campaign` / `reactivate-discount-campaign`
Temporarily disable or re-enable discount campaigns.

#### `extend-campaign-duration`
Extend campaign duration by additional blocks.

#### `update-minimum-purchase-requirement`
Modify minimum purchase thresholds for existing campaigns.

#### `transfer-platform-administration`
Transfer administrative privileges to a new wallet.

### Customer Functions

#### `redeem-discount-code`
Primary function for customers to redeem discount codes.

```clarity
(redeem-discount-code discount-code-string customer-purchase-amount)
```

**Returns:** Calculated discount amount or error

**Validation includes:**
- Code existence and activation status
- Campaign expiration check
- Usage limit verification
- Minimum purchase requirement
- User access permissions

## Analytics & Reporting

### `get-comprehensive-campaign-analytics`
Retrieve detailed analytics for any discount campaign:

```clarity
{
  discount-code-identifier: string,
  discount-calculation-method: uint,
  current-redemption-count: uint,
  usage-completion-percentage: uint,
  remaining-blocks-until-expiration: uint,
  // ... additional metrics
}
```

### `check-customer-redemption-eligibility`
Validate customer eligibility before redemption attempt.

### `calculate-discount-amount-preview`
Preview discount calculations without executing redemption.

### `get-platform-comprehensive-overview`
Platform-wide statistics and metrics.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-UNAUTHORIZED-ACCESS | Administrative access required |
| u101 | ERR-DISCOUNT-CODE-NOT-FOUND | Invalid discount code |
| u102 | ERR-PROMOTIONAL-CAMPAIGN-EXPIRED | Campaign has expired |
| u103 | ERR-USAGE-QUOTA-EXCEEDED | Usage limit reached |
| u104 | ERR-INVALID-INPUT-PARAMETERS | Invalid function parameters |
| u105 | ERR-DUPLICATE-DISCOUNT-CODE | Code already exists |
| u106 | ERR-ACCESS-PERMISSION-DENIED | Customer access denied |
| u107 | ERR-DISCOUNT-CODE-DEACTIVATED | Code temporarily disabled |
| u108 | ERR-MINIMUM-PURCHASE-THRESHOLD-NOT-MET | Purchase below minimum |

## Usage Examples

### Creating a Percentage Discount Campaign

```clarity
;; 20% discount, valid for 1000 blocks, unlimited usage, $50 minimum purchase
(create-new-discount-campaign 
    "SAVE20PERCENT" 
    u0 
    u20 
    u1000 
    u0 
    u5000)  ;; $50.00 in micro-units
```

### Creating a Fixed Amount Discount

```clarity
;; $10 fixed discount, 500 blocks duration, 100 usage limit, $25 minimum
(create-new-discount-campaign 
    "TEN-DOLLARS-OFF" 
    u1 
    u1000  ;; $10.00 in micro-units
    u500 
    u100 
    u2500)  ;; $25.00 in micro-units
```

### Redeeming a Discount

```clarity
;; Customer redeems discount for $75 purchase
(redeem-discount-code "SAVE20PERCENT" u7500)
;; Returns: (ok u1500)  ;; $15.00 discount
```

## Security Features

### Access Control
- **Administrative privileges** - Only platform admin can create/modify campaigns
- **User permissions** - Granular access control per customer per code
- **Input validation** - Comprehensive parameter validation on all functions

### Audit Trail
- **Complete logging** - All administrative operations logged with block height
- **Immutable records** - Blockchain-based audit trail
- **Compliance ready** - Detailed operation tracking for regulatory requirements

### Anti-Abuse Measures
- **Usage limits** - Configurable per-campaign usage caps
- **Time boundaries** - Strict campaign duration enforcement
- **Purchase minimums** - Prevent abuse with minimum purchase requirements

## Best Practices

### Campaign Design
1. **Set appropriate durations** - Consider block time (~10 minutes on Stacks)
2. **Configure usage limits** - Prevent budget overruns with reasonable caps
3. **Minimum purchases** - Use thresholds to ensure profitability
4. **Access permissions** - Implement targeted customer access for exclusive offers

### Security Recommendations
1. **Admin key security** - Secure the administrative wallet private key
2. **Regular monitoring** - Check campaign performance and usage patterns
3. **Audit compliance** - Regularly review administrative operation logs
4. **Testing** - Thoroughly test discount calculations before launch

### Operational Guidelines
1. **Block time planning** - Account for ~10-minute block times in campaign duration
2. **Gas optimization** - Batch operations where possible
3. **Error handling** - Implement proper error checking in client applications
4. **User experience** - Provide clear redemption status feedback to customers