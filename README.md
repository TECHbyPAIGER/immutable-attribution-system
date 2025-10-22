# Immutable Attribution System for Digital Art

A blockchain-based attribution and Creative Commons licensing system built on Stacks, providing permanent, tamper-proof records for digital artwork and their derivative works.

## Overview

The Immutable Attribution System ensures that digital artists receive proper credit for their work through blockchain-verified attribution records. It integrates Creative Commons licensing directly into the attribution chain, enabling transparent licensing compliance and automated royalty distribution where applicable.

## Features

- **Permanent Attribution Records**: Immutable on-chain registration of artwork metadata, creator information, and content hashes
- **Creative Commons Integration**: Native support for all CC license types (CC0, BY, BY-SA, BY-NC, BY-ND, BY-NC-SA, BY-NC-ND)
- **Attribution Chain Tracking**: Complete provenance tracking for derivative works with automatic parent-child relationships
- **License Compliance Verification**: On-chain verification of licensing terms and derivative work permissions
- **Optional Royalty Distribution**: Fair revenue splitting for original creators and derivative artists based on license terms

## Smart Contract Architecture

### 1. `art-registry.clar`
Core attribution registry that stores:
- Artwork metadata (title, description, IPFS content hash)
- Creator principal addresses
- Creation timestamps
- Unique artwork identifiers

### 2. `cc-licensing.clar`
Creative Commons license management including:
- License type assignments (CC0, BY, BY-SA, BY-NC, BY-ND, BY-NC-SA, BY-NC-ND)
- License term enforcement
- Commercial use permission tracking
- Share-alike requirement verification

### 3. `attribution-chain.clar`
Derivative work tracking that maintains:
- Parent-child artwork relationships
- Complete attribution chains from original to derivatives
- License inheritance verification
- Attribution requirement compliance

### 4. `royalty-split.clar`
Revenue distribution system featuring:
- Configurable royalty percentages
- Multi-party payment splitting
- Automated distribution based on attribution chain
- Commercial license compliance

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0 or higher
- [Node.js](https://nodejs.org/) v18 or higher (for testing)
- [Git](https://git-scm.com/)

### Setup

```bash
# Clone the repository
git clone https://github.com/YOUR_USERNAME/immutable-attribution-system.git
cd immutable-attribution-system

# Install dependencies
npm install

# Verify installation
clarinet --version
```

## Usage

### Local Development

```bash
# Check contract syntax
clarinet check

# Run all tests
clarinet test

# Start local development console
clarinet console
```

### Registering Artwork

```clarity
;; Register a new artwork
(contract-call? .art-registry register-artwork
  "My Digital Masterpiece"
  "A stunning piece of digital art"
  "QmX1eZQa5fGkJNVxHqNqZG3qGkG5YzQa5fGkJNVxHqNq")
```

### Attaching Creative Commons License

```clarity
;; Attach CC-BY-SA license to artwork
(contract-call? .cc-licensing attach-license
  u1  ;; artwork-id
  "CC-BY-SA-4.0"
  true)  ;; allow-derivatives
```

### Creating Derivative Works

```clarity
;; Register a derivative work
(contract-call? .attribution-chain register-derivative
  u1  ;; parent-artwork-id
  u2  ;; derivative-artwork-id
  "Remix of original masterpiece")
```

## Testing

The project includes comprehensive test suites for all contracts:

```bash
# Run all tests
clarinet test

# Run specific contract tests
clarinet test --filter art-registry
clarinet test --filter cc-licensing
clarinet test --filter attribution-chain
clarinet test --filter royalty-split
```

## Deployment

### Testnet Deployment

```bash
# Deploy to Stacks testnet
clarinet deployments apply --testnet

# Verify deployment
clarinet deployments status --testnet
```

### Mainnet Deployment

```bash
# Deploy to Stacks mainnet (requires mainnet STX)
clarinet deployments apply --mainnet

# Verify deployment
clarinet deployments status --mainnet
```

## Security Considerations

- All contracts use Clarity's built-in safety features (no reentrancy, decidable execution)
- Post-conditions enforce state change integrity
- Input validation prevents malicious data injection
- Attribution records are immutable once created
- Only artwork creators can modify licensing terms
- Royalty distributions are atomic and verifiable

## Creative Commons License Support

| License Type | Commercial Use | Derivatives | Share-Alike | Attribution |
|-------------|----------------|-------------|-------------|-------------|
| CC0         | ✓              | ✓           | ✗           | ✗           |
| CC-BY       | ✓              | ✓           | ✗           | ✓           |
| CC-BY-SA    | ✓              | ✓           | ✓           | ✓           |
| CC-BY-NC    | ✗              | ✓           | ✗           | ✓           |
| CC-BY-ND    | ✓              | ✗           | ✗           | ✓           |
| CC-BY-NC-SA | ✗              | ✓           | ✓           | ✓           |
| CC-BY-NC-ND | ✗              | ✗           | ✗           | ✓           |

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Write tests for new functionality
4. Ensure all tests pass (`clarinet test`)
5. Commit your changes (`git commit -m 'feat: add amazing feature'`)
6. Push to the branch (`git push origin feature/amazing-feature`)
7. Open a Pull Request

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Resources

- [Stacks Documentation](https://docs.stacks.co/)
- [Clarity Language Reference](https://docs.stacks.co/clarity/)
- [Creative Commons Licenses](https://creativecommons.org/licenses/)
- [Clarinet Documentation](https://docs.hiro.so/clarinet/)

## Contact

For questions, issues, or contributions, please open an issue on GitHub or contact the maintainers.

---

Built with ❤️ on Stacks blockchain
