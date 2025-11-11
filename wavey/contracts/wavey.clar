;; StackWave - Decentralized Social Media with Bitcoin Micropayments
;; A social platform where users can post content, tip creators, and build reputation

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-found (err u404))
(define-constant err-unauthorized (err u401))
(define-constant err-invalid-amount (err u400))
(define-constant err-already-exists (err u409))
(define-constant err-insufficient-balance (err u402))

;; Minimum tip amount (100 sats)
(define-constant min-tip-amount u100)

;; Data Variables
(define-data-var post-counter uint u0)
(define-data-var platform-fee-percentage uint u2) ;; 2% platform fee

;; Data Maps
(define-map posts
  { post-id: uint }
  {
    author: principal,
    content-hash: (string-ascii 64), ;; IPFS/Arweave hash
    timestamp: uint,
    tip-total: uint,
    tip-count: uint
  }
)

(define-map user-profiles
  { user: principal }
  {
    username: (string-ascii 50),
    bio-hash: (string-ascii 64),
    total-earned: uint,
    total-tipped: uint,
    post-count: uint,
    created-at: uint
  }
)

(define-map tips
  { post-id: uint, tipper: principal }
  {
    amount: uint,
    timestamp: uint,
    message: (optional (string-utf8 280))
  }
)

(define-map user-tips
  { user: principal, post-id: uint }
  { amount: uint }
)

;; Following system
(define-map followers
  { follower: principal, following: principal }
  { followed-at: uint }
)

(define-map follower-count
  { user: principal }
  { count: uint }
)

(define-map following-count
  { user: principal }
  { count: uint }
)

;; Read-only functions

(define-read-only (get-post (post-id uint))
  (map-get? posts { post-id: post-id })
)

(define-read-only (get-user-profile (user principal))
  (map-get? user-profiles { user: user })
)

(define-read-only (get-tip (post-id uint) (tipper principal))
  (map-get? tips { post-id: post-id, tipper: tipper })
)

(define-read-only (get-user-tip-for-post (user principal) (post-id uint))
  (map-get? user-tips { user: user, post-id: post-id })
)

(define-read-only (is-following (follower principal) (following principal))
  (is-some (map-get? followers { follower: follower, following: following }))
)

(define-read-only (get-follower-count (user principal))
  (default-to { count: u0 } (map-get? follower-count { user: user }))
)

(define-read-only (get-following-count (user principal))
  (default-to { count: u0 } (map-get? following-count { user: user }))
)

(define-read-only (get-platform-fee-percentage)
  (var-get platform-fee-percentage)
)

(define-read-only (get-post-counter)
  (var-get post-counter)
)

;; Private functions

(define-private (increment-follower-count (user principal))
  (let ((current (get count (get-follower-count user))))
    (map-set follower-count { user: user } { count: (+ current u1) })
  )
)

(define-private (increment-following-count (user principal))
  (let ((current (get count (get-following-count user))))
    (map-set following-count { user: user } { count: (+ current u1) })
  )
)

(define-private (decrement-follower-count (user principal))
  (let ((current (get count (get-follower-count user))))
    (map-set follower-count { user: user } { count: (if (> current u0) (- current u1) u0) })
  )
)

(define-private (decrement-following-count (user principal))
  (let ((current (get count (get-following-count user))))
    (map-set following-count { user: user } { count: (if (> current u0) (- current u1) u0) })
  )
)

;; Public functions

;; Create or update user profile
(define-public (create-profile (username (string-ascii 50)) (bio-hash (string-ascii 64)))
  (let ((existing-profile (get-user-profile tx-sender)))
    (if (is-some existing-profile)
      ;; Update existing profile
      (ok (map-set user-profiles
        { user: tx-sender }
        (merge (unwrap-panic existing-profile) { username: username, bio-hash: bio-hash })
      ))
      ;; Create new profile
      (ok (map-set user-profiles
        { user: tx-sender }
        {
          username: username,
          bio-hash: bio-hash,
          total-earned: u0,
          total-tipped: u0,
          post-count: u0,
          created-at: block-height
        }
      ))
    )
  )
)

;; Create a new post
(define-public (create-post (content-hash (string-ascii 64)))
  (let
    (
      (post-id (+ (var-get post-counter) u1))
      (user-profile (get-user-profile tx-sender))
    )
    ;; Create post
    (map-set posts
      { post-id: post-id }
      {
        author: tx-sender,
        content-hash: content-hash,
        timestamp: block-height,
        tip-total: u0,
        tip-count: u0
      }
    )
    ;; Update post counter
    (var-set post-counter post-id)
    ;; Update user's post count if profile exists
    (if (is-some user-profile)
      (map-set user-profiles
        { user: tx-sender }
        (merge (unwrap-panic user-profile) 
          { post-count: (+ (get post-count (unwrap-panic user-profile)) u1) }
        )
      )
      true
    )
    (ok post-id)
  )
)

;; Tip a post
(define-public (tip-post (post-id uint) (amount uint) (message (optional (string-utf8 280))))
  (let
    (
      (post (unwrap! (get-post post-id) err-not-found))
      (author (get author post))
      (author-profile (get-user-profile author))
      (tipper-profile (get-user-profile tx-sender))
      (platform-fee (/ (* amount (var-get platform-fee-percentage)) u100))
      (author-amount (- amount platform-fee))
    )
    ;; Validate amount
    (asserts! (>= amount min-tip-amount) err-invalid-amount)
    ;; Prevent self-tipping
    (asserts! (not (is-eq tx-sender author)) err-unauthorized)
    
    ;; Transfer STX to author
    (try! (stx-transfer? author-amount tx-sender author))
    ;; Transfer platform fee to contract owner
    (try! (stx-transfer? platform-fee tx-sender contract-owner))
    
    ;; Record tip
    (map-set tips
      { post-id: post-id, tipper: tx-sender }
      {
        amount: amount,
        timestamp: block-height,
        message: message
      }
    )
    
    ;; Update user's total tip for this post
    (let ((existing-tip (get-user-tip-for-post tx-sender post-id)))
      (map-set user-tips
        { user: tx-sender, post-id: post-id }
        { amount: (+ amount (default-to u0 (get amount existing-tip))) }
      )
    )
    
    ;; Update post stats
    (map-set posts
      { post-id: post-id }
      (merge post {
        tip-total: (+ (get tip-total post) amount),
        tip-count: (+ (get tip-count post) u1)
      })
    )
    
    ;; Update author profile if exists
    (if (is-some author-profile)
      (map-set user-profiles
        { user: author }
        (merge (unwrap-panic author-profile)
          { total-earned: (+ (get total-earned (unwrap-panic author-profile)) author-amount) }
        )
      )
      true
    )
    
    ;; Update tipper profile if exists
    (if (is-some tipper-profile)
      (map-set user-profiles
        { user: tx-sender }
        (merge (unwrap-panic tipper-profile)
          { total-tipped: (+ (get total-tipped (unwrap-panic tipper-profile)) amount) }
        )
      )
      true
    )
    
    (ok true)
  )
)

;; Follow a user
(define-public (follow-user (user-to-follow principal))
  (begin
    ;; Prevent self-following
    (asserts! (not (is-eq tx-sender user-to-follow)) err-unauthorized)
    ;; Check if already following
    (asserts! (not (is-following tx-sender user-to-follow)) err-already-exists)
    
    ;; Create follow relationship
    (map-set followers
      { follower: tx-sender, following: user-to-follow }
      { followed-at: block-height }
    )
    
    ;; Update counts
    (increment-follower-count user-to-follow)
    (increment-following-count tx-sender)
    
    (ok true)
  )
)

;; Unfollow a user
(define-public (unfollow-user (user-to-unfollow principal))
  (begin
    ;; Check if following
    (asserts! (is-following tx-sender user-to-unfollow) err-not-found)
    
    ;; Remove follow relationship
    (map-delete followers { follower: tx-sender, following: user-to-unfollow })
    
    ;; Update counts
    (decrement-follower-count user-to-unfollow)
    (decrement-following-count tx-sender)
    
    (ok true)
  )
)

;; Admin function to update platform fee (only contract owner)
(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (<= new-fee u10) err-invalid-amount) ;; Max 10% fee
    (var-set platform-fee-percentage new-fee)
    (ok true)
  )
)