# Drunk-Text-Prevention-Simulator

Shows you tomorrow's regret in real-time before you hit send.

## Overview

The Drunk-Text-Prevention-Simulator is a blockchain-based smart contract system built on the Stacks blockchain using Clarity. This innovative platform helps users avoid regrettable late-night messaging decisions by analyzing confidence levels and pre-composing damage control responses.

## Problem Statement

We've all been there - it's 2am, judgment is impaired, and that text message seems like a brilliant idea. By morning, the regret sets in. This system aims to prevent those cringe-worthy moments by providing real-time feedback and automated apology generation.

## System Architecture

The system consists of two core smart contracts working in tandem:

### 1. Tequila Confidence Level Detector

This contract measures the correlation between consumption levels and decision-making quality. It tracks:
- User confidence scores over time
- Correlation patterns between consumption and poor decisions
- Risk assessment metrics
- Historical data for pattern recognition

### 2. Damage Control Apology Composer

This contract pre-drafts morning-after explanations for questionable late-night messages. Features include:
- Template-based apology generation
- Severity level categorization
- Customizable response templates
- Automated apology scheduling

## Smart Contract Features

### Data Structures
- User profiles with historical tracking
- Confidence level measurements
- Apology templates and metadata
- Timestamp-based event logging

### Core Functions
- Confidence level registration and tracking
- Decision risk assessment
- Apology template creation and retrieval
- Historical data analysis

### Security Features
- Owner-only administrative functions
- User-specific data access controls
- Immutable logging of decisions
- Privacy-preserving design

## Technical Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet testing framework

## Getting Started

### Prerequisites

- Clarinet installed ([Installation Guide](https://docs.hiro.so/clarinet))
- Basic understanding of Clarity smart contracts
- Node.js for testing utilities

### Installation

```bash
# Clone the repository
git clone <repository-url>

# Navigate to project directory
cd Drunk-Text-Prevention-Simulator

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

### Contract Deployment

```bash
# Deploy to devnet
clarinet integrate

# Deploy to testnet
clarinet deploy --testnet
```

## Usage Examples

### Recording a Confidence Level

```clarity
(contract-call? .tequila-confidence-level-detector 
  record-confidence-level u75)
```

### Retrieving an Apology Template

```clarity
(contract-call? .damage-control-apology-composer 
  get-apology-template u1)
```

## Contract Functions

### Tequila Confidence Level Detector

- `record-confidence-level`: Log a new confidence measurement
- `get-user-confidence`: Retrieve user's current confidence score
- `calculate-risk-level`: Assess decision-making risk
- `get-historical-data`: Access past confidence patterns

### Damage Control Apology Composer

- `create-apology-template`: Generate new apology template
- `get-apology-template`: Retrieve specific apology by ID
- `update-template-severity`: Modify severity classification
- `list-user-apologies`: Get all apologies for a user

## Development

### Project Structure

```
Drunk-Text-Prevention-Simulator/
├── contracts/
│   ├── tequila-confidence-level-detector.clar
│   └── damage-control-apology-composer.clar
├── tests/
│   ├── tequila-confidence-level-detector.test.ts
│   └── damage-control-apology-composer.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
└── README.md
```

### Running Tests

```bash
# Run all tests
clarinet test

# Check contract syntax
clarinet check

# Interactive console
clarinet console
```

## Roadmap

- [x] Core contract architecture
- [x] Confidence level tracking
- [x] Apology template system
- [ ] Integration with messaging platforms
- [ ] Machine learning confidence prediction
- [ ] Mobile app interface
- [ ] Multi-language support

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests and clarinet check
5. Submit a pull request

## Security Considerations

- All user data is stored on-chain with privacy considerations
- No personal identifying information is stored
- Access controls prevent unauthorized data modification
- Regular security audits recommended before mainnet deployment

## License

MIT License - see LICENSE file for details

## Support

For issues, questions, or contributions:
- Open an issue on GitHub
- Contact the development team
- Review documentation at [Clarity Documentation](https://docs.stacks.co/clarity)

## Acknowledgments

Built with Clarity and Clarinet by Hiro Systems. Special thanks to the Stacks community for continued support and innovation in blockchain-based smart contracts.

---

**Disclaimer**: This project is for educational and entertainment purposes. Please drink responsibly and think twice before sending any messages, regardless of your sobriety level.
