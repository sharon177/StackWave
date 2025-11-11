# StackWave 

> Decentralized Social Media with Bitcoin Micropayments on Stacks

StackWave is a social media platform built on the Stacks blockchain that enables creators to receive Bitcoin micropayments for their content. Unlike traditional social platforms, StackWave puts creators first with direct monetization through tips, no algorithmic gatekeeping, and true ownership of content and relationships.

##  Key Features

- **Bitcoin Micropayments**: Tip creators directly with STX (backed by Bitcoin security)
- **Content Ownership**: Content stored on decentralized storage (IPFS/Arweave) with on-chain references
- **No Intermediaries**: Direct creator-to-supporter relationships
- **Transparent Economics**: All transactions on-chain and verifiable
- **Social Graph Ownership**: Your followers and following data is yours
- **Reputation System**: Build on-chain reputation through tips received and content created

##  Architecture

### Smart Contract Features

1. **User Profiles**: Create and manage decentralized user profiles
2. **Content Publishing**: Post content with IPFS/Arweave hash references
3. **Tipping System**: Send micropayments to creators with optional messages
4. **Social Graph**: Follow/unfollow users with on-chain tracking
5. **Analytics**: Track earnings, tips sent, follower counts, and engagement
6. **Platform Economics**: Configurable platform fee (default 2%)

### Tech Stack

- **Smart Contracts**: Clarity on Stacks blockchain
- **Development**: Clarinet for testing and deployment
- **Storage**: IPFS or Arweave for content
- **Frontend**: (To be implemented - React/Next.js recommended)

##  Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js 16+ (for frontend development)
- Stacks wallet (Hiro Wallet recommended)

### Installation

```bash
# Clone the repository
git clone https://github.com/sharon177/StackWave.git
cd stackwave

# Install Clarinet (if not already installed)
# macOS/Linux
brew install clarinet

# Or download from GitHub releases
# https://github.com/hirosystems/clarinet/releases
```

### Local Development

```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Start local Clarinet console
clarinet console

# Deploy to local devnet
clarinet integrate
```

##  Smart Contract Usage

### Create a Profile

```clarity
(contract-call? .stackwave create-profile "alice" "QmX...contentHash")
```

### Create a Post

```clarity
(contract-call? .stackwave create-post "QmY...postContentHash")
```

### Tip a Post

```clarity
;; Tip 1000 STX (1000 micro-STX) to post #1 with a message
(contract-call? .stackwave tip-post u1 u1000 (some u"Great content!"))
```

### Follow a User

```clarity
(contract-call? .stackwave follow-user 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Query Functions

```clarity
;; Get post details
(contract-call? .stackwave get-post u1)

;; Get user profile
(contract-call? .stackwave get-user-profile 'ST1...)

;; Check if following
(contract-call? .stackwave is-following 'ST1... 'ST2...)

;; Get follower count
(contract-call? .stackwave get-follower-count 'ST1...)
```

##  Contract Functions

### Public Functions

| Function | Description | Parameters |
|----------|-------------|------------|
| `create-profile` | Create or update user profile | username, bio-hash |
| `create-post` | Publish new content | content-hash |
| `tip-post` | Send tip to post creator | post-id, amount, message |
| `follow-user` | Follow another user | user-to-follow |
| `unfollow-user` | Unfollow a user | user-to-unfollow |
| `set-platform-fee` | Update platform fee (admin only) | new-fee |

### Read-Only Functions

| Function | Description | Returns |
|----------|-------------|---------|
| `get-post` | Get post details | Post data or none |
| `get-user-profile` | Get user profile | Profile data or none |
| `get-tip` | Get specific tip details | Tip data or none |
| `is-following` | Check follow relationship | boolean |
| `get-follower-count` | Get user's follower count | uint |
| `get-following-count` | Get user's following count | uint |
| `get-platform-fee-percentage` | Get current platform fee | uint |

##  Economics

### Platform Fee Structure

- Default platform fee: **2%**
- Configurable by contract owner (max 10%)
- Fee goes to platform development and maintenance
- Remaining 98% goes directly to content creator

### Example Tip Distribution

For a 1000 STX tip:
- Creator receives: 980 STX
- Platform receives: 20 STX

##  Security Features

-  Self-tipping prevention
-  Minimum tip amount enforcement (100 micro-STX)
-  Owner-only admin functions
-  Input validation
-  Overflow protection
-  Duplicate prevention (follows, profiles)

##  Roadmap

### Phase 1: Core Platform (Current)
- [ ] Smart contract development
- [ ] Basic tipping functionality
- [ ] User profiles and social graph
- [ ] Comprehensive test suite
- [ ] Security audit

### Phase 2: Enhanced Features
- [ ] Comment system
- [ ] Content moderation tools
- [ ] Advanced analytics
- [ ] Reputation scoring algorithm
- [ ] Content NFT minting

### Phase 3: Ecosystem Growth
- [ ] Mobile apps
- [ ] Creator dashboards
- [ ] Integration with Bitcoin Lightning
- [ ] Cross-chain bridges
- [ ] DAO governance