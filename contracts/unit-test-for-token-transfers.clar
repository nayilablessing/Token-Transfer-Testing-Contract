(define-fungible-token test-token)

(define-data-var contract-owner principal tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-insufficient-balance (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-not-authorized (err u103))
(define-constant err-contract-paused (err u104))
(define-constant err-timelock-not-expired (err u105))
(define-constant err-timelock-not-found (err u106))
(define-constant err-batch-transfer-failed (err u107))

(define-data-var token-name (string-ascii 32) "TEST")
(define-data-var token-symbol (string-ascii 10) "TST")
(define-data-var token-decimals uint u6)
(define-data-var token-uri (optional (string-utf8 256)) none)
(define-data-var total-supply uint u0)
(define-data-var contract-paused bool false)
(define-data-var timelock-counter uint u0)
(define-data-var pending-owner (optional principal) none)

(define-map allowances 
    { owner: principal, spender: principal } 
    { amount: uint })

(define-map timelocks
    { id: uint }
    { sender: principal, recipient: principal, amount: uint, unlock-time: uint })

(define-public (initialize (name (string-ascii 32)) 
                         (symbol (string-ascii 10)) 
                         (decimals uint)
                         (uri (optional (string-utf8 256))))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) err-owner-only)
        (var-set token-name name)
        (var-set token-symbol symbol)
        (var-set token-decimals decimals)
        (var-set token-uri uri)
        (ok true)))

(define-public (mint (amount uint) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) err-owner-only)
        (asserts! (> amount u0) err-invalid-amount)
        (try! (ft-mint? test-token amount recipient))
        (var-set total-supply (+ (var-get total-supply) amount))
        (ok true)))

(define-public (transfer (amount uint) (sender principal) (recipient principal))
    (begin
        (asserts! (not (var-get contract-paused)) err-contract-paused)
        (asserts! (is-eq tx-sender sender) err-owner-only)
        (asserts! (> amount u0) err-invalid-amount)
        (try! (ft-transfer? test-token amount sender recipient))
        (ok true)))

(define-public (burn (amount uint) (owner principal))
    (begin
        (asserts! (is-eq tx-sender owner) err-owner-only)
        (asserts! (> amount u0) err-invalid-amount)
        (try! (ft-burn? test-token amount owner))
        (var-set total-supply (- (var-get total-supply) amount))
        (ok true)))

(define-read-only (get-name)
    (ok (var-get token-name)))

(define-read-only (get-symbol)
    (ok (var-get token-symbol)))

(define-read-only (get-decimals)
    (ok (var-get token-decimals)))

(define-read-only (get-token-uri)
    (ok (var-get token-uri)))

(define-read-only (get-total-supply)
    (ok (var-get total-supply)))

(define-read-only (get-balance (owner principal))
    (ok (ft-get-balance test-token owner)))

(define-read-only (get-token-balance (who principal))
    (ok (ft-get-balance test-token who)))

(define-public (approve (spender principal) (amount uint))
    (begin
        (asserts! (not (is-eq tx-sender spender)) err-invalid-amount)
        (map-set allowances 
            { owner: tx-sender, spender: spender } 
            { amount: amount })
        (ok true)))

(define-public (transfer-from (amount uint) (owner principal) (recipient principal))
    (let ((current-allowance (default-to u0 (get amount (map-get? allowances { owner: owner, spender: tx-sender })))))
        (begin
            (asserts! (not (var-get contract-paused)) err-contract-paused)
            (asserts! (>= current-allowance amount) err-not-authorized)
            (asserts! (> amount u0) err-invalid-amount)
            (try! (ft-transfer? test-token amount owner recipient))
            (map-set allowances 
                { owner: owner, spender: tx-sender } 
                { amount: (- current-allowance amount) })
            (ok true))))

(define-read-only (get-allowance (owner principal) (spender principal))
    (ok (default-to u0 (get amount (map-get? allowances { owner: owner, spender: spender })))))

(define-public (pause-contract)
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) err-owner-only)
        (var-set contract-paused true)
        (ok true)))

(define-public (unpause-contract)
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) err-owner-only)
        (var-set contract-paused false)
        (ok true)))

(define-read-only (is-paused)
    (ok (var-get contract-paused)))

(define-read-only (get-owner)
    (ok (var-get contract-owner)))

(define-read-only (get-pending-owner)
    (ok (var-get pending-owner)))

(define-public (propose-owner (new-owner principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) err-owner-only)
        (var-set pending-owner (some new-owner))
        (ok true)))

(define-public (accept-ownership)
    (let ((po (var-get pending-owner)))
        (begin
            (asserts! (is-some po) err-not-authorized)
            (asserts! (is-eq tx-sender (unwrap! po err-not-authorized)) err-not-authorized)
            (var-set contract-owner tx-sender)
            (var-set pending-owner none)
            (ok true))))

(define-public (create-timelock (recipient principal) (amount uint) (unlock-blocks uint))
    (let ((timelock-id (var-get timelock-counter))
          (unlock-time (+ stacks-block-height unlock-blocks)))
        (begin
            (asserts! (> amount u0) err-invalid-amount)
            (asserts! (> unlock-blocks u0) err-invalid-amount)
            (try! (ft-transfer? test-token amount tx-sender (as-contract tx-sender)))
            (map-set timelocks
                { id: timelock-id }
                { sender: tx-sender, recipient: recipient, amount: amount, unlock-time: unlock-time })
            (var-set timelock-counter (+ timelock-id u1))
            (ok timelock-id))))

(define-public (claim-timelock (timelock-id uint))
    (let ((timelock-data (unwrap! (map-get? timelocks { id: timelock-id }) err-timelock-not-found)))
        (begin
            (asserts! (>= stacks-block-height (get unlock-time timelock-data)) err-timelock-not-expired)
            (asserts! (is-eq tx-sender (get recipient timelock-data)) err-not-authorized)
            (try! (as-contract (ft-transfer? test-token (get amount timelock-data) tx-sender (get recipient timelock-data))))
            (map-delete timelocks { id: timelock-id })
            (ok true))))

(define-read-only (get-timelock (timelock-id uint))
    (map-get? timelocks { id: timelock-id }))

(define-read-only (get-timelock-status (timelock-id uint))
    (match (map-get? timelocks { id: timelock-id })
        timelock-data (ok { 
            expired: (>= stacks-block-height (get unlock-time timelock-data)),
            blocks-remaining: (if (>= stacks-block-height (get unlock-time timelock-data)) 
                u0 
                (- (get unlock-time timelock-data) stacks-block-height)) })
        err-timelock-not-found))

(define-private (transfer-to-recipient (recipient-data { recipient: principal, amount: uint }))
    (ft-transfer? test-token (get amount recipient-data) tx-sender (get recipient recipient-data)))

(define-public (batch-transfer (recipients (list 200 { recipient: principal, amount: uint })))
    (begin
        (asserts! (not (var-get contract-paused)) err-contract-paused)
        (match (fold transfer-to-recipient-iter recipients (ok u0))
            success (ok success)
            error err-batch-transfer-failed)))

(define-private (transfer-to-recipient-iter (recipient-data { recipient: principal, amount: uint }) (previous-result (response uint uint)))
    (match previous-result
        success-value 
            (match (transfer-to-recipient recipient-data)
                transfer-success (ok (+ success-value u1))
                transfer-error (err transfer-error))
        error-value (err error-value)))
