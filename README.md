# Candidate Run Buffer

A blockchain-based candidate tracking system built on Stacks, enabling organizations to manage and assess candidate progress through a transparent, immutable platform with stage tracking and performance evaluation.

## Overview

Candidate Run Buffer leverages blockchain technology to provide a secure and transparent candidate management system. Organizations can:

- Create candidate profiles with detailed tracking
- Define and track interview stages
- Implement performance scoring mechanisms
- Maintain an immutable record of candidate progression
- Enable confidential and public tracking modes
- Provide third-party verification options

## Architecture

```mermaid
graph TD
    A[Organization] -->|Creates| B[Candidate Profile]
    B -->|Contains| C[Interview Stages]
    B -->|Optional| D[Performance Scoring]
    B -->|Optional| E[External Verification]
    E -->|Validates| C
    C -->|Progression| F[Candidate Advancement]
    F -->|Triggers| G[Final Evaluation]
```

The system is built around two main data structures:
- Candidate Profiles: Track candidate information and metadata
- Interview Stages: Track individual progression steps

## Contract Documentation

### Core Components

#### Candidate Map
Stores candidate information including:
- Personal details
- Current stage
- Performance metrics
- Verification status
- Privacy settings

#### Stage Map
Tracks individual interview stages with:
- Stage name
- Completion status
- Evaluator details
- Timestamp

### Key Features

1. **Profile Privacy**
    - Public profiles visible to all
    - Confidential profiles with restricted access

2. **Stage Management**
    - Granular interview stage tracking
    - Performance scoring
    - Stage progression validation

3. **Verification System**
    - Optional third-party stage validation
    - Immutable progression records

## Getting Started

### Prerequisites
- Clarinet
- Stacks wallet
- Organizational access credentials

### Basic Usage

1. Create a candidate profile:
```clarity
(contract-call? .run-buffer create-candidate 
    "Jane Doe" 
    "Software Engineering" 
    u1 ;; Public profile
    none ;; No external verifier
    u0) ;; Initial stage
```

2. Add an interview stage:
```clarity
(contract-call? .run-buffer add-stage 
    u1 
    "Technical Interview" 
    "Assess technical competencies")
```

3. Update stage status:
```clarity
(contract-call? .run-buffer update-stage-status u1 u1 true)
```

## Function Reference

### Candidate Management

```clarity
(create-candidate (name (string-ascii 100)) 
                  (role (string-utf8 200))
                  (privacy uint)
                  (verifier (optional principal))
                  (current-stage uint))

(add-stage (candidate-id uint)
           (name (string-ascii 100))
           (description (string-utf8 500)))

(update-stage-status (candidate-id uint) (stage-id uint) (status bool))

(verify-stage (candidate-id uint) (stage-id uint))
```

### Candidate Administration

```clarity
(update-candidate-privacy (candidate-id uint) (privacy uint))
(update-candidate-verifier (candidate-id uint) (verifier (optional principal)))
```

## Development

### Testing
1. Install Clarinet
2. Run tests:
```bash
clarinet test
```

### Local Development
1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract:
```bash
clarinet deploy
```

## Security Considerations

### Known Limitations
- Stage tracking based on block height
- Verifiers cannot be changed mid-evaluation
- Immutable stage progression

### Best Practices
- Carefully manage profile privacy settings
- Use external verifiers for critical evaluations
- Set clear and objective stage criteria
- Maintain confidentiality of candidate information
- Review stage details before progression