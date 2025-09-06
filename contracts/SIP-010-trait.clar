;; SIP-010 Fungible Token Trait
;; Standard interface for fungible tokens on Stacks

(define-trait sip-010-trait
  (
    ;; Transfer tokens from sender to recipient
    (transfer (uint principal principal (optional (buff 34))) (response bool uint))
    
    ;; Get human-readable name of the token
    (get-name () (response (string-ascii 32) uint))
    
    ;; Get ticker symbol of the token  
    (get-symbol () (response (string-ascii 32) uint))
    
    ;; Get number of decimal places
    (get-decimals () (response uint uint))
    
    ;; Get balance of specified principal
    (get-balance (principal) (response uint uint))
    
    ;; Get total supply of tokens
    (get-total-supply () (response uint uint))
    
    ;; Get URI for token metadata
    (get-token-uri () (response (optional (string-utf8 256)) uint))
  )
)