# Decentralized Supply Chain Inventory Management System

A blockchain-based smart contract for managing supply chain inventory with complete audit trails, role-based access control, and automated reorder alerts.

## Overview

This Clarity smart contract provides a comprehensive solution for tracking products, managing suppliers, and maintaining immutable records of all inventory movements. Built for the Stacks blockchain, it ensures transparency and accountability across supply chain operations.

## Key Features

- Role-based access control with admin and manager permissions
- Comprehensive product and supplier management
- Real-time inventory tracking with stock level monitoring
- Automated reorder point alerts
- Immutable transaction logging for complete audit trails
- Batch operations for efficient bulk updates
- Stock transfer capabilities between products
- Emergency inventory override functions

## Architecture

### Data Structures

**Inventory Items**
- Product ID (unique identifier)
- Product name and description
- Current stock levels
- Minimum stock thresholds
- Unit pricing
- Associated supplier
- Creation and modification timestamps

**Supplier Records**
- Supplier ID (unique identifier)
- Company name and contact information
- Active/inactive status
- Registration timestamp

**Transaction Logs**
- Transaction ID (unique identifier)
- Affected product
- Operation type (in/out/adjust)
- Quantity changed
- Block height and executing principal

### Access Control

The system implements a two-tier permission model:

1. **Admin** - Full system control including manager authorization and emergency overrides
2. **Managers** - Authorized to perform standard inventory operations

## Core Functions

### Supplier Management

**create-supplier**
```clarity
(create-supplier (name (string-ascii 100)) (contact (string-ascii 100)))
```
Creates a new supplier entry in the system.

**update-supplier**
```clarity
(update-supplier (supplier-id uint) (name (string-ascii 100)) 
                 (contact (string-ascii 100)) (is-active bool))
```
Updates existing supplier information including active status.

**get-supplier-info**
```clarity
(get-supplier-info (supplier-id uint))
```
Retrieves complete supplier details by ID.

### Product Management

**create-product**
```clarity
(create-product (name (string-ascii 50)) (description (string-ascii 200))
                (initial-quantity uint) (reorder-point uint)
                (unit-price uint) (supplier-id uint))
```
Adds a new product to inventory with initial stock and pricing.

**update-product-metadata**
```clarity
(update-product-metadata (product-id uint) (name (string-ascii 50))
                         (description (string-ascii 200))
                         (reorder-point uint) (unit-price uint))
```
Updates product information without modifying stock levels.

**get-product-info**
```clarity
(get-product-info (product-id uint))
```
Fetches complete product information including current stock.

### Inventory Operations

**add-stock**
```clarity
(add-stock (product-id uint) (quantity-to-add uint))
```
Increases inventory levels when receiving stock.

**remove-stock**
```clarity
(remove-stock (product-id uint) (quantity-to-remove uint))
```
Decreases inventory for sales or consumption.

**transfer-stock**
```clarity
(transfer-stock (from-product-id uint) (to-product-id uint) 
                (transfer-quantity uint))
```
Moves inventory between two different products.

**override-stock-quantity**
```clarity
(override-stock-quantity (product-id uint) (new-stock-level uint))
```
Emergency function for admin to set exact stock levels.

### Access Management

**add-inventory-manager**
```clarity
(add-inventory-manager (manager-principal principal))
```
Grants inventory management permissions to a user.

**remove-inventory-manager**
```clarity
(remove-inventory-manager (manager-principal principal))
```
Revokes inventory management permissions.

**check-manager-status**
```clarity
(check-manager-status (manager-principal principal))
```
Verifies if a principal has management permissions.

### Reporting and Analytics

**needs-reorder**
```clarity
(needs-reorder (product-id uint))
```
Checks if product stock is below reorder threshold.

**get-stock-level**
```clarity
(get-stock-level (product-id uint))
```
Returns current stock quantity for a product.

**get-total-product-value**
```clarity
(get-total-product-value (product-id uint))
```
Calculates total inventory value (stock × unit price).

**get-transaction-log**
```clarity
(get-transaction-log (log-id uint))
```
Retrieves historical transaction details.

### Batch Operations

**batch-update-reorder-points**
```clarity
(batch-update-reorder-points (updates (list 10 {...})))
```
Updates reorder thresholds for multiple products simultaneously.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-UNAUTHORIZED-ACCESS | Caller lacks required permissions |
| u101 | ERR-RESOURCE-NOT-FOUND | Product does not exist |
| u102 | ERR-INSUFFICIENT-INVENTORY | Not enough stock for operation |
| u103 | ERR-INVALID-QUANTITY-VALUE | Quantity value is invalid |
| u104 | ERR-DUPLICATE-ITEM-EXISTS | Item already exists |
| u105 | ERR-SUPPLIER-DOES-NOT-EXIST | Supplier not found |
| u106 | ERR-INVALID-PRICE-VALUE | Price must be positive |
| u107 | ERR-INVALID-THRESHOLD-VALUE | Invalid reorder threshold |
| u108 | ERR-INVALID-NAME-FORMAT | Name format validation failed |
| u109 | ERR-INVALID-DESCRIPTION-FORMAT | Description format invalid |
| u110 | ERR-IDENTICAL-ITEM-TRANSFER | Cannot transfer to same product |
| u111 | ERR-INVALID-PRINCIPAL-ADDRESS | Invalid principal address |

## Validation Rules

**Product Names**: 1-50 ASCII characters
**Product Descriptions**: 1-200 ASCII characters
**Supplier Names**: 1-100 ASCII characters
**Supplier Contacts**: 1-100 ASCII characters
**Quantities**: Must be non-negative (>= 0)
**Prices**: Must be positive (> 0)
**Principals**: Cannot be burn address

## Usage Examples

### Setting Up the System

1. Deploy the contract (deployer becomes admin)
2. Add inventory managers
3. Create supplier records
4. Add products to inventory

### Daily Operations

1. Receive stock: Use `add-stock` when shipments arrive
2. Process sales: Use `remove-stock` for outgoing inventory
3. Monitor levels: Check `needs-reorder` for restocking alerts
4. Transfer stock: Use `transfer-stock` for internal movements

### Audit and Compliance

All inventory movements are automatically logged with:
- Transaction ID
- Product affected
- Operation type
- Quantity changed
- Block height
- Executing principal

Access logs via `get-transaction-log` for complete audit trails.

## Security Considerations

- Only admin can add/remove managers and perform emergency overrides
- All stock operations require manager or admin permissions
- Burn address validation prevents invalid principal assignments
- Immutable transaction logs ensure audit trail integrity
- Stock transfers validated to prevent same-product operations