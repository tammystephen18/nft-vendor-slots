;; NFT Vendor Booth Slots Contract
;; Tokenizes vendor booth spaces for events with verifiable ownership rights

;; NFT definition for vendor booths
(define-non-fungible-token vendor-booth uint)

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-not-authorized (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-booth-not-available (err u105))
(define-constant err-invalid-price (err u106))
(define-constant err-event-not-found (err u107))
(define-constant err-booth-inactive (err u108))
(define-constant err-transfer-failed (err u109))
(define-constant err-invalid-dimensions (err u110))
(define-constant err-organizer-only (err u111))

;; Data Variables
(define-data-var booth-id-nonce uint u0)
(define-data-var event-id-nonce uint u0)
(define-data-var platform-fee-percentage uint u250)
(define-data-var total-booths-minted uint u0)
(define-data-var total-events-created uint u0)

;; Data Maps
(define-map booth-metadata
  uint
  {
    event-id: uint,
    booth-number: (string-ascii 20),
    location: (string-ascii 50),
    width-feet: uint,
    depth-feet: uint,
    price: uint,
    is-active: bool,
    is-occupied: bool,
    created-at: uint
  }
)

(define-map booth-owners
  uint
  principal
)

(define-map event-info
  uint
  {
    name: (string-ascii 100),
    organizer: principal,
    venue: (string-ascii 100),
    start-date: uint,
    end-date: uint,
    total-booths: uint,
    is-active: bool,
    created-at: uint
  }
)

(define-map organizer-permissions
  principal
  bool
)

(define-map booth-pricing
  { event-id: uint, booth-id: uint }
  uint
)

(define-map event-booth-count
  uint
  uint
)

(define-map vendor-booth-history
  { vendor: principal, booth-id: uint }
  { purchased-at: uint, price-paid: uint }
)

(define-map booth-availability
  uint
  bool
)

;; Private Functions

(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (is-organizer (account principal))
  (default-to false (map-get? organizer-permissions account))
)

(define-private (calculate-platform-fee (amount uint))
  (/ (* amount (var-get platform-fee-percentage)) u10000)
)

(define-private (validate-booth-dimensions (width uint) (depth uint))
  (and (> width u0) (> depth u0) (<= width u100) (<= depth u100))
)

;; Read-Only Functions

(define-read-only (get-booth-metadata (booth-id uint))
  (map-get? booth-metadata booth-id)
)

(define-read-only (get-booth-owner (booth-id uint))
  (ok (nft-get-owner? vendor-booth booth-id))
)

(define-read-only (get-event-info (event-id uint))
  (map-get? event-info event-id)
)

(define-read-only (get-booth-price (event-id uint) (booth-id uint))
  (ok (map-get? booth-pricing { event-id: event-id, booth-id: booth-id }))
)

(define-read-only (is-booth-available (booth-id uint))
  (default-to false (map-get? booth-availability booth-id))
)

(define-read-only (get-total-booths-minted)
  (ok (var-get total-booths-minted))
)

(define-read-only (get-total-events-created)
  (ok (var-get total-events-created))
)

(define-read-only (get-platform-fee-percentage)
  (ok (var-get platform-fee-percentage))
)

(define-read-only (get-event-booth-count (event-id uint))
  (ok (default-to u0 (map-get? event-booth-count event-id)))
)

(define-read-only (get-vendor-booth-history (vendor principal) (booth-id uint))
  (map-get? vendor-booth-history { vendor: vendor, booth-id: booth-id })
)

(define-read-only (check-organizer-permission (account principal))
  (ok (is-organizer account))
)

(define-read-only (get-booth-id-nonce)
  (ok (var-get booth-id-nonce))
)

(define-read-only (get-event-id-nonce)
  (ok (var-get event-id-nonce))
)

;; Public Functions

(define-public (create-event 
  (name (string-ascii 100))
  (venue (string-ascii 100))
  (start-date uint)
  (end-date uint)
)
  (let
    (
      (new-event-id (var-get event-id-nonce))
      (caller tx-sender)
    )
    (asserts! (or (is-contract-owner) (is-organizer caller)) err-organizer-only)
    (asserts! (> end-date start-date) err-invalid-price)
    
    (map-set event-info new-event-id
      {
        name: name,
        organizer: caller,
        venue: venue,
        start-date: start-date,
        end-date: end-date,
        total-booths: u0,
        is-active: true,
        created-at: stacks-block-height
      }
    )
    
    (map-set event-booth-count new-event-id u0)
    (var-set event-id-nonce (+ new-event-id u1))
    (var-set total-events-created (+ (var-get total-events-created) u1))
    
    (ok new-event-id)
  )
)

(define-public (mint-booth
  (event-id uint)
  (booth-number (string-ascii 20))
  (location (string-ascii 50))
  (width-feet uint)
  (depth-feet uint)
  (price uint)
)
  (let
    (
      (new-booth-id (var-get booth-id-nonce))
      (caller tx-sender)
      (event-data (unwrap! (map-get? event-info event-id) err-event-not-found))
      (current-booth-count (default-to u0 (map-get? event-booth-count event-id)))
    )
    (asserts! (or (is-contract-owner) (is-eq caller (get organizer event-data))) err-organizer-only)
    (asserts! (validate-booth-dimensions width-feet depth-feet) err-invalid-dimensions)
    (asserts! (> price u0) err-invalid-price)
    
    (try! (nft-mint? vendor-booth new-booth-id caller))
    
    (map-set booth-metadata new-booth-id
      {
        event-id: event-id,
        booth-number: booth-number,
        location: location,
        width-feet: width-feet,
        depth-feet: depth-feet,
        price: price,
        is-active: true,
        is-occupied: false,
        created-at: stacks-block-height
      }
    )
    
    (map-set booth-owners new-booth-id caller)
    (map-set booth-pricing { event-id: event-id, booth-id: new-booth-id } price)
    (map-set booth-availability new-booth-id true)
    (map-set event-booth-count event-id (+ current-booth-count u1))
    
    (var-set booth-id-nonce (+ new-booth-id u1))
    (var-set total-booths-minted (+ (var-get total-booths-minted) u1))
    
    (ok new-booth-id)
  )
)

(define-public (purchase-booth (booth-id uint))
  (let
    (
      (booth-data (unwrap! (map-get? booth-metadata booth-id) err-not-found))
      (booth-price (get price booth-data))
      (current-owner (unwrap! (nft-get-owner? vendor-booth booth-id) err-not-found))
      (buyer tx-sender)
      (platform-fee (calculate-platform-fee booth-price))
      (seller-payment (- booth-price platform-fee))
    )
    (asserts! (get is-active booth-data) err-booth-inactive)
    (asserts! (is-booth-available booth-id) err-booth-not-available)
    (asserts! (not (is-eq buyer current-owner)) err-not-authorized)
    
    (try! (stx-transfer? booth-price buyer current-owner))
    
    (try! (nft-transfer? vendor-booth booth-id current-owner buyer))
    
    (map-set booth-owners booth-id buyer)
    (map-set booth-availability booth-id false)
    (map-set booth-metadata booth-id
      (merge booth-data { is-occupied: true })
    )
    
    (map-set vendor-booth-history
      { vendor: buyer, booth-id: booth-id }
      { purchased-at: stacks-block-height, price-paid: booth-price }
    )
    
    (ok true)
  )
)

(define-public (transfer-booth (booth-id uint) (recipient principal))
  (let
    (
      (caller tx-sender)
      (booth-data (unwrap! (map-get? booth-metadata booth-id) err-not-found))
    )
    (asserts! (is-eq caller (unwrap! (nft-get-owner? vendor-booth booth-id) err-not-found)) err-not-authorized)
    (asserts! (get is-active booth-data) err-booth-inactive)
    
    (try! (nft-transfer? vendor-booth booth-id caller recipient))
    
    (map-set booth-owners booth-id recipient)
    
    (ok true)
  )
)

(define-public (update-booth-price (event-id uint) (booth-id uint) (new-price uint))
  (let
    (
      (caller tx-sender)
      (booth-data (unwrap! (map-get? booth-metadata booth-id) err-not-found))
      (event-data (unwrap! (map-get? event-info event-id) err-event-not-found))
    )
    (asserts! (or (is-contract-owner) (is-eq caller (get organizer event-data))) err-organizer-only)
    (asserts! (> new-price u0) err-invalid-price)
    
    (map-set booth-pricing { event-id: event-id, booth-id: booth-id } new-price)
    (map-set booth-metadata booth-id
      (merge booth-data { price: new-price })
    )
    
    (ok true)
  )
)

(define-public (set-booth-availability (booth-id uint) (available bool))
  (let
    (
      (caller tx-sender)
      (booth-data (unwrap! (map-get? booth-metadata booth-id) err-not-found))
      (event-data (unwrap! (map-get? event-info (get event-id booth-data)) err-event-not-found))
    )
    (asserts! (or (is-contract-owner) (is-eq caller (get organizer event-data))) err-organizer-only)
    
    (map-set booth-availability booth-id available)
    
    (ok true)
  )
)

(define-public (set-booth-active-status (booth-id uint) (active bool))
  (let
    (
      (caller tx-sender)
      (booth-data (unwrap! (map-get? booth-metadata booth-id) err-not-found))
      (event-data (unwrap! (map-get? event-info (get event-id booth-data)) err-event-not-found))
    )
    (asserts! (or (is-contract-owner) (is-eq caller (get organizer event-data))) err-organizer-only)
    
    (map-set booth-metadata booth-id
      (merge booth-data { is-active: active })
    )
    
    (ok true)
  )
)

(define-public (set-event-active-status (event-id uint) (active bool))
  (let
    (
      (caller tx-sender)
      (event-data (unwrap! (map-get? event-info event-id) err-event-not-found))
    )
    (asserts! (or (is-contract-owner) (is-eq caller (get organizer event-data))) err-organizer-only)
    
    (map-set event-info event-id
      (merge event-data { is-active: active })
    )
    
    (ok true)
  )
)

(define-public (add-organizer (organizer principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (map-set organizer-permissions organizer true)
    (ok true)
  )
)

(define-public (remove-organizer (organizer principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (map-set organizer-permissions organizer false)
    (ok true)
  )
)

(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (<= new-fee u1000) err-invalid-price)
    (var-set platform-fee-percentage new-fee)
    (ok true)
  )
)

(define-public (update-booth-location (booth-id uint) (new-location (string-ascii 50)))
  (let
    (
      (caller tx-sender)
      (booth-data (unwrap! (map-get? booth-metadata booth-id) err-not-found))
      (event-data (unwrap! (map-get? event-info (get event-id booth-data)) err-event-not-found))
    )
    (asserts! (or (is-contract-owner) (is-eq caller (get organizer event-data))) err-organizer-only)
    
    (map-set booth-metadata booth-id
      (merge booth-data { location: new-location })
    )
    
    (ok true)
  )
)

(define-public (update-booth-dimensions (booth-id uint) (new-width uint) (new-depth uint))
  (let
    (
      (caller tx-sender)
      (booth-data (unwrap! (map-get? booth-metadata booth-id) err-not-found))
      (event-data (unwrap! (map-get? event-info (get event-id booth-data)) err-event-not-found))
    )
    (asserts! (or (is-contract-owner) (is-eq caller (get organizer event-data))) err-organizer-only)
    (asserts! (validate-booth-dimensions new-width new-depth) err-invalid-dimensions)
    
    (map-set booth-metadata booth-id
      (merge booth-data { width-feet: new-width, depth-feet: new-depth })
    )
    
    (ok true)
  )
)

