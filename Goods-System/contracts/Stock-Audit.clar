;; Decentralized Supply Chain Inventory Management System Contract
;; A comprehensive blockchain-based solution for tracking products, managing suppliers,
;; and maintaining complete audit trails of all inventory movements across supply chains.
;; Features include role-based access control, automated reorder alerts, batch operations,
;; and emergency inventory adjustments with full transaction history preservation.

;; System administrator with complete control privileges
(define-constant admin-address tx-sender)

;; Error codes for authorization failures
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-INVALID-PRINCIPAL-ADDRESS (err u111))

;; Error codes for data lookup operations
(define-constant ERR-RESOURCE-NOT-FOUND (err u101))
(define-constant ERR-DUPLICATE-ITEM-EXISTS (err u104))
(define-constant ERR-SUPPLIER-DOES-NOT-EXIST (err u105))

;; Error codes for inventory transactions
(define-constant ERR-INSUFFICIENT-INVENTORY (err u102))
(define-constant ERR-IDENTICAL-ITEM-TRANSFER (err u110))

;; Error codes for validation failures
(define-constant ERR-INVALID-QUANTITY-VALUE (err u103))
(define-constant ERR-INVALID-PRICE-VALUE (err u106))
(define-constant ERR-INVALID-THRESHOLD-VALUE (err u107))
(define-constant ERR-INVALID-NAME-FORMAT (err u108))
(define-constant ERR-INVALID-DESCRIPTION-FORMAT (err u109))

;; Counter for generating unique product identifiers
(define-data-var product-id-counter uint u1)

;; Counter for generating unique supplier identifiers
(define-data-var supplier-id-counter uint u1)

;; Counter for generating unique transaction log identifiers
(define-data-var transaction-id-counter uint u1)

;; Storage for product information including stock levels and pricing
(define-map inventory-items
    { product-id: uint }
    {
        product-name: (string-ascii 50),
        product-description: (string-ascii 200),
        current-stock: uint,
        minimum-stock-level: uint,
        price-per-unit: uint,
        associated-supplier-id: uint,
        creation-block-height: uint,
        last-modified-block-height: uint
    }
)

;; Storage for supplier company details and active status
(define-map supplier-records
    { supplier-id: uint }
    {
        supplier-name: (string-ascii 100),
        supplier-contact: (string-ascii 100),
        active-status: bool,
        registration-block-height: uint
    }
)

;; Immutable log of all inventory movements for audit purposes
(define-map transaction-logs
    { log-id: uint }
    {
        affected-product-id: uint,
        operation-type: (string-ascii 10),
        quantity-changed: uint,
        block-height-executed: uint,
        executing-principal: principal
    }
)

;; Registry of authorized inventory managers
(define-map authorized-managers principal bool)

;; Checks if the calling principal has permission to modify inventory
(define-private (has-management-permission (caller principal))
    (or 
        (is-eq caller admin-address)
        (default-to false (map-get? authorized-managers caller))
    )
)

;; Validates that a principal address is not a burn address
(define-private (is-valid-principal (principal-to-check principal))
    (not (is-eq principal-to-check 'SP000000000000000000002Q6VF78))
)

;; Validates text length falls within acceptable range
(define-private (is-text-length-valid (text (string-ascii 200)) (min-length uint) (max-length uint))
    (and (>= (len text) min-length) (<= (len text) max-length))
)

;; Validates supplier name format
(define-private (is-supplier-name-valid (name (string-ascii 100)))
    (is-text-length-valid name u1 u100)
)

;; Validates supplier contact information format
(define-private (is-contact-info-valid (contact (string-ascii 100)))
    (is-text-length-valid contact u1 u100)
)

;; Validates product name format
(define-private (is-product-name-valid (name (string-ascii 50)))
    (is-text-length-valid name u1 u50)
)

;; Validates product description format
(define-private (is-description-valid (description (string-ascii 200)))
    (is-text-length-valid description u1 u200)
)

;; Checks if a value is greater than zero
(define-private (is-positive (value uint))
    (> value u0)
)

;; Checks if a value is zero or greater
(define-private (is-non-negative (value uint))
    (>= value u0)
)

;; Verifies a supplier exists in the system
(define-private (does-supplier-exist (supplier-id uint))
    (and 
        (> supplier-id u0)
        (< supplier-id (var-get supplier-id-counter))
        (is-some (map-get? supplier-records { supplier-id: supplier-id }))
    )
)

;; Verifies a product exists in the inventory
(define-private (does-product-exist (product-id uint))
    (and 
        (> product-id u0)
        (< product-id (var-get product-id-counter))
        (is-some (map-get? inventory-items { product-id: product-id }))
    )
)

;; Adds a user to the authorized managers list
(define-public (add-inventory-manager (manager-principal principal))
    (begin
        (asserts! (is-eq tx-sender admin-address) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-principal manager-principal) ERR-INVALID-PRINCIPAL-ADDRESS)
        (ok (map-set authorized-managers manager-principal true))
    )
)

;; Removes a user from the authorized managers list
(define-public (remove-inventory-manager (manager-principal principal))
    (begin
        (asserts! (is-eq tx-sender admin-address) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-principal manager-principal) ERR-INVALID-PRINCIPAL-ADDRESS)
        (ok (map-delete authorized-managers manager-principal))
    )
)

;; Creates a new supplier entry in the system
(define-public (create-supplier (name (string-ascii 100)) (contact (string-ascii 100)))
    (let ((new-id (var-get supplier-id-counter)))
        (asserts! (has-management-permission tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-supplier-name-valid name) ERR-INVALID-NAME-FORMAT)
        (asserts! (is-contact-info-valid contact) ERR-INVALID-NAME-FORMAT)
        (map-set supplier-records 
            { supplier-id: new-id }
            {
                supplier-name: name,
                supplier-contact: contact,
                active-status: true,
                registration-block-height: block-height
            }
        )
        (var-set supplier-id-counter (+ new-id u1))
        (ok new-id)
    )
)

;; Updates an existing supplier's information
(define-public (update-supplier (supplier-id uint) (name (string-ascii 100)) (contact (string-ascii 100)) (is-active bool))
    (let ((existing-supplier (map-get? supplier-records { supplier-id: supplier-id })))
        (asserts! (has-management-permission tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (does-supplier-exist supplier-id) ERR-SUPPLIER-DOES-NOT-EXIST)
        (asserts! (is-supplier-name-valid name) ERR-INVALID-NAME-FORMAT)
        (asserts! (is-contact-info-valid contact) ERR-INVALID-NAME-FORMAT)
        (map-set supplier-records 
            { supplier-id: supplier-id }
            {
                supplier-name: name,
                supplier-contact: contact,
                active-status: is-active,
                registration-block-height: (get registration-block-height (unwrap-panic existing-supplier))
            }
        )
        (ok true)
    )
)

;; Fetches supplier details by ID
(define-read-only (get-supplier-info (supplier-id uint))
    (map-get? supplier-records { supplier-id: supplier-id })
)

;; Adds a new product to the inventory system
(define-public (create-product 
    (name (string-ascii 50)) 
    (description (string-ascii 200)) 
    (initial-quantity uint) 
    (reorder-point uint) 
    (unit-price uint) 
    (supplier-id uint)
)
    (let ((new-id (var-get product-id-counter)))
        (asserts! (has-management-permission tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-product-name-valid name) ERR-INVALID-NAME-FORMAT)
        (asserts! (is-description-valid description) ERR-INVALID-DESCRIPTION-FORMAT)
        (asserts! (is-non-negative initial-quantity) ERR-INVALID-QUANTITY-VALUE)
        (asserts! (is-non-negative reorder-point) ERR-INVALID-THRESHOLD-VALUE)
        (asserts! (is-positive unit-price) ERR-INVALID-PRICE-VALUE)
        (asserts! (does-supplier-exist supplier-id) ERR-SUPPLIER-DOES-NOT-EXIST)
        
        (map-set inventory-items 
            { product-id: new-id }
            {
                product-name: name,
                product-description: description,
                current-stock: initial-quantity,
                minimum-stock-level: reorder-point,
                price-per-unit: unit-price,
                associated-supplier-id: supplier-id,
                creation-block-height: block-height,
                last-modified-block-height: block-height
            }
        )
        
        (if (> initial-quantity u0)
            (log-transaction new-id "in" initial-quantity)
            true
        )
        
        (var-set product-id-counter (+ new-id u1))
        (ok new-id)
    )
)

;; Updates product metadata without changing stock levels
(define-public (update-product-metadata 
    (product-id uint) 
    (name (string-ascii 50)) 
    (description (string-ascii 200)) 
    (reorder-point uint) 
    (unit-price uint)
)
    (let ((existing-product (map-get? inventory-items { product-id: product-id })))
        (asserts! (has-management-permission tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (does-product-exist product-id) ERR-RESOURCE-NOT-FOUND)
        (asserts! (is-product-name-valid name) ERR-INVALID-NAME-FORMAT)
        (asserts! (is-description-valid description) ERR-INVALID-DESCRIPTION-FORMAT)
        (asserts! (is-non-negative reorder-point) ERR-INVALID-THRESHOLD-VALUE)
        (asserts! (is-positive unit-price) ERR-INVALID-PRICE-VALUE)
        
        (let ((product-data (unwrap-panic existing-product)))
            (map-set inventory-items 
                { product-id: product-id }
                {
                    product-name: name,
                    product-description: description,
                    current-stock: (get current-stock product-data),
                    minimum-stock-level: reorder-point,
                    price-per-unit: unit-price,
                    associated-supplier-id: (get associated-supplier-id product-data),
                    creation-block-height: (get creation-block-height product-data),
                    last-modified-block-height: block-height
                }
            )
        )
        (ok true)
    )
)

;; Fetches complete product information by ID
(define-read-only (get-product-info (product-id uint))
    (map-get? inventory-items { product-id: product-id })
)

;; Adds stock to a product (receiving inventory)
(define-public (add-stock (product-id uint) (quantity-to-add uint))
    (let ((existing-product (map-get? inventory-items { product-id: product-id })))
        (asserts! (has-management-permission tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (does-product-exist product-id) ERR-RESOURCE-NOT-FOUND)
        (asserts! (is-positive quantity-to-add) ERR-INVALID-QUANTITY-VALUE)
        
        (let ((product-data (unwrap-panic existing-product)))
            (map-set inventory-items 
                { product-id: product-id }
                (merge product-data {
                    current-stock: (+ (get current-stock product-data) quantity-to-add),
                    last-modified-block-height: block-height
                })
            )
            (log-transaction product-id "in" quantity-to-add)
        )
        (ok true)
    )
)

;; Removes stock from a product (sales or consumption)
(define-public (remove-stock (product-id uint) (quantity-to-remove uint))
    (let ((existing-product (map-get? inventory-items { product-id: product-id })))
        (asserts! (has-management-permission tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (does-product-exist product-id) ERR-RESOURCE-NOT-FOUND)
        (asserts! (is-positive quantity-to-remove) ERR-INVALID-QUANTITY-VALUE)
        
        (let ((product-data (unwrap-panic existing-product)))
            (asserts! (>= (get current-stock product-data) quantity-to-remove) ERR-INSUFFICIENT-INVENTORY)
            (map-set inventory-items 
                { product-id: product-id }
                (merge product-data {
                    current-stock: (- (get current-stock product-data) quantity-to-remove),
                    last-modified-block-height: block-height
                })
            )
            (log-transaction product-id "out" quantity-to-remove)
        )
        (ok true)
    )
)

;; Moves stock quantity from one product to another
(define-public (transfer-stock (from-product-id uint) (to-product-id uint) (transfer-quantity uint))
    (let (
        (source-product (map-get? inventory-items { product-id: from-product-id }))
        (target-product (map-get? inventory-items { product-id: to-product-id }))
    )
        (asserts! (has-management-permission tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (does-product-exist from-product-id) ERR-RESOURCE-NOT-FOUND)
        (asserts! (does-product-exist to-product-id) ERR-RESOURCE-NOT-FOUND)
        (asserts! (is-positive transfer-quantity) ERR-INVALID-QUANTITY-VALUE)
        (asserts! (not (is-eq from-product-id to-product-id)) ERR-IDENTICAL-ITEM-TRANSFER)
        
        (let (
            (source-data (unwrap-panic source-product))
            (target-data (unwrap-panic target-product))
        )
            (asserts! (>= (get current-stock source-data) transfer-quantity) ERR-INSUFFICIENT-INVENTORY)
            
            (map-set inventory-items 
                { product-id: from-product-id }
                (merge source-data {
                    current-stock: (- (get current-stock source-data) transfer-quantity),
                    last-modified-block-height: block-height
                })
            )
            
            (map-set inventory-items 
                { product-id: to-product-id }
                (merge target-data {
                    current-stock: (+ (get current-stock target-data) transfer-quantity),
                    last-modified-block-height: block-height
                })
            )
            
            (log-transaction from-product-id "out" transfer-quantity)
            (log-transaction to-product-id "in" transfer-quantity)
        )
        (ok true)
    )
)

;; Records a transaction in the audit log
(define-private (log-transaction (product-id uint) (operation-type (string-ascii 10)) (quantity uint))
    (let ((new-log-id (var-get transaction-id-counter)))
        (map-set transaction-logs
            { log-id: new-log-id }
            {
                affected-product-id: product-id,
                operation-type: operation-type,
                quantity-changed: quantity,
                block-height-executed: block-height,
                executing-principal: tx-sender
            }
        )
        (var-set transaction-id-counter (+ new-log-id u1))
        true
    )
)

;; Retrieves a transaction log entry by ID
(define-read-only (get-transaction-log (log-id uint))
    (map-get? transaction-logs { log-id: log-id })
)

;; Checks if a product needs reordering based on current stock
(define-read-only (needs-reorder (product-id uint))
    (match (map-get? inventory-items { product-id: product-id })
        product-data (< (get current-stock product-data) (get minimum-stock-level product-data))
        false
    )
)

;; Returns the current stock level for a product
(define-read-only (get-stock-level (product-id uint))
    (match (map-get? inventory-items { product-id: product-id })
        product-data (some (get current-stock product-data))
        none
    )
)

;; Calculates the total value of inventory for a product
(define-read-only (get-total-product-value (product-id uint))
    (match (map-get? inventory-items { product-id: product-id })
        product-data (some (* (get current-stock product-data) (get price-per-unit product-data)))
        none
    )
)

;; Returns the next product ID that will be assigned
(define-read-only (get-next-product-id)
    (var-get product-id-counter)
)

;; Returns the next supplier ID that will be assigned
(define-read-only (get-next-supplier-id)
    (var-get supplier-id-counter)
)

;; Returns the next transaction log ID that will be assigned
(define-read-only (get-next-transaction-id)
    (var-get transaction-id-counter)
)

;; Checks if a principal is authorized to manage inventory
(define-read-only (check-manager-status (manager-principal principal))
    (has-management-permission manager-principal)
)

;; Updates reorder points for multiple products in one transaction
(define-public (batch-update-reorder-points (updates (list 10 { product-id: uint, minimum-stock-level: uint })))
    (begin
        (asserts! (has-management-permission tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (ok (map apply-reorder-point-update updates))
    )
)

;; Applies a single reorder point update from batch operation
(define-private (apply-reorder-point-update (update { product-id: uint, minimum-stock-level: uint }))
    (let ((product-id (get product-id update))
          (new-minimum (get minimum-stock-level update))
          (existing-product (map-get? inventory-items { product-id: product-id })))
        (if (and (does-product-exist product-id) (is-non-negative new-minimum) (is-some existing-product))
            (let ((product-data (unwrap-panic existing-product)))
                (map-set inventory-items 
                    { product-id: product-id }
                    (merge product-data {
                        minimum-stock-level: new-minimum,
                        last-modified-block-height: block-height
                    })
                )
                true
            )
            false
        )
    )
)

;; Emergency override to set exact stock quantity (admin only)
(define-public (override-stock-quantity (product-id uint) (new-stock-level uint))
    (let ((existing-product (map-get? inventory-items { product-id: product-id })))
        (asserts! (is-eq tx-sender admin-address) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (does-product-exist product-id) ERR-RESOURCE-NOT-FOUND)
        (asserts! (is-non-negative new-stock-level) ERR-INVALID-QUANTITY-VALUE)
        
        (let ((product-data (unwrap-panic existing-product)))
            (map-set inventory-items 
                { product-id: product-id }
                (merge product-data {
                    current-stock: new-stock-level,
                    last-modified-block-height: block-height
                })
            )
            (log-transaction product-id "adjust" new-stock-level)
        )
        (ok true)
    )
)