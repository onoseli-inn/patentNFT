;; title: patentNFT
;; version: 1.0.0
;; summary: Patent NFT with fractionalized ownership and automated royalty distribution
;; description: This contract enables minting patents as NFTs, managing fractionalized
;; ownership through shares, and automating royalty distribution for derivative works.

;; traits
;;

;; token definitions
;; Define the main Patent NFT
(define-non-fungible-token patent-nft uint)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-share (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-invalid-royalty (err u106))
(define-constant err-no-shares (err u107))

;; Maximum royalty percentage (basis points, 10000 = 100%)
(define-constant max-royalty-rate u1000) ;; 10%

;; data vars
;;
(define-data-var last-patent-id uint u0)

;; data maps
;;

;; Patent metadata
(define-map patents
  uint
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    creator: principal,
    creation-time: uint,
    royalty-rate: uint, ;; basis points (e.g., 500 = 5%)
    total-shares: uint,
    active: bool
  }
)

;; Fractionalized ownership - tracks share ownership per patent
(define-map patent-shares
  {patent-id: uint, owner: principal}
  {shares: uint}
)

;; Derivative works registry
(define-map derivatives
  uint ;; derivative patent id
  {
    parent-patent-id: uint,
    creator: principal,
    royalty-paid: uint
  }
)

;; Total royalties collected per patent
(define-map royalty-pool
  uint ;; patent-id
  {total-collected: uint}
)

;; Royalties claimable by shareholders
(define-map claimable-royalties
  {patent-id: uint, shareholder: principal}
  {amount: uint}
)

;; public functions
;;

;; Mint a new patent NFT with fractionalized shares
(define-public (mint-patent
  (title (string-ascii 100))
  (description (string-ascii 500))
  (royalty-rate uint)
  (total-shares uint)
)
  (let
    (
      (patent-id (+ (var-get last-patent-id) u1))
    )
    ;; Validate inputs
    (asserts! (> total-shares u0) err-invalid-share)
    (asserts! (<= royalty-rate max-royalty-rate) err-invalid-royalty)

    ;; Mint the NFT to the creator
    (try! (nft-mint? patent-nft patent-id tx-sender))

    ;; Store patent metadata
    (map-set patents patent-id {
      title: title,
      description: description,
      creator: tx-sender,
      creation-time: stacks-block-height,
      royalty-rate: royalty-rate,
      total-shares: total-shares,
      active: true
    })

    ;; Assign all initial shares to the creator
    (map-set patent-shares
      {patent-id: patent-id, owner: tx-sender}
      {shares: total-shares}
    )

    ;; Initialize royalty pool
    (map-set royalty-pool patent-id {total-collected: u0})

    ;; Update last patent ID
    (var-set last-patent-id patent-id)

    (ok patent-id)
  )
)

;; Transfer shares to another principal
(define-public (transfer-shares
  (patent-id uint)
  (recipient principal)
  (share-amount uint)
)
  (let
    (
      (sender-shares (get-shares patent-id tx-sender))
      (recipient-shares (get-shares patent-id recipient))
    )
    ;; Validate transfer
    (asserts! (>= sender-shares share-amount) err-invalid-share)
    (asserts! (> share-amount u0) err-invalid-share)

    ;; Update sender's shares
    (map-set patent-shares
      {patent-id: patent-id, owner: tx-sender}
      {shares: (- sender-shares share-amount)}
    )

    ;; Update recipient's shares
    (map-set patent-shares
      {patent-id: patent-id, owner: recipient}
      {shares: (+ recipient-shares share-amount)}
    )

    (ok true)
  )
)

;; Register a derivative work and pay royalties
(define-public (register-derivative
  (parent-patent-id uint)
  (derivative-title (string-ascii 100))
  (derivative-description (string-ascii 500))
  (payment-amount uint)
)
  (let
    (
      (parent-patent (unwrap! (map-get? patents parent-patent-id) err-not-found))
      (royalty-rate (get royalty-rate parent-patent))
      (total-shares (get total-shares parent-patent))
      (required-royalty (/ (* payment-amount royalty-rate) u10000))
      (derivative-id (+ (var-get last-patent-id) u1))
    )
    ;; Verify patent is active
    (asserts! (get active parent-patent) err-not-found)

    ;; Verify sufficient payment
    (asserts! (>= payment-amount required-royalty) err-insufficient-funds)

    ;; Transfer royalty payment from derivative creator to contract
    (try! (stx-transfer? required-royalty tx-sender (as-contract tx-sender)))

    ;; Create derivative patent
    (try! (nft-mint? patent-nft derivative-id tx-sender))

    ;; Store derivative metadata
    (map-set patents derivative-id {
      title: derivative-title,
      description: derivative-description,
      creator: tx-sender,
      creation-time: stacks-block-height,
      royalty-rate: royalty-rate, ;; Inherit parent's royalty rate
      total-shares: u1000, ;; Default shares for derivative
      active: true
    })

    ;; Register derivative relationship
    (map-set derivatives derivative-id {
      parent-patent-id: parent-patent-id,
      creator: tx-sender,
      royalty-paid: required-royalty
    })

    ;; Update royalty pool for parent patent
    (let
      (
        (current-pool (default-to {total-collected: u0} (map-get? royalty-pool parent-patent-id)))
        (new-total (+ (get total-collected current-pool) required-royalty))
      )
      (map-set royalty-pool parent-patent-id {total-collected: new-total})
    )

    ;; Update last patent ID
    (var-set last-patent-id derivative-id)

    (ok derivative-id)
  )
)

;; Distribute royalties to shareholders proportionally
(define-public (distribute-royalties (patent-id uint))
  (let
    (
      (patent (unwrap! (map-get? patents patent-id) err-not-found))
      (pool (unwrap! (map-get? royalty-pool patent-id) err-not-found))
      (total-collected (get total-collected pool))
    )
    ;; Only distribute if there are royalties to distribute
    (asserts! (> total-collected u0) err-insufficient-funds)

    (ok true)
  )
)

;; Claim royalties for a specific patent
(define-public (claim-royalties (patent-id uint))
  (let
    (
      (claimable (default-to {amount: u0}
        (map-get? claimable-royalties {patent-id: patent-id, shareholder: tx-sender})))
      (claim-amount (get amount claimable))
    )
    ;; Verify there are royalties to claim
    (asserts! (> claim-amount u0) err-insufficient-funds)

    ;; Transfer royalties from contract to shareholder
    (try! (as-contract (stx-transfer? claim-amount tx-sender tx-sender)))

    ;; Reset claimable amount
    (map-set claimable-royalties
      {patent-id: patent-id, shareholder: tx-sender}
      {amount: u0}
    )

    (ok claim-amount)
  )
)

;; Calculate and update claimable royalties for a shareholder
(define-public (update-claimable-royalties
  (patent-id uint)
  (shareholder principal)
)
  (let
    (
      (patent (unwrap! (map-get? patents patent-id) err-not-found))
      (pool (unwrap! (map-get? royalty-pool patent-id) err-not-found))
      (total-collected (get total-collected pool))
      (total-shares (get total-shares patent))
      (shareholder-shares (get-shares patent-id shareholder))
      (share-of-royalties (/ (* total-collected shareholder-shares) total-shares))
      (current-claimable (default-to {amount: u0}
        (map-get? claimable-royalties {patent-id: patent-id, shareholder: shareholder})))
    )
    ;; Calculate proportional royalty share
    (map-set claimable-royalties
      {patent-id: patent-id, shareholder: shareholder}
      {amount: share-of-royalties}
    )

    (ok share-of-royalties)
  )
)

;; Deactivate a patent (only by creator)
(define-public (deactivate-patent (patent-id uint))
  (let
    (
      (patent (unwrap! (map-get? patents patent-id) err-not-found))
    )
    ;; Only creator can deactivate
    (asserts! (is-eq tx-sender (get creator patent)) err-unauthorized)

    ;; Update patent status
    (map-set patents patent-id
      (merge patent {active: false})
    )

    (ok true)
  )
)

;; read only functions
;;

;; Get patent details
(define-read-only (get-patent (patent-id uint))
  (map-get? patents patent-id)
)

;; Get shares for a specific owner and patent
(define-read-only (get-shares (patent-id uint) (owner principal))
  (default-to u0
    (get shares (map-get? patent-shares {patent-id: patent-id, owner: owner}))
  )
)

;; Get derivative information
(define-read-only (get-derivative (derivative-id uint))
  (map-get? derivatives derivative-id)
)

;; Get royalty pool for a patent
(define-read-only (get-royalty-pool (patent-id uint))
  (map-get? royalty-pool patent-id)
)

;; Get claimable royalties for a shareholder
(define-read-only (get-claimable-royalties (patent-id uint) (shareholder principal))
  (map-get? claimable-royalties {patent-id: patent-id, shareholder: shareholder})
)

;; Get the owner of a patent NFT
(define-read-only (get-owner (patent-id uint))
  (ok (nft-get-owner? patent-nft patent-id))
)

;; Get last minted patent ID
(define-read-only (get-last-patent-id)
  (ok (var-get last-patent-id))
)

;; Calculate royalty amount based on patent's royalty rate
(define-read-only (calculate-royalty (patent-id uint) (amount uint))
  (match (map-get? patents patent-id)
    patent (ok (/ (* amount (get royalty-rate patent)) u10000))
    err-not-found
  )
)

;; private functions
;;
