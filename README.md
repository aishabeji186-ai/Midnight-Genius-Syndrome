# Midnight-Genius-Syndrome

> Brilliant architectural decisions made at 2 AM that horrify you by morning.

## Overview

Midnight-Genius-Syndrome is a Clarity smart contract system that captures the essence of late-night coding sessions where brilliant (or questionable) ideas emerge. This project implements two core smart contracts that manage the lifecycle of midnight innovations and their inevitable morning regrets.

## Description

We've all been there - it's 2 AM, you're caffeinated beyond reason, and suddenly you have the most brilliant solution to a problem. You code furiously, commit with confidence, and go to sleep feeling like a genius. Morning comes, and with the harsh light of day, you realize what you've created might need some... adjustments.

This project embodies that experience through two interconnected smart contracts:

1. **Sleep-Deprivation-Compiler**: Accepts caffeinated code submissions and converts them into tracked technical debt
2. **Morning-Regret-Reverter**: Manages apology commits and provides mechanisms to revert or refactor those midnight masterpieces

## Smart Contracts

### sleep-deprivation-compiler.clar

This contract manages the intake and processing of midnight coding sessions. It tracks:
- Code submissions with caffeine levels
- Timestamp of submission (to verify it was indeed late night)
- Confidence level at time of submission
- Accumulated technical debt score
- Contributor reputation based on code quality after daylight review

**Key Features:**
- Submit code with associated caffeine level
- Track submission history per developer
- Calculate technical debt accumulation
- Reputation system for serial midnight coders
- Quality assessment mechanism

### morning-regret-reverter.clar

This contract handles the aftermath of midnight coding sessions. It provides:
- Apology commit generation
- Rollback mechanisms
- Refactoring proposals
- Team notification system
- Code review prioritization for midnight commits

**Key Features:**
- Generate standardized apology messages
- Track reversal requests and their status
- Link apologies to original midnight commits
- Community voting on whether to keep or revert
- Automated refactoring suggestions

## Architecture

The system operates on a simple but effective flow:

1. **Submission Phase**: Developers submit their midnight innovations through the sleep-deprivation-compiler
2. **Review Phase**: Morning review triggers quality assessment
3. **Decision Phase**: morning-regret-reverter determines if apology/reversal is needed
4. **Resolution Phase**: Code is either kept, refactored, or reverted with proper apologies

## Technical Details

- **Language**: Clarity
- **Platform**: Stacks Blockchain
- **Development Framework**: Clarinet
- **Testing**: Vitest with Clarinet SDK

## Data Structures

The contracts utilize Clarity's native data structures:
- Maps for tracking submissions and reversals
- Variables for state management
- Tuples for complex data representation
- Lists for history tracking

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm for testing
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone the repository
git clone https://github.com/aishabeji186-ai/Midnight-Genius-Syndrome.git

# Navigate to project directory
cd Midnight-Genius-Syndrome

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Usage

#### Submitting Midnight Code

```clarity
(contract-call? .sleep-deprivation-compiler submit-code 
  "my-brilliant-idea" 
  u800  ;; caffeine level in mg
  u95)  ;; confidence level (%)
```

#### Requesting Apology/Reversal

```clarity
(contract-call? .morning-regret-reverter request-apology 
  u1  ;; submission-id
  "Realized this breaks production")
```

## Testing

The project includes comprehensive test suites for both contracts:

```bash
# Run all tests
npm test

# Run specific contract tests
npm test sleep-deprivation-compiler
npm test morning-regret-reverter

# Check contract syntax
clarinet check
```

## Development Workflow

1. Make changes to contracts in `contracts/` directory
2. Run `clarinet check` to verify syntax
3. Write tests in `tests/` directory
4. Run test suite to ensure functionality
5. Deploy to devnet for integration testing

## Project Structure

```
Midnight-Genius-Syndrome/
├── contracts/
│   ├── sleep-deprivation-compiler.clar
│   └── morning-regret-reverter.clar
├── tests/
│   ├── sleep-deprivation-compiler.test.ts
│   └── morning-regret-reverter.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
├── vitest.config.js
└── README.md
```

## Contributing

Contributions are welcome! Especially if they were conceived during normal waking hours. Please:

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## Security Considerations

- All code submissions are immutable once recorded
- Apology commits are permanently linked to original submissions
- No private keys or sensitive data should be submitted
- Reputation scores are transparent and verifiable

## Roadmap

- [ ] Integration with popular version control systems
- [ ] Caffeine level verification via IoT devices
- [ ] Machine learning model to predict regret probability
- [ ] Social features for sharing legendary midnight commits
- [ ] Gamification of reputation system

## License

MIT License - Feel free to use this for your own midnight coding adventures

## Acknowledgments

Inspired by every developer who's ever written "perfect" code at 2 AM and questioned their life choices the next morning.

---

**Disclaimer**: This project is a humorous take on late-night coding. Always get proper rest and review your code with fresh eyes before deploying to production!
