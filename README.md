# CourseChain

A decentralized platform for managing academic content and approving teaching methodologies through community governance on the Stacks blockchain.

## Overview

CourseChain is a smart contract system that enables educators to create and submit academic courses while utilizing community-approved teaching methodologies. The platform implements a governance mechanism where reviewers vote on proposed teaching methodologies, and approved courses must follow these vetted methodologies.

## Features

- **Educator Registry**: Educators can register on the platform and build reputation through course approvals
- **Reviewer System**: Authorized reviewers evaluate both teaching methodologies and course content
- **Methodology Governance**: Community voting on teaching methodology proposals with configurable thresholds
- **Course Management**: Full lifecycle management from draft to approval/rejection
- **Reputation System**: Track educator performance and reviewer activity
- **Decentralized Storage**: Support for IPFS content hashing for off-chain content storage
- **Time-locked Voting**: Configurable voting periods for methodology proposals
- **Transparency**: All actions and decisions recorded on-chain

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Contract Version**: 1.0.0
- **Default Voting Period**: 1440 blocks (~10 days, assuming 10-minute blocks)
- **Default Approval Threshold**: 66% (configurable by contract owner)

### Data Structures

#### Educators
- Registration status
- Reputation score
- Total courses created

#### Reviewers
- Approval status
- Total reviews completed

#### Courses
- Creator information
- Title and description
- Content hash (IPFS or similar)
- Associated methodology ID
- Status tracking (draft, submitted, approved, rejected)
- Timestamp metadata

#### Methodologies
- Proposer information
- Name and description
- Methodology hash
- Vote tallies (for/against)
- Voting deadline
- Status (proposed, approved, rejected)

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed on your system
- Node.js (for package management)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd CourseChain
```

2. Navigate to the contract directory:
```bash
cd CourseChain_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the installation:
```bash
clarinet check
```

## Usage Examples

### Register as an Educator

```clarity
(contract-call? .CourseChain register-educator)
```

### Create a Course

```clarity
(contract-call? .CourseChain create-course
  "Introduction to Blockchain"
  u"A comprehensive guide to blockchain technology and its applications"
  "QmX...ABC123"  ;; IPFS hash
  u1              ;; methodology-id
)
```

### Submit Course for Review

```clarity
(contract-call? .CourseChain submit-course u1)
```

### Propose a Teaching Methodology

```clarity
(contract-call? .CourseChain propose-methodology
  "Project-Based Learning"
  u"Hands-on approach emphasizing practical application"
  "QmY...DEF456"  ;; methodology hash
)
```

### Vote on a Methodology (Reviewers Only)

```clarity
(contract-call? .CourseChain vote-methodology
  u1     ;; methodology-id
  true   ;; vote-for (true = approve, false = reject)
)
```

### Review a Course (Reviewers Only)

```clarity
(contract-call? .CourseChain review-course
  u1      ;; course-id
  true    ;; approved
  u"Excellent content structure and clear learning objectives"
)
```

### Query Functions

```clarity
;; Get educator information
(contract-call? .CourseChain get-educator 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get course details
(contract-call? .CourseChain get-course u1)

;; Get methodology details
(contract-call? .CourseChain get-methodology u1)

;; Check if methodology voting is active
(contract-call? .CourseChain is-methodology-voting-active u1)

;; Get voting parameters
(contract-call? .CourseChain get-voting-period)
(contract-call? .CourseChain get-approval-threshold)
```

## Contract Functions Documentation

### Public Functions

#### Educator Functions

**`register-educator`**
- Registers the transaction sender as an educator
- Initializes reputation at 0
- Returns error if already registered

**`create-course`**
- Parameters: `title`, `description`, `content-hash`, `methodology-id`
- Creates a new course in draft status
- Requires registered educator
- Increments educator's course count
- Returns the new course ID

**`submit-course`**
- Parameters: `course-id`
- Changes course status from draft to submitted
- Only callable by course creator
- Makes course available for review

#### Methodology Functions

**`propose-methodology`**
- Parameters: `name`, `description`, `methodology-hash`
- Creates a new methodology proposal
- Requires registered educator
- Initiates voting period
- Returns methodology ID

**`vote-methodology`**
- Parameters: `methodology-id`, `vote-for`
- Records reviewer vote on methodology
- Prevents double voting
- Only callable during voting period
- Requires approved reviewer

**`finalize-methodology-vote`**
- Parameters: `methodology-id`
- Calculates approval rate and finalizes status
- Only callable after voting period ends
- Updates methodology status to approved or rejected

#### Review Functions

**`review-course`**
- Parameters: `course-id`, `approved`, `feedback`
- Reviews submitted course
- Requires approved reviewer
- Validates methodology is approved
- Updates course status and educator reputation
- Awards +10 reputation for approved courses

#### Admin Functions (Owner Only)

**`register-reviewer`**
- Parameters: `reviewer` (principal)
- Approves a new reviewer
- Only callable by contract owner

**`update-voting-period`**
- Parameters: `new-period` (blocks)
- Updates the voting duration for methodologies
- Only callable by contract owner

**`update-approval-threshold`**
- Parameters: `new-threshold` (percentage)
- Updates the required approval percentage (max 100)
- Only callable by contract owner

### Read-Only Functions

- **`get-educator`**: Retrieve educator information
- **`get-reviewer`**: Retrieve reviewer information
- **`get-course`**: Retrieve course details
- **`get-methodology`**: Retrieve methodology details
- **`get-course-review`**: Retrieve specific course review
- **`get-methodology-vote`**: Retrieve specific methodology vote
- **`get-voting-period`**: Get current voting period setting
- **`get-approval-threshold`**: Get current approval threshold
- **`get-course-count`**: Get total number of courses created
- **`get-methodology-count`**: Get total number of methodologies proposed
- **`is-methodology-voting-active`**: Check if methodology is currently accepting votes

### Error Codes

- `u100`: Owner-only operation
- `u101`: Resource not found
- `u102`: Unauthorized action
- `u103`: Resource already exists
- `u104`: Invalid status for operation
- `u105`: Already voted
- `u106`: Not a registered educator
- `u107`: Not an approved reviewer
- `u108`: Voting period has ended/not ended

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .CourseChain register-educator)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet contracts check
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml`

2. Ensure thorough testing on testnet

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify contract deployment on Stacks Explorer

## Workflow

### For Educators

1. Register as an educator using `register-educator`
2. Create a course with an approved methodology using `create-course`
3. Submit the course for review using `submit-course`
4. Wait for reviewer feedback
5. Build reputation through approved courses

### For Reviewers

1. Get approved by contract owner via `register-reviewer`
2. Vote on proposed methodologies using `vote-methodology`
3. Review submitted courses using `review-course`
4. Provide constructive feedback to educators

### For Methodology Proposers

1. Register as an educator
2. Propose a methodology using `propose-methodology`
3. Allow reviewers to vote during the voting period
4. After voting period, finalize the vote using `finalize-methodology-vote`
5. Use approved methodologies when creating courses

## Security Notes

### Access Control

- **Contract Owner**: Has exclusive rights to register reviewers and update governance parameters
- **Educators**: Must register before creating courses
- **Reviewers**: Must be approved by contract owner before voting or reviewing
- **Vote Integrity**: Single-vote enforcement prevents vote manipulation

### Important Considerations

1. **Irreversible Actions**: Course reviews and methodology votes cannot be changed once submitted
2. **Methodology Validation**: Courses can only be reviewed if they use an approved methodology
3. **Status Transitions**: Strict status checking prevents invalid state changes
4. **Time Locks**: Methodology voting periods are enforced at the block level
5. **Content Hashing**: Store actual content off-chain (e.g., IPFS) and reference via hash
6. **Reputation System**: Currently awards +10 reputation per approved course (not punitive)

### Best Practices

- Store course content and methodology documents on decentralized storage (IPFS)
- Reference content using cryptographic hashes to ensure immutability
- Contract owner should carefully vet reviewers before approval
- Educators should thoroughly document their courses before submission
- Reviewers should provide detailed, constructive feedback
- Monitor voting periods to ensure timely finalization of methodology votes

### Known Limitations

- Course reviews from single reviewer finalize status (consider multi-reviewer consensus)
- No mechanism to revoke reviewer status once granted
- Reputation system is accumulative only (no penalties for rejections)
- No dispute resolution mechanism
- Content is referenced but not stored on-chain (requires external storage solution)

## License

This project is provided as-is for educational and development purposes.

## Contributing

Contributions are welcome. Please ensure:
- All code follows Clarity best practices
- Functions include comprehensive tests
- Documentation is updated for new features
- Security implications are considered and documented

## Support

For issues, questions, or contributions, please open an issue in the repository.
