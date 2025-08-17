;; Digital Precious Metals Vault and Tokenization Platform Smart Contract
;; A comprehensive smart contract system for tokenizing physical precious metals
;; with secure vault management, multi-metal support, and regulatory compliance features.
;; Enables fractional ownership of gold, silver, platinum, and palladium backed by 
;; certified physical reserves stored in audited vaults worldwide.

;; CONSTANTS AND CONFIGURATION

;; Contract ownership and governance
(define-constant contract-deployer tx-sender)

;; Error codes for access control and authorization
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-UNAUTHORIZED-ACCESS (err u101))
(define-constant ERR-MINTER-PERMISSION-REQUIRED (err u102))
(define-constant ERR-AUDITOR-PERMISSION-REQUIRED (err u103))
(define-constant ERR-VAULT-ACCESS-DENIED (err u104))

;; Error codes for balance and transfer operations
(define-constant ERR-INSUFFICIENT-TOKEN-BALANCE (err u200))
(define-constant ERR-INSUFFICIENT-VAULT-RESERVES (err u201))
(define-constant ERR-TRANSFER-TO-SELF-PROHIBITED (err u202))
(define-constant ERR-TRANSFER-OPERATION-FAILED (err u203))
(define-constant ERR-ALLOWANCE-EXCEEDED (err u204))

;; Error codes for validation and input checking
(define-constant ERR-INVALID-AMOUNT-SPECIFIED (err u300))
(define-constant ERR-INVALID-RECIPIENT-ADDRESS (err u301))
(define-constant ERR-INVALID-PRINCIPAL-ADDRESS (err u302))
(define-constant ERR-INVALID-STRING-INPUT (err u303))
(define-constant ERR-INVALID-BUFFER-LENGTH (err u304))
(define-constant ERR-INVALID-PRICE-VALUE (err u305))
(define-constant ERR-INVALID-VAULT-IDENTIFIER (err u306))

;; Error codes for resource management
(define-constant ERR-METAL-TYPE-NOT-FOUND (err u400))
(define-constant ERR-VAULT-NOT-FOUND (err u401))
(define-constant ERR-RESOURCE-ALREADY-EXISTS (err u402))
(define-constant ERR-METAL-TYPE-SUSPENDED (err u403))
(define-constant ERR-VAULT-INACTIVE-STATUS (err u404))
(define-constant ERR-CONTRACT-PAUSED-STATE (err u405))

;; Precious metal type identifiers
(define-constant metal-type-gold u1)
(define-constant metal-type-silver u2)
(define-constant metal-type-platinum u3)
(define-constant metal-type-palladium u4)

;; System configuration limits
(define-constant maximum-fee-percentage u1000)      ;; 10% maximum fee
(define-constant minimum-purity-threshold u5000)    ;; 50% minimum purity
(define-constant maximum-purity-limit u10000)       ;; 100% maximum purity
(define-constant maximum-decimal-places u8)         ;; 8 decimal places max
(define-constant basis-points-divisor u10000)       ;; For percentage calculations
(define-constant maximum-string-length u100)        ;; String length limit
(define-constant certificate-hash-length u32)       ;; Certificate hash length

;; STATE VARIABLES

(define-data-var system-pause-status bool false)
(define-data-var registered-metals-counter uint u0)
(define-data-var vault-operation-fee-rate uint u250) ;; 2.5% default fee

;; DATA STORAGE MAPS

;; Core metal type registry with comprehensive metadata
(define-map precious-metal-registry
  { metal-identifier: uint }
  {
    display-name: (string-ascii 50),
    trading-symbol: (string-ascii 10),
    metal-category: uint,
    purity-percentage: uint,
    circulating-supply: uint,
    decimal-precision: uint,
    current-price-per-gram: uint,
    trading-active-status: bool
  }
)

;; User token balances across all metal types
(define-map user-token-balances
  { metal-identifier: uint, account-holder: principal }
  uint
)

;; Token spending allowances for delegated transfers
(define-map token-spending-allowances
  { metal-identifier: uint, token-owner: principal, authorized-spender: principal }
  uint
)

;; Physical vault storage and certification data
(define-map physical-vault-registry
  { vault-identifier: uint }
  {
    stored-metal-type: uint,
    physical-weight-reserves: uint,
    storage-facility-location: (string-ascii 100),
    custodian-organization: (string-ascii 100),
    authenticity-certificate-hash: (buff 32),
    last-audit-block-height: uint,
    vault-operational-status: bool
  }
)

;; Authorization management for minting operations
(define-map authorized-token-minters
  principal
  bool
)

;; Authorization management for audit operations  
(define-map certified-vault-auditors
  principal
  bool
)

;; Granular vault access control system
(define-map vault-access-permissions
  { authorized-user: principal, vault-identifier: uint }
  bool
)

;; READ-ONLY QUERY FUNCTIONS

;; Retrieve complete metal type information
(define-read-only (get-metal-type-details (metal-identifier uint))
  (map-get? precious-metal-registry { metal-identifier: metal-identifier })
)

;; Query user's token balance for specific metal type
(define-read-only (get-user-token-balance (metal-identifier uint) (account-holder principal))
  (default-to u0 (map-get? user-token-balances { metal-identifier: metal-identifier, account-holder: account-holder }))
)

;; Check spending allowance between owner and spender
(define-read-only (get-spending-allowance (metal-identifier uint) (token-owner principal) (authorized-spender principal))
  (default-to u0 (map-get? token-spending-allowances { metal-identifier: metal-identifier, token-owner: token-owner, authorized-spender: authorized-spender }))
)

;; Retrieve comprehensive vault information
(define-read-only (get-vault-storage-details (vault-identifier uint))
  (map-get? physical-vault-registry { vault-identifier: vault-identifier })
)

;; Get total circulating supply for metal type
(define-read-only (get-total-circulating-supply (metal-identifier uint))
  (match (map-get? precious-metal-registry { metal-identifier: metal-identifier })
    metal-data (get circulating-supply metal-data)
    u0
  )
)

;; Check system operational status
(define-read-only (is-system-paused)
  (var-get system-pause-status)
)

;; Verify minting authorization status
(define-read-only (has-minting-authorization (user-address principal))
  (default-to false (map-get? authorized-token-minters user-address))
)

;; Verify auditing authorization status
(define-read-only (has-auditing-authorization (user-address principal))
  (default-to false (map-get? certified-vault-auditors user-address))
)

;; Get current vault operation fee percentage
(define-read-only (get-vault-fee-percentage)
  (var-get vault-operation-fee-rate)
)

;; Calculate minting fee for given amount
(define-read-only (calculate-token-minting-fee (token-amount uint))
  (/ (* token-amount (var-get vault-operation-fee-rate)) basis-points-divisor)
)

;; Check user's vault access permissions
(define-read-only (user-has-vault-access (user-address principal) (vault-identifier uint))
  (default-to false (map-get? vault-access-permissions { authorized-user: user-address, vault-identifier: vault-identifier }))
)

;; Get count of registered metal types
(define-read-only (get-registered-metals-count)
  (var-get registered-metals-counter)
)

;; PRIVATE UTILITY FUNCTIONS

;; Validate if metal type is supported
(define-private (is-supported-metal-type (metal-category uint))
  (or (is-eq metal-category metal-type-gold)
      (or (is-eq metal-category metal-type-silver)
          (or (is-eq metal-category metal-type-platinum)
              (is-eq metal-category metal-type-palladium))))
)

;; Check if caller is contract owner
(define-private (caller-is-contract-owner)
  (is-eq tx-sender contract-deployer)
)

;; Verify metal type exists in registry
(define-private (metal-type-exists (metal-identifier uint))
  (is-some (map-get? precious-metal-registry { metal-identifier: metal-identifier }))
)

;; Check if metal type is available for trading
(define-private (metal-type-is-active (metal-identifier uint))
  (match (map-get? precious-metal-registry { metal-identifier: metal-identifier })
    metal-data (get trading-active-status metal-data)
    false
  )
)

;; Update user's token balance securely
(define-private (update-user-balance (metal-identifier uint) (account-holder principal) (new-balance uint))
  (map-set user-token-balances { metal-identifier: metal-identifier, account-holder: account-holder } new-balance)
)

;; Update total supply for metal type
(define-private (update-circulating-supply (metal-identifier uint) (new-supply-amount uint))
  (map-set precious-metal-registry 
    { metal-identifier: metal-identifier }
    (merge 
      (unwrap-panic (map-get? precious-metal-registry { metal-identifier: metal-identifier }))
      { circulating-supply: new-supply-amount }
    )
  )
)

;; INPUT VALIDATION FUNCTIONS

;; Validate principal address is not null/invalid
(define-private (is-valid-principal-address (user-address principal))
  (not (is-eq user-address 'SP000000000000000000002Q6VF78))
)

;; Validate string input is not empty
(define-private (is-valid-string-input (input-string (string-ascii 100)))
  (> (len input-string) u0)
)

;; Validate display name length constraints
(define-private (is-valid-display-name (display-name (string-ascii 50)))
  (and (> (len display-name) u0) (<= (len display-name) u50))
)

;; Validate trading symbol constraints
(define-private (is-valid-trading-symbol (trading-symbol (string-ascii 10)))
  (and (> (len trading-symbol) u0) (<= (len trading-symbol) u10))
)

;; Validate vault identifier is positive
(define-private (is-valid-vault-identifier (vault-identifier uint))
  (> vault-identifier u0)
)

;; Validate amount is positive and non-zero
(define-private (is-valid-positive-amount (amount-value uint))
  (> amount-value u0)
)

;; Validate certificate hash length
(define-private (is-valid-certificate-hash (certificate-buffer (buff 32)))
  (is-eq (len certificate-buffer) certificate-hash-length)
)

;; SYSTEM ADMINISTRATION FUNCTIONS

;; Emergency system pause function
(define-public (activate-emergency-pause)
  (begin
    (asserts! (caller-is-contract-owner) ERR-OWNER-ONLY)
    (var-set system-pause-status true)
    (print { event: "system-paused", caller: tx-sender })
    (ok true)
  )
)

;; Resume system operations
(define-public (deactivate-emergency-pause)
  (begin
    (asserts! (caller-is-contract-owner) ERR-OWNER-ONLY)
    (var-set system-pause-status false)
    (print { event: "system-resumed", caller: tx-sender })
    (ok true)
  )
)

;; Update vault operation fee percentage
(define-public (configure-vault-fee-rate (new-fee-percentage uint))
  (begin
    (asserts! (caller-is-contract-owner) ERR-OWNER-ONLY)
    (asserts! (<= new-fee-percentage maximum-fee-percentage) ERR-INVALID-AMOUNT-SPECIFIED)
    (var-set vault-operation-fee-rate new-fee-percentage)
    (print { event: "fee-updated", new-fee: new-fee-percentage })
    (ok true)
  )
)

;; Grant minting authorization to address
(define-public (authorize-token-minter (minter-address principal))
  (begin
    (asserts! (caller-is-contract-owner) ERR-OWNER-ONLY)
    (asserts! (is-valid-principal-address minter-address) ERR-INVALID-PRINCIPAL-ADDRESS)
    (map-set authorized-token-minters minter-address true)
    (print { event: "minter-authorized", address: minter-address })
    (ok true)
  )
)

;; Revoke minting authorization from address
(define-public (revoke-token-minter-authorization (minter-address principal))
  (begin
    (asserts! (caller-is-contract-owner) ERR-OWNER-ONLY)
    (asserts! (is-valid-principal-address minter-address) ERR-INVALID-PRINCIPAL-ADDRESS)
    (map-delete authorized-token-minters minter-address)
    (print { event: "minter-revoked", address: minter-address })
    (ok true)
  )
)

;; Grant auditing authorization to address
(define-public (authorize-vault-auditor (auditor-address principal))
  (begin
    (asserts! (caller-is-contract-owner) ERR-OWNER-ONLY)
    (asserts! (is-valid-principal-address auditor-address) ERR-INVALID-PRINCIPAL-ADDRESS)
    (map-set certified-vault-auditors auditor-address true)
    (print { event: "auditor-authorized", address: auditor-address })
    (ok true)
  )
)

;; Revoke auditing authorization from address
(define-public (revoke-vault-auditor-authorization (auditor-address principal))
  (begin
    (asserts! (caller-is-contract-owner) ERR-OWNER-ONLY)
    (asserts! (is-valid-principal-address auditor-address) ERR-INVALID-PRINCIPAL-ADDRESS)
    (map-delete certified-vault-auditors auditor-address)
    (print { event: "auditor-revoked", address: auditor-address })
    (ok true)
  )
)

;; PRECIOUS METAL TYPE MANAGEMENT

;; Register new precious metal type in system
(define-public (register-precious-metal-type 
  (display-name (string-ascii 50))
  (trading-symbol (string-ascii 10))
  (metal-category uint)
  (purity-percentage uint)
  (decimal-precision uint)
  (initial-price-per-gram uint)
)
  (let
    (
      (new-metal-identifier (+ (var-get registered-metals-counter) u1))
    )
    (asserts! (caller-is-contract-owner) ERR-OWNER-ONLY)
    (asserts! (not (var-get system-pause-status)) ERR-CONTRACT-PAUSED-STATE)
    (asserts! (is-valid-display-name display-name) ERR-INVALID-STRING-INPUT)
    (asserts! (is-valid-trading-symbol trading-symbol) ERR-INVALID-STRING-INPUT)
    (asserts! (is-supported-metal-type metal-category) ERR-INVALID-AMOUNT-SPECIFIED)
    (asserts! (and (>= purity-percentage minimum-purity-threshold) (<= purity-percentage maximum-purity-limit)) ERR-INVALID-AMOUNT-SPECIFIED)
    (asserts! (<= decimal-precision maximum-decimal-places) ERR-INVALID-AMOUNT-SPECIFIED)
    (asserts! (> initial-price-per-gram u0) ERR-INVALID-PRICE-VALUE)
    
    (map-set precious-metal-registry
      { metal-identifier: new-metal-identifier }
      {
        display-name: display-name,
        trading-symbol: trading-symbol,
        metal-category: metal-category,
        purity-percentage: purity-percentage,
        circulating-supply: u0,
        decimal-precision: decimal-precision,
        current-price-per-gram: initial-price-per-gram,
        trading-active-status: true
      }
    )
    (var-set registered-metals-counter new-metal-identifier)
    
    (print { 
      event: "metal-registered", 
      identifier: new-metal-identifier,
      name: display-name,
      symbol: trading-symbol 
    })
    (ok new-metal-identifier)
  )
)

;; Update market price for metal type
(define-public (update-metal-market-price (metal-identifier uint) (new-price-per-gram uint))
  (begin
    (asserts! (caller-is-contract-owner) ERR-OWNER-ONLY)
    (asserts! (not (var-get system-pause-status)) ERR-CONTRACT-PAUSED-STATE)
    (asserts! (metal-type-exists metal-identifier) ERR-METAL-TYPE-NOT-FOUND)
    (asserts! (> new-price-per-gram u0) ERR-INVALID-PRICE-VALUE)
    
    (map-set precious-metal-registry
      { metal-identifier: metal-identifier }
      (merge 
        (unwrap-panic (map-get? precious-metal-registry { metal-identifier: metal-identifier }))
        { current-price-per-gram: new-price-per-gram }
      )
    )
    
    (print { 
      event: "price-updated", 
      metal-id: metal-identifier, 
      new-price: new-price-per-gram 
    })
    (ok true)
  )
)

;; Suspend trading for metal type
(define-public (suspend-metal-trading (metal-identifier uint))
  (begin
    (asserts! (caller-is-contract-owner) ERR-OWNER-ONLY)
    (asserts! (metal-type-exists metal-identifier) ERR-METAL-TYPE-NOT-FOUND)
    
    (map-set precious-metal-registry
      { metal-identifier: metal-identifier }
      (merge 
        (unwrap-panic (map-get? precious-metal-registry { metal-identifier: metal-identifier }))
        { trading-active-status: false }
      )
    )
    
    (print { event: "trading-suspended", metal-id: metal-identifier })
    (ok true)
  )
)

;; Resume trading for metal type
(define-public (resume-metal-trading (metal-identifier uint))
  (begin
    (asserts! (caller-is-contract-owner) ERR-OWNER-ONLY)
    (asserts! (metal-type-exists metal-identifier) ERR-METAL-TYPE-NOT-FOUND)
    
    (map-set precious-metal-registry
      { metal-identifier: metal-identifier }
      (merge 
        (unwrap-panic (map-get? precious-metal-registry { metal-identifier: metal-identifier }))
        { trading-active-status: true }
      )
    )
    
    (print { event: "trading-resumed", metal-id: metal-identifier })
    (ok true)
  )
)

;; PHYSICAL VAULT MANAGEMENT

;; Register new physical storage vault
(define-public (register-physical-vault
  (vault-identifier uint)
  (stored-metal-type uint)
  (physical-weight-reserves uint)
  (storage-facility-location (string-ascii 100))
  (custodian-organization (string-ascii 100))
  (authenticity-certificate-hash (buff 32))
)
  (begin
    (asserts! (or (caller-is-contract-owner) (has-minting-authorization tx-sender)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (not (var-get system-pause-status)) ERR-CONTRACT-PAUSED-STATE)
    (asserts! (is-valid-vault-identifier vault-identifier) ERR-INVALID-VAULT-IDENTIFIER)
    (asserts! (metal-type-exists stored-metal-type) ERR-METAL-TYPE-NOT-FOUND)
    (asserts! (metal-type-is-active stored-metal-type) ERR-METAL-TYPE-SUSPENDED)
    (asserts! (is-valid-positive-amount physical-weight-reserves) ERR-INVALID-AMOUNT-SPECIFIED)
    (asserts! (is-valid-string-input storage-facility-location) ERR-INVALID-STRING-INPUT)
    (asserts! (is-valid-string-input custodian-organization) ERR-INVALID-STRING-INPUT)
    (asserts! (is-valid-certificate-hash authenticity-certificate-hash) ERR-INVALID-BUFFER-LENGTH)
    (asserts! (is-none (map-get? physical-vault-registry { vault-identifier: vault-identifier })) ERR-RESOURCE-ALREADY-EXISTS)
    
    (map-set physical-vault-registry
      { vault-identifier: vault-identifier }
      {
        stored-metal-type: stored-metal-type,
        physical-weight-reserves: physical-weight-reserves,
        storage-facility-location: storage-facility-location,
        custodian-organization: custodian-organization,
        authenticity-certificate-hash: authenticity-certificate-hash,
        last-audit-block-height: block-height,
        vault-operational-status: true
      }
    )
    
    (print { 
      event: "vault-registered", 
      vault-id: vault-identifier,
      metal-type: stored-metal-type,
      weight: physical-weight-reserves 
    })
    (ok true)
  )
)

;; Update vault audit timestamp
(define-public (record-vault-audit-completion (vault-identifier uint))
  (begin
    (asserts! (has-auditing-authorization tx-sender) ERR-AUDITOR-PERMISSION-REQUIRED)
    (asserts! (not (var-get system-pause-status)) ERR-CONTRACT-PAUSED-STATE)
    (asserts! (is-valid-vault-identifier vault-identifier) ERR-INVALID-VAULT-IDENTIFIER)
    (asserts! (is-some (map-get? physical-vault-registry { vault-identifier: vault-identifier })) ERR-VAULT-NOT-FOUND)
    
    (map-set physical-vault-registry
      { vault-identifier: vault-identifier }
      (merge 
        (unwrap-panic (map-get? physical-vault-registry { vault-identifier: vault-identifier }))
        { last-audit-block-height: block-height }
      )
    )
    
    (print { 
      event: "audit-completed", 
      vault-id: vault-identifier, 
      auditor: tx-sender,
      block-height: block-height 
    })
    (ok true)
  )
)

;; Grant user access to specific vault
(define-public (grant-user-vault-access (user-address principal) (vault-identifier uint))
  (begin
    (asserts! (caller-is-contract-owner) ERR-OWNER-ONLY)
    (asserts! (is-valid-principal-address user-address) ERR-INVALID-PRINCIPAL-ADDRESS)
    (asserts! (is-valid-vault-identifier vault-identifier) ERR-INVALID-VAULT-IDENTIFIER)
    (asserts! (is-some (map-get? physical-vault-registry { vault-identifier: vault-identifier })) ERR-VAULT-NOT-FOUND)
    
    (map-set vault-access-permissions { authorized-user: user-address, vault-identifier: vault-identifier } true)
    
    (print { 
      event: "vault-access-granted", 
      user: user-address, 
      vault-id: vault-identifier 
    })
    (ok true)
  )
)

;; Revoke user access to specific vault
(define-public (revoke-user-vault-access (user-address principal) (vault-identifier uint))
  (begin
    (asserts! (caller-is-contract-owner) ERR-OWNER-ONLY)
    (asserts! (is-valid-principal-address user-address) ERR-INVALID-PRINCIPAL-ADDRESS)
    (asserts! (is-valid-vault-identifier vault-identifier) ERR-INVALID-VAULT-IDENTIFIER)
    
    (map-delete vault-access-permissions { authorized-user: user-address, vault-identifier: vault-identifier })
    
    (print { 
      event: "vault-access-revoked", 
      user: user-address, 
      vault-id: vault-identifier 
    })
    (ok true)
  )
)

;; TOKEN MINTING AND BURNING OPERATIONS

;; Mint new tokens for specified metal type
(define-public (mint-precious-metal-tokens (metal-identifier uint) (token-amount uint) (recipient-address principal))
  (let
    (
      (current-recipient-balance (get-user-token-balance metal-identifier recipient-address))
      (current-total-supply (get-total-circulating-supply metal-identifier))
      (calculated-fee-amount (calculate-token-minting-fee token-amount))
      (net-token-amount (- token-amount calculated-fee-amount))
    )
    (asserts! (or (caller-is-contract-owner) (has-minting-authorization tx-sender)) ERR-MINTER-PERMISSION-REQUIRED)
    (asserts! (not (var-get system-pause-status)) ERR-CONTRACT-PAUSED-STATE)
    (asserts! (metal-type-exists metal-identifier) ERR-METAL-TYPE-NOT-FOUND)
    (asserts! (metal-type-is-active metal-identifier) ERR-METAL-TYPE-SUSPENDED)
    (asserts! (is-valid-positive-amount token-amount) ERR-INVALID-AMOUNT-SPECIFIED)
    (asserts! (is-valid-principal-address recipient-address) ERR-INVALID-RECIPIENT-ADDRESS)
    
    ;; Update recipient token balance
    (update-user-balance metal-identifier recipient-address (+ current-recipient-balance net-token-amount))
    
    ;; Update total circulating supply
    (update-circulating-supply metal-identifier (+ current-total-supply token-amount))
    
    ;; Transfer fee to contract owner if applicable
    (if (> calculated-fee-amount u0)
      (update-user-balance metal-identifier contract-deployer 
        (+ (get-user-token-balance metal-identifier contract-deployer) calculated-fee-amount))
      true
    )
    
    (print { 
      event: "tokens-minted", 
      metal-id: metal-identifier, 
      gross-amount: token-amount,
      net-amount: net-token-amount, 
      fee-amount: calculated-fee-amount, 
      recipient: recipient-address,
      minter: tx-sender
    })
    (ok net-token-amount)
  )
)

;; Burn tokens from caller's balance
(define-public (burn-precious-metal-tokens (metal-identifier uint) (token-amount uint))
  (let
    (
      (current-user-balance (get-user-token-balance metal-identifier tx-sender))
      (current-total-supply (get-total-circulating-supply metal-identifier))
    )
    (asserts! (not (var-get system-pause-status)) ERR-CONTRACT-PAUSED-STATE)
    (asserts! (metal-type-exists metal-identifier) ERR-METAL-TYPE-NOT-FOUND)
    (asserts! (is-valid-positive-amount token-amount) ERR-INVALID-AMOUNT-SPECIFIED)
    (asserts! (>= current-user-balance token-amount) ERR-INSUFFICIENT-TOKEN-BALANCE)
    
    ;; Update user token balance
    (update-user-balance metal-identifier tx-sender (- current-user-balance token-amount))
    
    ;; Update total circulating supply
    (update-circulating-supply metal-identifier (- current-total-supply token-amount))
    
    (print { 
      event: "tokens-burned", 
      metal-id: metal-identifier, 
      amount: token-amount, 
      burner: tx-sender 
    })
    (ok true)
  )
)

;; TOKEN TRANSFER OPERATIONS

;; Transfer tokens between addresses
(define-public (transfer-precious-metal-tokens (metal-identifier uint) (token-amount uint) (recipient-address principal))
  (let
    (
      (sender-current-balance (get-user-token-balance metal-identifier tx-sender))
      (recipient-current-balance (get-user-token-balance metal-identifier recipient-address))
    )
    (asserts! (not (var-get system-pause-status)) ERR-CONTRACT-PAUSED-STATE)
    (asserts! (metal-type-exists metal-identifier) ERR-METAL-TYPE-NOT-FOUND)
    (asserts! (metal-type-is-active metal-identifier) ERR-METAL-TYPE-SUSPENDED)
    (asserts! (is-valid-positive-amount token-amount) ERR-INVALID-AMOUNT-SPECIFIED)
    (asserts! (>= sender-current-balance token-amount) ERR-INSUFFICIENT-TOKEN-BALANCE)
    (asserts! (not (is-eq recipient-address tx-sender)) ERR-TRANSFER-TO-SELF-PROHIBITED)
    (asserts! (is-valid-principal-address recipient-address) ERR-INVALID-RECIPIENT-ADDRESS)
    
    ;; Update both balances atomically
    (update-user-balance metal-identifier tx-sender (- sender-current-balance token-amount))
    (update-user-balance metal-identifier recipient-address (+ recipient-current-balance token-amount))
    
    (print { 
      event: "tokens-transferred", 
      metal-id: metal-identifier, 
      amount: token-amount, 
      sender: tx-sender, 
      recipient: recipient-address 
    })
    (ok true)
  )
)

;; Approve spending allowance for another address
(define-public (approve-token-spending (metal-identifier uint) (authorized-spender principal) (allowance-amount uint))
  (begin
    (asserts! (not (var-get system-pause-status)) ERR-CONTRACT-PAUSED-STATE)
    (asserts! (metal-type-exists metal-identifier) ERR-METAL-TYPE-NOT-FOUND)
    (asserts! (not (is-eq authorized-spender tx-sender)) ERR-TRANSFER-TO-SELF-PROHIBITED)
    (asserts! (is-valid-principal-address authorized-spender) ERR-INVALID-PRINCIPAL-ADDRESS)
    ;; Allow zero amount for revoking approval
    (asserts! (>= allowance-amount u0) ERR-INVALID-AMOUNT-SPECIFIED)
    
    (map-set token-spending-allowances 
      { metal-identifier: metal-identifier, token-owner: tx-sender, authorized-spender: authorized-spender }
      allowance-amount
    )
    
    (print { 
      event: "spending-approved", 
      metal-id: metal-identifier, 
      owner: tx-sender, 
      spender: authorized-spender, 
      amount: allowance-amount 
    })
    (ok true)
  )
)

;; Transfer tokens on behalf of another address using allowance
(define-public (transfer-tokens-from-allowance (metal-identifier uint) (token-owner principal) (recipient-address principal) (token-amount uint))
  (let
    (
      (owner-current-balance (get-user-token-balance metal-identifier token-owner))
      (recipient-current-balance (get-user-token-balance metal-identifier recipient-address))
      (current-allowance (get-spending-allowance metal-identifier token-owner tx-sender))
    )
    (asserts! (not (var-get system-pause-status)) ERR-CONTRACT-PAUSED-STATE)
    (asserts! (metal-type-exists metal-identifier) ERR-METAL-TYPE-NOT-FOUND)
    (asserts! (metal-type-is-active metal-identifier) ERR-METAL-TYPE-SUSPENDED)
    (asserts! (is-valid-positive-amount token-amount) ERR-INVALID-AMOUNT-SPECIFIED)
    (asserts! (>= owner-current-balance token-amount) ERR-INSUFFICIENT-TOKEN-BALANCE)
    (asserts! (>= current-allowance token-amount) ERR-ALLOWANCE-EXCEEDED)
    (asserts! (not (is-eq recipient-address token-owner)) ERR-TRANSFER-TO-SELF-PROHIBITED)
    (asserts! (is-valid-principal-address token-owner) ERR-INVALID-PRINCIPAL-ADDRESS)
    (asserts! (is-valid-principal-address recipient-address) ERR-INVALID-RECIPIENT-ADDRESS)
    
    ;; Update balances
    (update-user-balance metal-identifier token-owner (- owner-current-balance token-amount))
    (update-user-balance metal-identifier recipient-address (+ recipient-current-balance token-amount))
    
    ;; Update allowance
    (map-set token-spending-allowances 
      { metal-identifier: metal-identifier, token-owner: token-owner, authorized-spender: tx-sender }
      (- current-allowance token-amount)
    )
    
    (print { 
      event: "tokens-transferred-from-allowance", 
      metal-id: metal-identifier, 
      amount: token-amount, 
      owner: token-owner, 
      recipient: recipient-address, 
      spender: tx-sender 
    })
    (ok true)
  )
)

;; VAULT-BACKED TOKEN OPERATIONS

;; Mint tokens backed by physical vault reserves
(define-public (mint-vault-backed-tokens (vault-identifier uint) (token-amount uint) (recipient-address principal))
  (let
    (
      (vault-details (unwrap! (map-get? physical-vault-registry { vault-identifier: vault-identifier }) ERR-VAULT-NOT-FOUND))
      (stored-metal-type (get stored-metal-type vault-details))
      (available-reserves (get physical-weight-reserves vault-details))
    )
    (asserts! (or (caller-is-contract-owner) (user-has-vault-access tx-sender vault-identifier)) ERR-VAULT-ACCESS-DENIED)
    (asserts! (not (var-get system-pause-status)) ERR-CONTRACT-PAUSED-STATE)
    (asserts! (is-valid-vault-identifier vault-identifier) ERR-INVALID-VAULT-IDENTIFIER)
    (asserts! (is-valid-positive-amount token-amount) ERR-INVALID-AMOUNT-SPECIFIED)
    (asserts! (is-valid-principal-address recipient-address) ERR-INVALID-PRINCIPAL-ADDRESS)
    (asserts! (get vault-operational-status vault-details) ERR-VAULT-INACTIVE-STATUS)
    (asserts! (>= available-reserves token-amount) ERR-INSUFFICIENT-VAULT-RESERVES)
    
    ;; Update vault physical reserves
    (map-set physical-vault-registry
      { vault-identifier: vault-identifier }
      (merge vault-details { physical-weight-reserves: (- available-reserves token-amount) })
    )
    
    ;; Mint corresponding tokens
    (try! (mint-precious-metal-tokens stored-metal-type token-amount recipient-address))
    
    (print { 
      event: "vault-backed-tokens-minted", 
      vault-id: vault-identifier, 
      metal-id: stored-metal-type, 
      amount: token-amount, 
      recipient: recipient-address,
      operator: tx-sender
    })
    (ok true)
  )
)

;; CONTRACT INITIALIZATION

;; Initialize contract with deployer as primary administrator
(map-set authorized-token-minters contract-deployer true)
(map-set certified-vault-auditors contract-deployer true)