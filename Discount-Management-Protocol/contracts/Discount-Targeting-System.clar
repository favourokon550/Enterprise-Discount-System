;; Enterprise Digital Discount System Smart Contract
;; 
;; A comprehensive blockchain-based digital discount management platform designed for 
;; enterprise marketing campaigns. This system enables businesses to create, distribute, 
;; and manage promotional discount codes with sophisticated features including:
;; 
;; - Multi-tier discount strategies (percentage and fixed-amount discounts)
;; - Time-bound promotional campaigns with blockchain precision
;; - Granular user access control and permission management  
;; - Comprehensive usage analytics and redemption tracking
;; - Configurable minimum purchase requirements for targeted promotions
;; - Complete audit trails for compliance and regulatory requirements
;; - Real-time campaign monitoring and dynamic adjustment capabilities
;; - Secure, transparent, and immutable discount lifecycle management

;; ERROR CODE DEFINITIONS

(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-DISCOUNT-CODE-NOT-FOUND (err u101))
(define-constant ERR-PROMOTIONAL-CAMPAIGN-EXPIRED (err u102))
(define-constant ERR-USAGE-QUOTA-EXCEEDED (err u103))
(define-constant ERR-INVALID-INPUT-PARAMETERS (err u104))
(define-constant ERR-DUPLICATE-DISCOUNT-CODE (err u105))
(define-constant ERR-ACCESS-PERMISSION-DENIED (err u106))
(define-constant ERR-DISCOUNT-CODE-DEACTIVATED (err u107))
(define-constant ERR-MINIMUM-PURCHASE-THRESHOLD-NOT-MET (err u108))

;; BUSINESS LOGIC CONSTANTS

(define-constant percentage-based-discount u0)
(define-constant fixed-amount-discount u1)
(define-constant unlimited-redemptions u0)
(define-constant minimum-discount-value u0)
(define-constant maximum-percentage-value u100)
(define-constant discount-processing-batch-limit u200)

;; PLATFORM STATE VARIABLES

(define-data-var platform-administrator-wallet principal tx-sender)
(define-data-var total-discount-codes-issued uint u0)
(define-data-var total-successful-redemption-count uint u0)

;; CORE DATA STRUCTURES

;; Primary discount code configuration and metadata storage
(define-map discount-code-registry
  { discount-code-identifier: (string-ascii 32) }
  {
    discount-value-amount: uint,
    campaign-end-block-height: uint,
    maximum-total-usage-limit: uint,
    current-total-redemptions: uint,
    minimum-purchase-amount-required: uint,
    discount-code-active-status: bool,
    discount-type-method: uint,
    campaign-start-block-height: uint,
    discount-code-creator-wallet: principal
  }
)

;; Customer interaction and redemption history tracking
(define-map customer-discount-usage-history
  { customer-wallet-address: principal, discount-code-identifier: (string-ascii 32) }
  { 
    customer-total-redemptions: uint,
    customer-first-redemption-block: uint,
    customer-latest-redemption-block: uint
  }
)

;; Access control and user permission management system
(define-map discount-code-access-permissions
  { discount-code-identifier: (string-ascii 32), authorized-user-wallet: principal }
  { 
    user-access-permission-granted: bool,
    permission-granted-block-height: uint,
    permission-granting-administrator: principal
  }
)

;; Administrative operations audit trail for compliance
(define-map administrative-operations-log
  { log-entry-block-height: uint, administrator-wallet-address: principal }
  {
    administrative-operation-type: (string-ascii 25),
    affected-discount-code-identifier: (string-ascii 32),
    operation-execution-block-height: uint
  }
)

;; INPUT VALIDATION FUNCTIONS

(define-private (validate-discount-code-exists (discount-code-id (string-ascii 32)))
  (is-some (map-get? discount-code-registry {discount-code-identifier: discount-code-id}))
)

(define-private (validate-discount-type-is-valid (discount-type-method uint))
  (or (is-eq discount-type-method percentage-based-discount) 
      (is-eq discount-type-method fixed-amount-discount))
)

(define-private (validate-discount-value-within-constraints (discount-type-method uint) (discount-amount-value uint))
  (if (is-eq discount-type-method percentage-based-discount)
    (and (<= discount-amount-value maximum-percentage-value) 
         (> discount-amount-value minimum-discount-value))
    (> discount-amount-value minimum-discount-value)
  )
)

(define-private (validate-campaign-duration-is-positive (duration-blocks uint))
  (> duration-blocks u0)
)

(define-private (validate-usage-limit-is-acceptable (maximum-usage-limit uint))
  (>= maximum-usage-limit unlimited-redemptions)
)

(define-private (validate-purchase-threshold-is-valid (minimum-threshold-amount uint))
  (>= minimum-threshold-amount u0)
)

(define-private (validate-wallet-address-format (wallet-address principal))
  (not (is-eq wallet-address 'SP000000000000000000002Q6VF78))
)

(define-private (validate-discount-code-format (discount-code-string (string-ascii 32)))
  (and (> (len discount-code-string) u0) (<= (len discount-code-string) u32))
)

;; DISCOUNT CODE CREATION AND MANAGEMENT

(define-public (create-new-discount-campaign 
    (discount-code-string (string-ascii 32))
    (discount-type-method uint)
    (discount-amount-value uint)
    (campaign-duration-in-blocks uint)
    (maximum-usage-limit uint)
    (minimum-purchase-threshold uint))
  (begin
    ;; Verify administrative authorization
    (asserts! (is-eq tx-sender (var-get platform-administrator-wallet)) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Perform comprehensive input validation
    (asserts! (validate-discount-code-format discount-code-string) ERR-INVALID-INPUT-PARAMETERS)
    (asserts! (validate-discount-type-is-valid discount-type-method) ERR-INVALID-INPUT-PARAMETERS)
    (asserts! (validate-discount-value-within-constraints discount-type-method discount-amount-value) ERR-INVALID-INPUT-PARAMETERS)
    (asserts! (validate-campaign-duration-is-positive campaign-duration-in-blocks) ERR-INVALID-INPUT-PARAMETERS)
    (asserts! (validate-usage-limit-is-acceptable maximum-usage-limit) ERR-INVALID-INPUT-PARAMETERS)
    (asserts! (validate-purchase-threshold-is-valid minimum-purchase-threshold) ERR-INVALID-INPUT-PARAMETERS)
    
    ;; Ensure discount code uniqueness
    (asserts! (not (validate-discount-code-exists discount-code-string)) ERR-DUPLICATE-DISCOUNT-CODE)
    
    ;; Calculate campaign termination block
    (let ((campaign-termination-block (+ block-height campaign-duration-in-blocks)))
      
      ;; Register new discount code in system registry
      (map-set discount-code-registry
        {discount-code-identifier: discount-code-string}
        {
          discount-value-amount: discount-amount-value,
          campaign-end-block-height: campaign-termination-block,
          maximum-total-usage-limit: maximum-usage-limit,
          current-total-redemptions: u0,
          minimum-purchase-amount-required: minimum-purchase-threshold,
          discount-code-active-status: true,
          discount-type-method: discount-type-method,
          campaign-start-block-height: block-height,
          discount-code-creator-wallet: tx-sender
        }
      )
      
      ;; Update platform-wide statistics
      (var-set total-discount-codes-issued (+ (var-get total-discount-codes-issued) u1))
      
      ;; Record administrative operation in audit log
      (map-set administrative-operations-log
        {log-entry-block-height: block-height, administrator-wallet-address: tx-sender}
        {
          administrative-operation-type: "CODE-CREATED",
          affected-discount-code-identifier: discount-code-string,
          operation-execution-block-height: block-height
        }
      )
      
      (ok true)
    )
  )
)

(define-public (configure-user-access-permissions 
    (discount-code-string (string-ascii 32))
    (target-customer-wallet principal)
    (grant-access-permission bool))
  (begin
    ;; Verify administrative authorization
    (asserts! (is-eq tx-sender (var-get platform-administrator-wallet)) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Validate function parameters
    (asserts! (validate-wallet-address-format target-customer-wallet) ERR-INVALID-INPUT-PARAMETERS)
    (asserts! (validate-discount-code-exists discount-code-string) ERR-DISCOUNT-CODE-NOT-FOUND)
    
    ;; Configure customer access permissions
    (map-set discount-code-access-permissions
      {discount-code-identifier: discount-code-string, authorized-user-wallet: target-customer-wallet}
      {
        user-access-permission-granted: grant-access-permission,
        permission-granted-block-height: block-height,
        permission-granting-administrator: tx-sender
      }
    )
    
    ;; Log permission modification
    (map-set administrative-operations-log
      {log-entry-block-height: block-height, administrator-wallet-address: tx-sender}
      {
                  administrative-operation-type: "ACCESS-UPDATED",
        affected-discount-code-identifier: discount-code-string,
        operation-execution-block-height: block-height
      }
    )
    
    (ok true)
  )
)

(define-public (deactivate-discount-campaign (discount-code-string (string-ascii 32)))
  (begin
    ;; Verify administrative authorization
    (asserts! (is-eq tx-sender (var-get platform-administrator-wallet)) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Ensure discount code exists in registry
    (asserts! (validate-discount-code-exists discount-code-string) ERR-DISCOUNT-CODE-NOT-FOUND)
    
    (let ((discount-configuration (unwrap! (map-get? discount-code-registry {discount-code-identifier: discount-code-string}) ERR-DISCOUNT-CODE-NOT-FOUND)))
      ;; Deactivate discount code
      (map-set discount-code-registry
        {discount-code-identifier: discount-code-string}
        (merge discount-configuration {discount-code-active-status: false})
      )
      
      ;; Log deactivation operation
      (map-set administrative-operations-log
        {log-entry-block-height: block-height, administrator-wallet-address: tx-sender}
        {
          administrative-operation-type: "CODE-DEACTIVATED",
          affected-discount-code-identifier: discount-code-string,
          operation-execution-block-height: block-height
        }
      )
    )
    
    (ok true)
  )
)

(define-public (reactivate-discount-campaign (discount-code-string (string-ascii 32)))
  (begin
    ;; Verify administrative authorization
    (asserts! (is-eq tx-sender (var-get platform-administrator-wallet)) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Ensure discount code exists in registry
    (asserts! (validate-discount-code-exists discount-code-string) ERR-DISCOUNT-CODE-NOT-FOUND)
    
    (let ((discount-configuration (unwrap! (map-get? discount-code-registry {discount-code-identifier: discount-code-string}) ERR-DISCOUNT-CODE-NOT-FOUND)))
      ;; Reactivate discount code
      (map-set discount-code-registry
        {discount-code-identifier: discount-code-string}
        (merge discount-configuration {discount-code-active-status: true})
      )
      
      ;; Log reactivation operation
      (map-set administrative-operations-log
        {log-entry-block-height: block-height, administrator-wallet-address: tx-sender}
        {
          administrative-operation-type: "CODE-REACTIVATED",
          affected-discount-code-identifier: discount-code-string,
          operation-execution-block-height: block-height
        }
      )
    )
    
    (ok true)
  )
)

(define-public (reset-discount-code-usage-metrics (discount-code-string (string-ascii 32)))
  (begin
    ;; Verify administrative authorization
    (asserts! (is-eq tx-sender (var-get platform-administrator-wallet)) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Ensure discount code exists in registry
    (asserts! (validate-discount-code-exists discount-code-string) ERR-DISCOUNT-CODE-NOT-FOUND)
    
    (let ((discount-configuration (unwrap! (map-get? discount-code-registry {discount-code-identifier: discount-code-string}) ERR-DISCOUNT-CODE-NOT-FOUND)))
      ;; Reset usage metrics to zero
      (map-set discount-code-registry
        {discount-code-identifier: discount-code-string}
        (merge discount-configuration {current-total-redemptions: u0})
      )
      
      ;; Log metrics reset operation
      (map-set administrative-operations-log
        {log-entry-block-height: block-height, administrator-wallet-address: tx-sender}
        {
          administrative-operation-type: "METRICS-RESET",
          affected-discount-code-identifier: discount-code-string,
          operation-execution-block-height: block-height
        }
      )
    )
    
    (ok true)
  )
)

(define-public (extend-campaign-duration (discount-code-string (string-ascii 32)) (additional-blocks-extension uint))
  (begin
    ;; Verify administrative authorization
    (asserts! (is-eq tx-sender (var-get platform-administrator-wallet)) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Validate extension parameters
    (asserts! (> additional-blocks-extension u0) ERR-INVALID-INPUT-PARAMETERS)
    (asserts! (validate-discount-code-exists discount-code-string) ERR-DISCOUNT-CODE-NOT-FOUND)
    
    (let ((discount-configuration (unwrap! (map-get? discount-code-registry {discount-code-identifier: discount-code-string}) ERR-DISCOUNT-CODE-NOT-FOUND)))
      ;; Extend campaign duration
      (map-set discount-code-registry
        {discount-code-identifier: discount-code-string}
        (merge discount-configuration {campaign-end-block-height: (+ (get campaign-end-block-height discount-configuration) additional-blocks-extension)})
      )
      
      ;; Log campaign extension operation
      (map-set administrative-operations-log
        {log-entry-block-height: block-height, administrator-wallet-address: tx-sender}
        {
          administrative-operation-type: "DURATION-EXTENDED",
          affected-discount-code-identifier: discount-code-string,
          operation-execution-block-height: block-height
        }
      )
    )
    
    (ok true)
  )
)

(define-public (update-minimum-purchase-requirement (discount-code-string (string-ascii 32)) (new-minimum-threshold uint))
  (begin
    ;; Verify administrative authorization
    (asserts! (is-eq tx-sender (var-get platform-administrator-wallet)) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Validate threshold parameters
    (asserts! (validate-purchase-threshold-is-valid new-minimum-threshold) ERR-INVALID-INPUT-PARAMETERS)
    (asserts! (validate-discount-code-exists discount-code-string) ERR-DISCOUNT-CODE-NOT-FOUND)
    
    (let ((discount-configuration (unwrap! (map-get? discount-code-registry {discount-code-identifier: discount-code-string}) ERR-DISCOUNT-CODE-NOT-FOUND)))
      ;; Update minimum purchase threshold
      (map-set discount-code-registry
        {discount-code-identifier: discount-code-string}
        (merge discount-configuration {minimum-purchase-amount-required: new-minimum-threshold})
      )
      
      ;; Log threshold update operation
      (map-set administrative-operations-log
        {log-entry-block-height: block-height, administrator-wallet-address: tx-sender}
        {
          administrative-operation-type: "THRESHOLD-UPDATED",
          affected-discount-code-identifier: discount-code-string,
          operation-execution-block-height: block-height
        }
      )
    )
    
    (ok true)
  )
)

(define-public (transfer-platform-administration (new-administrator-wallet principal))
  (begin
    ;; Verify current administrative authorization
    (asserts! (is-eq tx-sender (var-get platform-administrator-wallet)) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Validate new administrator wallet format
    (asserts! (validate-wallet-address-format new-administrator-wallet) ERR-INVALID-INPUT-PARAMETERS)
    
    ;; Transfer administrative privileges
    (var-set platform-administrator-wallet new-administrator-wallet)
    
    ;; Log administrative privilege transfer
    (map-set administrative-operations-log
      {log-entry-block-height: block-height, administrator-wallet-address: tx-sender}
      {
                  administrative-operation-type: "ADMIN-TRANSFERRED",
        affected-discount-code-identifier: "",
        operation-execution-block-height: block-height
      }
    )
    
    (ok true)
  )
)

;; CUSTOMER REDEMPTION INTERFACE

(define-public (redeem-discount-code (discount-code-string (string-ascii 32)) (customer-purchase-amount uint))
  (begin
    ;; Validate redemption input parameters
    (asserts! (> customer-purchase-amount u0) ERR-INVALID-INPUT-PARAMETERS)
    (asserts! (validate-discount-code-exists discount-code-string) ERR-DISCOUNT-CODE-NOT-FOUND)
    
    (let (
      (discount-configuration (unwrap! (map-get? discount-code-registry {discount-code-identifier: discount-code-string}) ERR-DISCOUNT-CODE-NOT-FOUND))
      (discount-calculation-type (get discount-type-method discount-configuration))
      (discount-amount-value (get discount-value-amount discount-configuration))
      (campaign-expiration-block (get campaign-end-block-height discount-configuration))
      (maximum-usage-allowance (get maximum-total-usage-limit discount-configuration))
      (current-usage-count (get current-total-redemptions discount-configuration))
      (required-minimum-purchase (get minimum-purchase-amount-required discount-configuration))
      (discount-code-is-active (get discount-code-active-status discount-configuration))
      (customer-usage-history (default-to 
        {customer-total-redemptions: u0, customer-first-redemption-block: u0, customer-latest-redemption-block: u0} 
        (map-get? customer-discount-usage-history {customer-wallet-address: tx-sender, discount-code-identifier: discount-code-string})))
      (customer-previous-redemptions (get customer-total-redemptions customer-usage-history))
    )
      (begin
        ;; Execute comprehensive eligibility verification
        (asserts! discount-code-is-active ERR-DISCOUNT-CODE-DEACTIVATED)
        (asserts! (< block-height campaign-expiration-block) ERR-PROMOTIONAL-CAMPAIGN-EXPIRED)
        (asserts! (or (is-eq maximum-usage-allowance unlimited-redemptions) 
                     (< current-usage-count maximum-usage-allowance)) ERR-USAGE-QUOTA-EXCEEDED)
        (asserts! (>= customer-purchase-amount required-minimum-purchase) ERR-MINIMUM-PURCHASE-THRESHOLD-NOT-MET)
        
        ;; Validate customer access permissions
        (let ((customer-access-permissions (map-get? discount-code-access-permissions {discount-code-identifier: discount-code-string, authorized-user-wallet: tx-sender})))
          (if (is-some customer-access-permissions)
            (asserts! (get user-access-permission-granted (default-to {user-access-permission-granted: false, permission-granted-block-height: u0, permission-granting-administrator: tx-sender} customer-access-permissions)) ERR-ACCESS-PERMISSION-DENIED)
            true
          )
        )
        
        ;; Calculate final discount amount
        (let ((calculated-discount-amount 
          (if (is-eq discount-calculation-type percentage-based-discount)
            ;; Percentage-based discount calculation
            (/ (* customer-purchase-amount discount-amount-value) u100)
            ;; Fixed-amount discount (capped at purchase amount)
            (if (> discount-amount-value customer-purchase-amount) 
                customer-purchase-amount 
                discount-amount-value)
          )))
          
          ;; Update discount code usage statistics
          (map-set discount-code-registry
            {discount-code-identifier: discount-code-string}
            (merge discount-configuration {current-total-redemptions: (+ current-usage-count u1)})
          )
          
          ;; Update customer usage history
          (map-set customer-discount-usage-history
            {customer-wallet-address: tx-sender, discount-code-identifier: discount-code-string}
            {
              customer-total-redemptions: (+ customer-previous-redemptions u1),
              customer-first-redemption-block: (if (is-eq customer-previous-redemptions u0) block-height (get customer-first-redemption-block customer-usage-history)),
              customer-latest-redemption-block: block-height
            }
          )
          
          ;; Update platform-wide redemption statistics
          (var-set total-successful-redemption-count (+ (var-get total-successful-redemption-count) u1))
          
          ;; Return calculated discount amount
          (ok calculated-discount-amount)
        )
      )
    )
  )
)

;; ANALYTICS AND REPORTING INTERFACE

(define-read-only (get-comprehensive-campaign-analytics (discount-code-string (string-ascii 32)))
  (match (map-get? discount-code-registry {discount-code-identifier: discount-code-string})
    discount-configuration 
    (ok {
      discount-code-identifier: discount-code-string,
      discount-calculation-method: (get discount-type-method discount-configuration),
      discount-amount-value: (get discount-value-amount discount-configuration),
      campaign-expiration-block-height: (get campaign-end-block-height discount-configuration),
      maximum-usage-limit: (get maximum-total-usage-limit discount-configuration),
      current-redemption-count: (get current-total-redemptions discount-configuration),
      minimum-purchase-threshold: (get minimum-purchase-amount-required discount-configuration),
      campaign-active-status: (get discount-code-active-status discount-configuration),
      campaign-launch-block-height: (get campaign-start-block-height discount-configuration),
      campaign-creator-wallet: (get discount-code-creator-wallet discount-configuration),
      remaining-blocks-until-expiration: (- (get campaign-end-block-height discount-configuration) block-height),
      usage-completion-percentage: (if (is-eq (get maximum-total-usage-limit discount-configuration) unlimited-redemptions)
                                    u0
                                    (/ (* (get current-total-redemptions discount-configuration) u100) (get maximum-total-usage-limit discount-configuration)))
    })
    ERR-DISCOUNT-CODE-NOT-FOUND
  )
)

(define-read-only (check-customer-redemption-eligibility (discount-code-string (string-ascii 32)) (customer-wallet-address principal) (intended-purchase-amount uint))
  (begin
    ;; Validate eligibility check parameters
    (asserts! (validate-wallet-address-format customer-wallet-address) ERR-INVALID-INPUT-PARAMETERS)
    
    ;; Perform detailed eligibility analysis
    (match (map-get? discount-code-registry {discount-code-identifier: discount-code-string})
      discount-configuration 
      (let (
        (discount-code-is-active (get discount-code-active-status discount-configuration))
        (campaign-expiration-block (get campaign-end-block-height discount-configuration))
        (maximum-usage-allowance (get maximum-total-usage-limit discount-configuration))
        (current-usage-count (get current-total-redemptions discount-configuration))
        (required-minimum-purchase (get minimum-purchase-amount-required discount-configuration))
        (customer-usage-history (default-to 
          {customer-total-redemptions: u0, customer-first-redemption-block: u0, customer-latest-redemption-block: u0} 
          (map-get? customer-discount-usage-history {customer-wallet-address: customer-wallet-address, discount-code-identifier: discount-code-string})))
        (customer-access-permissions (map-get? discount-code-access-permissions {discount-code-identifier: discount-code-string, authorized-user-wallet: customer-wallet-address}))
      )
        ;; Return comprehensive eligibility assessment
        (ok {
          customer-can-redeem-discount: (and 
            discount-code-is-active
            (< block-height campaign-expiration-block)
            (or (is-eq maximum-usage-allowance unlimited-redemptions) (< current-usage-count maximum-usage-allowance))
            (>= intended-purchase-amount required-minimum-purchase)
            (if (is-some customer-access-permissions)
              (get user-access-permission-granted (default-to {user-access-permission-granted: false, permission-granted-block-height: u0, permission-granting-administrator: tx-sender} customer-access-permissions))
              true
            )
          ),
          discount-code-currently-active: discount-code-is-active,
          promotional-campaign-has-expired: (>= block-height campaign-expiration-block),
          usage-quota-limit-exceeded: (and (> maximum-usage-allowance unlimited-redemptions) (>= current-usage-count maximum-usage-allowance)),
          purchase-amount-meets-minimum: (>= intended-purchase-amount required-minimum-purchase),
          customer-has-valid-access: (if (is-some customer-access-permissions)
                                     (get user-access-permission-granted (default-to {user-access-permission-granted: false, permission-granted-block-height: u0, permission-granting-administrator: tx-sender} customer-access-permissions))
                                     true),
          customer-historical-redemptions: (get customer-total-redemptions customer-usage-history)
        })
      )
      (ok {
        customer-can-redeem-discount: false,
        discount-code-currently-active: false,
        promotional-campaign-has-expired: true,
        usage-quota-limit-exceeded: true,
        purchase-amount-meets-minimum: false,
        customer-has-valid-access: false,
        customer-historical-redemptions: u0
      })
    )
  )
)

(define-read-only (get-customer-engagement-summary (discount-code-string (string-ascii 32)) (customer-wallet-address principal))
  (begin
    ;; Validate customer wallet format
    (asserts! (validate-wallet-address-format customer-wallet-address) ERR-INVALID-INPUT-PARAMETERS)
    
    ;; Return customer engagement metrics
    (ok (default-to 
          {customer-total-redemptions: u0, customer-first-redemption-block: u0, customer-latest-redemption-block: u0}
          (map-get? customer-discount-usage-history {customer-wallet-address: customer-wallet-address, discount-code-identifier: discount-code-string})
        ))
  )
)

(define-read-only (calculate-discount-amount-preview (discount-code-string (string-ascii 32)) (customer-purchase-amount uint))
  (begin
    ;; Validate preview calculation parameters
    (asserts! (> customer-purchase-amount u0) ERR-INVALID-INPUT-PARAMETERS)
    
    ;; Calculate discount preview with detailed breakdown
    (match (map-get? discount-code-registry {discount-code-identifier: discount-code-string})
      discount-configuration
      (let (
        (discount-calculation-type (get discount-type-method discount-configuration))
        (discount-amount-value (get discount-value-amount discount-configuration))
        (required-minimum-purchase (get minimum-purchase-amount-required discount-configuration))
      )
        (ok {
          calculated-discount-amount: (if (is-eq discount-calculation-type percentage-based-discount)
                                      ;; Percentage-based discount calculation
                                      (/ (* customer-purchase-amount discount-amount-value) u100)
                                      ;; Fixed-amount discount calculation
                                      (if (> discount-amount-value customer-purchase-amount) 
                                          customer-purchase-amount 
                                          discount-amount-value)),
          final-amount-after-discount: (- customer-purchase-amount 
                                        (if (is-eq discount-calculation-type percentage-based-discount)
                                          (/ (* customer-purchase-amount discount-amount-value) u100)
                                          (if (> discount-amount-value customer-purchase-amount) 
                                              customer-purchase-amount 
                                              discount-amount-value))),
          purchase-meets-minimum-requirement: (>= customer-purchase-amount required-minimum-purchase),
          effective-discount-percentage: (if (is-eq discount-calculation-type percentage-based-discount)
                                         discount-amount-value
                                         (/ (* (if (> discount-amount-value customer-purchase-amount) 
                                                   customer-purchase-amount 
                                                   discount-amount-value) u100) customer-purchase-amount))
        })
      )
      ERR-DISCOUNT-CODE-NOT-FOUND
    )
  )
)

(define-read-only (get-platform-comprehensive-overview)
  (ok {
    current-platform-administrator: (var-get platform-administrator-wallet),
    total-discount-codes-created: (var-get total-discount-codes-issued),
    total-successful-redemptions: (var-get total-successful-redemption-count),
    current-blockchain-height: block-height
  })
)

(define-read-only (get-administrative-audit-record (audit-log-block-height uint) (administrator-wallet-address principal))
  (ok (map-get? administrative-operations-log {log-entry-block-height: audit-log-block-height, administrator-wallet-address: administrator-wallet-address}))
)