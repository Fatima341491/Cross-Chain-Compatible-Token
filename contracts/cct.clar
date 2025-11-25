;; Cross-Chain Compatible Token (CCT)
;; A SIP-010 compliant fungible token with cross-chain bridge capabilities

;; Define the SIP-010 trait locally
(define-trait sip-010-trait
  (
    (transfer (uint principal principal (optional (buff 34))) (response bool uint))
    (get-name () (response (string-ascii 32) uint))
    (get-symbol () (response (string-ascii 10) uint))
    (get-decimals () (response uint uint))
    (get-balance (principal) (response uint uint))
    (get-total-supply () (response uint uint))
    (get-token-uri () (response (optional (string-utf8 256)) uint))
  )
)

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INSUFFICIENT_BALANCE (err u101))
(define-constant ERR_INVALID_AMOUNT (err u102))
(define-constant ERR_BRIDGE_PAUSED (err u103))
(define-constant ERR_INVALID_BRIDGE (err u104))
(define-constant ERR_ALREADY_EXISTS (err u105))
(define-constant ERR_NOT_FOUND (err u106))
(define-constant ERR_INVALID_PRINCIPAL (err u107))

;; Token Configuration
(define-fungible-token cross-chain-token u1000000000000000)

;; Data Variables
(define-data-var token-name (string-ascii 32) "CrossChainToken")
(define-data-var token-symbol (string-ascii 10) "CCT")
(define-data-var token-decimals uint u6)
(define-data-var token-uri (optional (string-utf8 256)) none)
(define-data-var bridge-paused bool false)

;; Bridge Data Maps
(define-map authorized-bridges principal bool)
(define-map bridge-transactions 
  { tx-hash: (buff 32), target-chain: uint }
  { 
    sender: principal,
    recipient: (buff 64),
    amount: uint,
    timestamp: uint,
    completed: bool
  }
)

(define-map incoming-bridge-transactions
  { tx-hash: (buff 32), source-chain: uint }
  {
    recipient: principal,
    amount: uint,
    timestamp: uint,
    processed: bool
  }
)

;; Bridge nonce for tracking
(define-data-var bridge-nonce uint u0)

;; Private helper functions for validation

(define-private (is-valid-principal (address principal))
  (not (is-eq address (as-contract tx-sender)))
)

;; Read-only functions

(define-read-only (get-name)
  (ok (var-get token-name))
)

(define-read-only (get-symbol)
  (ok (var-get token-symbol))
)

(define-read-only (get-decimals)
  (ok (var-get token-decimals))
)

(define-read-only (get-balance (account principal))
  (ok (ft-get-balance cross-chain-token account))
)

(define-read-only (get-total-supply)
  (ok (ft-get-supply cross-chain-token))
)

(define-read-only (get-token-uri)
  (ok (var-get token-uri))
)

(define-read-only (is-bridge-authorized (bridge principal))
  (default-to false (map-get? authorized-bridges bridge))
)

(define-read-only (is-bridge-paused)
  (ok (var-get bridge-paused))
)

(define-read-only (get-bridge-transaction (tx-hash (buff 32)) (target-chain uint))
  (map-get? bridge-transactions { tx-hash: tx-hash, target-chain: target-chain })
)

(define-read-only (get-incoming-transaction (tx-hash (buff 32)) (source-chain uint))
  (map-get? incoming-bridge-transactions { tx-hash: tx-hash, source-chain: source-chain })
)

;; Public functions

(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
  (begin
    (asserts! (or (is-eq tx-sender sender) (is-eq contract-caller sender)) ERR_UNAUTHORIZED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (is-valid-principal recipient) ERR_INVALID_PRINCIPAL)
    (try! (ft-transfer? cross-chain-token amount sender recipient))
    (match memo to-print (print to-print) 0x)
    (ok true)
  )
)

(define-public (mint (amount uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (is-valid-principal recipient) ERR_INVALID_PRINCIPAL)
    (ft-mint? cross-chain-token amount recipient)
  )
)

(define-public (burn (amount uint) (owner principal))
  (begin
    (asserts! (or (is-eq tx-sender owner) (is-eq tx-sender CONTRACT_OWNER)) ERR_UNAUTHORIZED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (ft-burn? cross-chain-token amount owner)
  )
)

;; Bridge Management Functions

(define-public (authorize-bridge (bridge principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (is-valid-principal bridge) ERR_INVALID_PRINCIPAL)
    (ok (map-set authorized-bridges bridge true))
  )
)

(define-public (revoke-bridge (bridge principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (is-valid-principal bridge) ERR_INVALID_PRINCIPAL)
    (ok (map-set authorized-bridges bridge false))
  )
)

(define-public (toggle-bridge-pause)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (ok (var-set bridge-paused (not (var-get bridge-paused))))
  )
)

;; Cross-Chain Bridge Functions

(define-public (bridge-out (amount uint) (destination-chain uint) (recipient (buff 64)))
  (let
    (
      (nonce-value (var-get bridge-nonce))
      (tx-hash (sha256 (concat 
                        (concat (unwrap-panic (to-consensus-buff? tx-sender)) 
                                (unwrap-panic (to-consensus-buff? amount))) 
                        (unwrap-panic (to-consensus-buff? nonce-value)))))
    )
    (asserts! (not (var-get bridge-paused)) ERR_BRIDGE_PAUSED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (> destination-chain u0) ERR_INVALID_AMOUNT)
    (asserts! (> (len recipient) u0) ERR_INVALID_PRINCIPAL)
    (asserts! (is-none (map-get? bridge-transactions { tx-hash: tx-hash, target-chain: destination-chain })) ERR_ALREADY_EXISTS)
    
    ;; Burn tokens from sender
    (try! (ft-burn? cross-chain-token amount tx-sender))
    
    ;; Record bridge transaction
    (map-set bridge-transactions
      { tx-hash: tx-hash, target-chain: destination-chain }
      {
        sender: tx-sender,
        recipient: recipient,
        amount: amount,
        timestamp: block-height,
        completed: true
      }
    )
    
    ;; Increment nonce
    (var-set bridge-nonce (+ nonce-value u1))
    
    (print {
      event: "bridge-out",
      tx-hash: tx-hash,
      sender: tx-sender,
      recipient: recipient,
      amount: amount,
      destination-chain: destination-chain
    })
    
    (ok tx-hash)
  )
)

(define-public (bridge-in (amount uint) (recipient principal) (source-chain uint) (source-tx-hash (buff 32)))
  (begin
    (asserts! (not (var-get bridge-paused)) ERR_BRIDGE_PAUSED)
    (asserts! (is-bridge-authorized tx-sender) ERR_INVALID_BRIDGE)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (is-valid-principal recipient) ERR_INVALID_PRINCIPAL)
    (asserts! (> source-chain u0) ERR_INVALID_AMOUNT)
    (asserts! (> (len source-tx-hash) u0) ERR_INVALID_AMOUNT)
    (asserts! (is-none (map-get? incoming-bridge-transactions { tx-hash: source-tx-hash, source-chain: source-chain })) ERR_ALREADY_EXISTS)
    
    ;; Mint tokens to recipient
    (try! (ft-mint? cross-chain-token amount recipient))
    
    ;; Record incoming transaction
    (map-set incoming-bridge-transactions
      { tx-hash: source-tx-hash, source-chain: source-chain }
      {
        recipient: recipient,
        amount: amount,
        timestamp: block-height,
        processed: true
      }
    )
    
    (print {
      event: "bridge-in",
      source-tx-hash: source-tx-hash,
      recipient: recipient,
      amount: amount,
      source-chain: source-chain
    })
    
    (ok true)
  )
)

;; Administrative Functions

(define-public (set-token-uri (new-uri (optional (string-utf8 256))))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (match new-uri
      uri-value (var-set token-uri (some uri-value))
      (var-set token-uri none)
    )
    (ok true)
  )
)

;; Initialize contract with initial supply to owner
(begin
  (try! (ft-mint? cross-chain-token u1000000000000 CONTRACT_OWNER))
)