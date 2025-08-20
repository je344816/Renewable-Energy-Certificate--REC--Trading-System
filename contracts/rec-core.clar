;; REC Core Contract
;; Manages renewable energy certificates, their properties, and ownership

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-CERTIFICATE-NOT-FOUND (err u101))
(define-constant ERR-CERTIFICATE-RETIRED (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-INVALID-DATE (err u104))
(define-constant ERR-INVALID-ENERGY-TYPE (err u105))

;; Data Variables
(define-data-var next-certificate-id uint u1)
(define-data-var contract-paused bool false)

;; Data Maps
(define-map certificates
  { certificate-id: uint }
  {
    owner: principal,
    energy-type: (string-ascii 20),
    generation-facility: (string-ascii 50),
    generation-date: uint,
    mwh-amount: uint,
    vintage-year: uint,
    is-retired: bool,
    retirement-date: (optional uint),
    retirement-reason: (optional (string-ascii 100)),
    created-at: uint,
    metadata-uri: (optional (string-ascii 200))
  }
)

(define-map certificate-balances
  { owner: principal, certificate-id: uint }
  { balance: uint }
)

(define-map authorized-issuers
  { issuer: principal }
  { authorized: bool }
)

;; Read-only functions
(define-read-only (get-certificate (certificate-id uint))
  (map-get? certificates { certificate-id: certificate-id })
)

(define-read-only (get-certificate-balance (owner principal) (certificate-id uint))
  (default-to u0 (get balance (map-get? certificate-balances { owner: owner, certificate-id: certificate-id })))
)

(define-read-only (is-certificate-retired (certificate-id uint))
  (match (map-get? certificates { certificate-id: certificate-id })
    certificate (get is-retired certificate)
    false
  )
)

(define-read-only (get-next-certificate-id)
  (var-get next-certificate-id)
)

(define-read-only (is-authorized-issuer (issuer principal))
  (default-to false (get authorized (map-get? authorized-issuers { issuer: issuer })))
)

(define-read-only (is-contract-paused)
  (var-get contract-paused)
)

;; Private functions
(define-private (is-valid-energy-type (energy-type (string-ascii 20)))
  (or
    (is-eq energy-type "SOLAR")
    (is-eq energy-type "WIND")
    (is-eq energy-type "HYDRO")
    (is-eq energy-type "BIOMASS")
    (is-eq energy-type "GEOTHERMAL")
  )
)

(define-private (is-valid-date (date uint))
  (and (> date u0) (<= date (+ block-height u52560))) ;; Roughly 1 year from current block
)

;; Public functions
(define-public (issue-certificate
  (recipient principal)
  (energy-type (string-ascii 20))
  (generation-facility (string-ascii 50))
  (generation-date uint)
  (mwh-amount uint)
  (vintage-year uint)
  (metadata-uri (optional (string-ascii 200)))
)
  (let (
    (certificate-id (var-get next-certificate-id))
    (current-block block-height)
  )
    ;; Validate inputs
    (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-authorized-issuer tx-sender)) ERR-NOT-AUTHORIZED)
    (asserts! (> mwh-amount u0) ERR-INVALID-AMOUNT)
    (asserts! (is-valid-energy-type energy-type) ERR-INVALID-ENERGY-TYPE)
    (asserts! (is-valid-date generation-date) ERR-INVALID-DATE)
    (asserts! (> vintage-year u2000) ERR-INVALID-DATE)

    ;; Create certificate
    (map-set certificates
      { certificate-id: certificate-id }
      {
        owner: recipient,
        energy-type: energy-type,
        generation-facility: generation-facility,
        generation-date: generation-date,
        mwh-amount: mwh-amount,
        vintage-year: vintage-year,
        is-retired: false,
        retirement-date: none,
        retirement-reason: none,
        created-at: current-block,
        metadata-uri: metadata-uri
      }
    )

    ;; Set initial balance
    (map-set certificate-balances
      { owner: recipient, certificate-id: certificate-id }
      { balance: mwh-amount }
    )

    ;; Increment certificate ID
    (var-set next-certificate-id (+ certificate-id u1))

    ;; Print event
    (print {
      event: "certificate-issued",
      certificate-id: certificate-id,
      recipient: recipient,
      energy-type: energy-type,
      mwh-amount: mwh-amount,
      vintage-year: vintage-year
    })

    (ok certificate-id)
  )
)

(define-public (retire-certificate
  (certificate-id uint)
  (amount uint)
  (retirement-reason (string-ascii 100))
)
  (let (
    (certificate (unwrap! (map-get? certificates { certificate-id: certificate-id }) ERR-CERTIFICATE-NOT-FOUND))
    (current-balance (get-certificate-balance tx-sender certificate-id))
    (current-block block-height)
  )
    ;; Validate retirement
    (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (not (get is-retired certificate)) ERR-CERTIFICATE-RETIRED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (>= current-balance amount) ERR-INVALID-AMOUNT)

    ;; Update certificate if fully retiring
    (if (is-eq amount (get mwh-amount certificate))
      (map-set certificates
        { certificate-id: certificate-id }
        (merge certificate {
          is-retired: true,
          retirement-date: (some current-block),
          retirement-reason: (some retirement-reason)
        })
      )
      true ;; Partial retirement - certificate remains active
    )

    ;; Update balance
    (map-set certificate-balances
      { owner: tx-sender, certificate-id: certificate-id }
      { balance: (- current-balance amount) }
    )

    ;; Print event
    (print {
      event: "certificate-retired",
      certificate-id: certificate-id,
      owner: tx-sender,
      amount: amount,
      retirement-reason: retirement-reason,
      fully-retired: (is-eq amount (get mwh-amount certificate))
    })

    (ok true)
  )
)

(define-public (transfer-certificate
  (certificate-id uint)
  (amount uint)
  (recipient principal)
)
  (let (
    (certificate (unwrap! (map-get? certificates { certificate-id: certificate-id }) ERR-CERTIFICATE-NOT-FOUND))
    (sender-balance (get-certificate-balance tx-sender certificate-id))
    (recipient-balance (get-certificate-balance recipient certificate-id))
  )
    ;; Validate transfer
    (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (not (get is-retired certificate)) ERR-CERTIFICATE-RETIRED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (>= sender-balance amount) ERR-INVALID-AMOUNT)

    ;; Update balances
    (map-set certificate-balances
      { owner: tx-sender, certificate-id: certificate-id }
      { balance: (- sender-balance amount) }
    )

    (map-set certificate-balances
      { owner: recipient, certificate-id: certificate-id }
      { balance: (+ recipient-balance amount) }
    )

    ;; Update certificate owner if full transfer
    (if (is-eq amount sender-balance)
      (map-set certificates
        { certificate-id: certificate-id }
        (merge certificate { owner: recipient })
      )
      true
    )

    ;; Print event
    (print {
      event: "certificate-transferred",
      certificate-id: certificate-id,
      from: tx-sender,
      to: recipient,
      amount: amount
    })

    (ok true)
  )
)

;; Admin functions
(define-public (authorize-issuer (issuer principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-set authorized-issuers { issuer: issuer } { authorized: true })
    (print { event: "issuer-authorized", issuer: issuer })
    (ok true)
  )
)

(define-public (revoke-issuer (issuer principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-set authorized-issuers { issuer: issuer } { authorized: false })
    (print { event: "issuer-revoked", issuer: issuer })
    (ok true)
  )
)

(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set contract-paused true)
    (print { event: "contract-paused" })
    (ok true)
  )
)

(define-public (unpause-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set contract-paused false)
    (print { event: "contract-unpaused" })
    (ok true)
  )
)
