;; BinNet - Smart Waste Bin Network Contract
;; A decentralized waste management system that incentivizes proper waste disposal
;; and collection through verified collection events and automatic payments.

;; Error constants
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-BIN-NOT-FOUND (err u101))
(define-constant ERR-INSUFFICIENT-FUNDS (err u102))
(define-constant ERR-BIN-ALREADY-REGISTERED (err u103))
(define-constant ERR-INVALID-COLLECTION (err u104))
(define-constant ERR-COLLECTION-NOT-FOUND (err u105))
(define-constant ERR-ALREADY-VERIFIED (err u106))
(define-constant ERR-COLLECTION-EXPIRED (err u107))
(define-constant ERR-INVALID-CAPACITY (err u108))
(define-constant ERR-INVALID-LOCATION (err u109))
(define-constant ERR-INSUFFICIENT-BALANCE (err u110))
(define-constant ERR-COLLECTION-DISPUTED (err u111))
(define-constant ERR-NOT-COLLECTOR (err u112))
(define-constant ERR-NOT-VERIFIER (err u113))

;; System constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant REGISTRATION-FEE u10000) ;; 0.01 STX in micro-STX
(define-constant MIN-COLLECTION-REWARD u1000) ;; Minimum reward per collection
(define-constant MAX-BIN-CAPACITY u1000) ;; Maximum bin capacity
(define-constant COLLECTION-TIMEOUT u144) ;; 24 hours in blocks (~10 min/block)
(define-constant VERIFICATION-PERIOD u72) ;; 12 hours for verification
(define-constant MIN-LOCATION-COORD u0)
(define-constant MAX-LOCATION-COORD u1000000)

;; Data variables for network statistics
(define-data-var total-bins-registered uint u0)
(define-data-var total-collections-completed uint u0)
(define-data-var total-rewards-distributed uint u0)
(define-data-var network-fee-rate uint u5) ;; 5% network fee

;; Bin information structure
(define-map bins
  { bin-id: uint }
  {
    owner: principal,
    location-x: uint,
    location-y: uint,
    capacity: uint,
    current-level: uint,
    reward-balance: uint,
    total-collections: uint,
    last-collection: uint,
    status: (string-ascii 20), ;; "active", "inactive", "maintenance"
    created-at: uint
  }
)

;; Collection events
(define-map collections
  { collection-id: uint }
  {
    bin-id: uint,
    collector: principal,
    collection-time: uint,
    verification-count: uint,
    verified: bool,
    disputed: bool,
    reward-amount: uint,
    proof-hash: (buff 32),
    status: (string-ascii 20) ;; "pending", "verified", "disputed", "paid"
  }
)

;; User roles and permissions
(define-map collectors
  { collector: principal }
  {
    registered-at: uint,
    total-collections: uint,
    total-rewards: uint,
    rating: uint, ;; 1-100 rating system
    active: bool
  }
)

(define-map verifiers
  { verifier: principal }
  {
    authorized-by: principal,
    verified-collections: uint,
    active: bool
  }
)

;; Bin ownership tracking
(define-map bin-owners
  { owner: principal, bin-id: uint }
  { registered: bool }
)

;; Collection verifications
(define-map collection-verifications
  { collection-id: uint, verifier: principal }
  { verified: bool, verification-time: uint }
)

;; Auto-incrementing IDs
(define-data-var next-bin-id uint u1)
(define-data-var next-collection-id uint u1)

;; Public functions

;; Register a new waste bin
(define-public (register-bin (location-x uint) (location-y uint) (capacity uint))
  (let
    (
      (bin-id (var-get next-bin-id))
      (caller tx-sender)
    )
    ;; Validate inputs
    (asserts! (and (>= location-x MIN-LOCATION-COORD) (<= location-x MAX-LOCATION-COORD)) ERR-INVALID-LOCATION)
    (asserts! (and (>= location-y MIN-LOCATION-COORD) (<= location-y MAX-LOCATION-COORD)) ERR-INVALID-LOCATION)
    (asserts! (and (> capacity u0) (<= capacity MAX-BIN-CAPACITY)) ERR-INVALID-CAPACITY)
    
    ;; Check if bin already exists at this location (simplified check)
    (asserts! (is-none (map-get? bins { bin-id: bin-id })) ERR-BIN-ALREADY-REGISTERED)
    
    ;; Transfer registration fee
    (try! (stx-transfer? REGISTRATION-FEE caller CONTRACT-OWNER))
    
    ;; Create bin record
    (map-set bins
      { bin-id: bin-id }
      {
        owner: caller,
        location-x: location-x,
        location-y: location-y,
        capacity: capacity,
        current-level: u0,
        reward-balance: u0,
        total-collections: u0,
        last-collection: u0,
        status: "active",
        created-at: stacks-block-height
      }
    )
    
    ;; Set ownership mapping
    (map-set bin-owners
      { owner: caller, bin-id: bin-id }
      { registered: true }
    )
    
    ;; Update network stats
    (var-set total-bins-registered (+ (var-get total-bins-registered) u1))
    (var-set next-bin-id (+ bin-id u1))
    
    (ok bin-id)
  )
)

;; Fund a bin with STX for collection rewards
(define-public (fund-bin (bin-id uint) (amount uint))
  (let
    (
      (bin-info (unwrap! (map-get? bins { bin-id: bin-id }) ERR-BIN-NOT-FOUND))
      (caller tx-sender)
    )
    ;; Verify caller is the bin owner
    (asserts! (is-eq caller (get owner bin-info)) ERR-UNAUTHORIZED)
    (asserts! (> amount u0) ERR-INSUFFICIENT-FUNDS)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount caller (as-contract tx-sender)))
    
    ;; Update bin balance
    (map-set bins
      { bin-id: bin-id }
      (merge bin-info { reward-balance: (+ (get reward-balance bin-info) amount) })
    )
    
    (ok true)
  )
)

;; Register as a collector
(define-public (register-collector)
  (let
    (
      (caller tx-sender)
    )
    ;; Check if already registered
    (asserts! (is-none (map-get? collectors { collector: caller })) ERR-UNAUTHORIZED)
    
    ;; Register collector
    (map-set collectors
      { collector: caller }
      {
        registered-at: stacks-block-height,
        total-collections: u0,
        total-rewards: u0,
        rating: u50, ;; Start with neutral rating
        active: true
      }
    )
    
    (ok true)
  )
)

;; Submit a collection event
(define-public (collect-bin (bin-id uint) (proof-hash (buff 32)))
  (let
    (
      (collection-id (var-get next-collection-id))
      (caller tx-sender)
      (bin-info (unwrap! (map-get? bins { bin-id: bin-id }) ERR-BIN-NOT-FOUND))
      (collector-info (unwrap! (map-get? collectors { collector: caller }) ERR-NOT-COLLECTOR))
    )
    ;; Verify collector is registered and active
    (asserts! (get active collector-info) ERR-NOT-COLLECTOR)
    
    ;; Verify bin is active and has sufficient reward balance
    (asserts! (is-eq (get status bin-info) "active") ERR-INVALID-COLLECTION)
    (asserts! (>= (get reward-balance bin-info) MIN-COLLECTION-REWARD) ERR-INSUFFICIENT-BALANCE)
    
    ;; Create collection record
    (map-set collections
      { collection-id: collection-id }
      {
        bin-id: bin-id,
        collector: caller,
        collection-time: stacks-block-height,
        verification-count: u0,
        verified: false,
        disputed: false,
        reward-amount: MIN-COLLECTION-REWARD,
        proof-hash: proof-hash,
        status: "pending"
      }
    )
    
    ;; Update bin info
    (map-set bins
      { bin-id: bin-id }
      (merge bin-info {
        current-level: u0, ;; Reset level after collection
        last-collection: stacks-block-height,
        total-collections: (+ (get total-collections bin-info) u1)
      })
    )
    
    ;; Increment collection ID
    (var-set next-collection-id (+ collection-id u1))
    
    (ok collection-id)
  )
)

;; Verify a collection event (for authorized verifiers)
(define-public (verify-collection (collection-id uint))
  (let
    (
      (caller tx-sender)
      (collection-info (unwrap! (map-get? collections { collection-id: collection-id }) ERR-COLLECTION-NOT-FOUND))
      (verifier-info (unwrap! (map-get? verifiers { verifier: caller }) ERR-NOT-VERIFIER))
    )
    ;; Verify caller is authorized verifier
    (asserts! (get active verifier-info) ERR-NOT-VERIFIER)
    
    ;; Check if collection is still in verification period
    (asserts! (<= (- stacks-block-height (get collection-time collection-info)) VERIFICATION-PERIOD) ERR-COLLECTION-EXPIRED)
    
    ;; Check if already verified by this verifier
    (asserts! (is-none (map-get? collection-verifications { collection-id: collection-id, verifier: caller })) ERR-ALREADY-VERIFIED)
    
    ;; Add verification
    (map-set collection-verifications
      { collection-id: collection-id, verifier: caller }
      { verified: true, verification-time: stacks-block-height }
    )
    
    ;; Update collection verification count
    (let
      (
        (new-verification-count (+ (get verification-count collection-info) u1))
      )
      (map-set collections
        { collection-id: collection-id }
        (merge collection-info { verification-count: new-verification-count })
      )
      
      ;; Auto-verify if we reach minimum verifications (simplified to 1 for demo)
      (if (>= new-verification-count u1)
        (finalize-collection collection-id)
        (ok true)
      )
    )
  )
)

;; Process payment for verified collection
(define-private (finalize-collection (collection-id uint))
  (let
    (
      (collection-info (unwrap! (map-get? collections { collection-id: collection-id }) ERR-COLLECTION-NOT-FOUND))
      (bin-info (unwrap! (map-get? bins { bin-id: (get bin-id collection-info) }) ERR-BIN-NOT-FOUND))
      (reward-amount (get reward-amount collection-info))
      (network-fee (/ (* reward-amount (var-get network-fee-rate)) u100))
      (collector-reward (- reward-amount network-fee))
    )
    ;; Transfer reward to collector
    (try! (as-contract (stx-transfer? collector-reward tx-sender (get collector collection-info))))
    
    ;; Update bin balance
    (map-set bins
      { bin-id: (get bin-id collection-info) }
      (merge bin-info { reward-balance: (- (get reward-balance bin-info) reward-amount) })
    )
    
    ;; Update collection status
    (map-set collections
      { collection-id: collection-id }
      (merge collection-info { verified: true, status: "paid" })
    )
    
    ;; Update collector stats
    (match (map-get? collectors { collector: (get collector collection-info) })
      collector-data
      (map-set collectors
        { collector: (get collector collection-info) }
        (merge collector-data {
          total-rewards: (+ (get total-rewards collector-data) collector-reward)
        })
      )
      false
    )
    
    ;; Update network stats
    (var-set total-collections-completed (+ (var-get total-collections-completed) u1))
    (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) collector-reward))
    
    (ok true)
  )
)

;; Dispute a collection event
(define-public (dispute-collection (collection-id uint))
  (let
    (
      (caller tx-sender)
      (collection-info (unwrap! (map-get? collections { collection-id: collection-id }) ERR-COLLECTION-NOT-FOUND))
      (bin-info (unwrap! (map-get? bins { bin-id: (get bin-id collection-info) }) ERR-BIN-NOT-FOUND))
    )
    ;; Only bin owner can dispute
    (asserts! (is-eq caller (get owner bin-info)) ERR-UNAUTHORIZED)
    
    ;; Check if collection is still disputable
    (asserts! (<= (- stacks-block-height (get collection-time collection-info)) VERIFICATION-PERIOD) ERR-COLLECTION-EXPIRED)
    (asserts! (not (get verified collection-info)) ERR-ALREADY-VERIFIED)
    
    ;; Mark as disputed
    (map-set collections
      { collection-id: collection-id }
      (merge collection-info { disputed: true, status: "disputed" })
    )
    
    (ok true)
  )
)

;; Authorize a verifier (only contract owner)
(define-public (authorize-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    
    (map-set verifiers
      { verifier: verifier }
      {
        authorized-by: tx-sender,
        verified-collections: u0,
        active: true
      }
    )
    
    (ok true)
  )
)

;; Read-only functions

;; Get bin information
(define-read-only (get-bin-info (bin-id uint))
  (map-get? bins { bin-id: bin-id })
)

;; Get collection information
(define-read-only (get-collection-info (collection-id uint))
  (map-get? collections { collection-id: collection-id })
)

;; Get network statistics
(define-read-only (get-network-stats)
  {
    total-bins: (var-get total-bins-registered),
    total-collections: (var-get total-collections-completed),
    total-rewards: (var-get total-rewards-distributed),
    network-fee-rate: (var-get network-fee-rate)
  }
)

;; Check if address is a registered collector
(define-read-only (is-collector (address principal))
  (match (map-get? collectors { collector: address })
    collector-data (get active collector-data)
    false
  )
)

;; Check if address is an authorized verifier
(define-read-only (is-verifier (address principal))
  (match (map-get? verifiers { verifier: address })
    verifier-data (get active verifier-data)
    false
  )
)

;; Get collector information
(define-read-only (get-collector-info (collector principal))
  (map-get? collectors { collector: collector })
)

;; Get verifier information
(define-read-only (get-verifier-info (verifier principal))
  (map-get? verifiers { verifier: verifier })
)

;; Check bin ownership
(define-read-only (is-bin-owner (owner principal) (bin-id uint))
  (match (map-get? bin-owners { owner: owner, bin-id: bin-id })
    ownership-data (get registered ownership-data)
    false
  )
)

;; Get collection verification status
(define-read-only (get-collection-verification (collection-id uint) (verifier principal))
  (map-get? collection-verifications { collection-id: collection-id, verifier: verifier })
)

;; Get bins by owner (simplified - returns boolean for specific bin)
(define-read-only (get-bin-by-owner (owner principal) (bin-id uint))
  (match (map-get? bins { bin-id: bin-id })
    bin-data
    (if (is-eq (get owner bin-data) owner)
      (some bin-data)
      none
    )
    none
  )
)

