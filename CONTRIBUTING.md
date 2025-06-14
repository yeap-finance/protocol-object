# Contributing to Protocol Object Framework

Thank you for your interest in contributing to the Protocol Object Framework! This document provides guidelines and information for contributors.

## Table of Contents

- [Getting Started](#getting-started)
- [Development Setup](#development-setup)
- [Code Style](#code-style)
- [Testing](#testing)
- [Pull Request Process](#pull-request-process)
- [Issue Reporting](#issue-reporting)
- [Documentation](#documentation)

## Getting Started

### Prerequisites

- [Aptos CLI](https://aptos.dev/tools/aptos-cli/) installed and configured
- Basic understanding of Move programming language
- Familiarity with Aptos Framework objects and fungible assets

### Project Structure

```
protocol-object/
├── sources/
│   ├── protocol_object.move          # Core object capability management
│   └── protocol_fungible_asset.move  # Fungible asset capability management
├── tests/                            # Test files
├── scripts/                          # Deployment and utility scripts
├── Move.toml                         # Project configuration
├── README.md                         # Project documentation
├── CHANGELOG.md                      # Version history
└── CONTRIBUTING.md                   # This file
```

## Development Setup

1. **Clone the repository:**
   ```fish
   git clone https://github.com/yeap-finance/protocol-object.git
   cd protocol-object
   ```

2. **Compile the project:**
   ```fish
   aptos move compile --named-addresses protocol_object=0x42
   ```

3. **Run tests:**
   ```fish
   aptos move test --named-addresses protocol_object=0x42
   ```

## Code Style

### Move Code Guidelines

1. **Naming Conventions:**
   - Functions: `snake_case`
   - Structs: `PascalCase`
   - Constants: `SCREAMING_SNAKE_CASE`
   - Generic type parameters: `PascalCase` (e.g., `Protocol`, `T`)

2. **Documentation:**
   - Every public function must have comprehensive documentation
   - Include type parameters, arguments, return values, and error conditions
   - Use the standard Move documentation format with `///`

3. **Error Handling:**
   - Use descriptive error constants
   - Include clear error messages in assertions
   - Document all possible error conditions

4. **Generic Programming:**
   - Use phantom types for protocol safety
   - Ensure proper capability isolation between protocols
   - Follow the extract/return pattern for capability management

### Example Function Documentation

```move
/// Extracts a capability `T` from a given `object_address` under the specified `Protocol`.
///
/// This function moves the `Capability<Protocol, T>` resource from the `object_address`
/// and wraps it into a `Ref<Protocol, T>` which includes a signer for the object.
/// This mechanism is used to ensure that operations on `T` are authorized by the `Protocol`.
///
/// # Type Parameters
/// - `Protocol`: The protocol type that governs access to the capability.
/// - `T`: The type of the capability resource to be extracted. Must have the `store` ability.
///
/// # Arguments
/// - `_protocol`: A reference to the protocol object, authorizing this extraction.
/// - `object_address`: The address of the object from which to extract the capability.
///
/// # Returns
/// - A `Ref<Protocol, T>` struct containing the object's signer and the extracted capability `T`.
///
/// # Acquires
/// - `Capability`: Acquires the `Capability<Protocol, T>` resource from `object_address`.
///
/// # Aborts if
/// - The object at `object_address` does not exist
/// - The required `Capability<Protocol, T>` resource is not found at `object_address`
public fun extract_ref<Protocol, T: store>(
    _protocol: &Protocol,
    object_address: address
): Ref<Protocol, T> acquires Capability {
    // Implementation...
}
```

## Testing

### Test Structure

- Create test files in the `tests/` directory
- Name test files with `_test.move` suffix
- Group related tests in the same file
- Use descriptive test function names

### Test Guidelines

1. **Coverage:**
   - Test all public functions
   - Test error conditions and edge cases
   - Test protocol isolation and security properties

2. **Test Scenarios:**
   - Happy path scenarios
   - Error conditions
   - Protocol separation
   - Capability lifecycle (extract/return)

### Example Test

```move
#[test_only]
module protocol_object::protocol_object_test {
    use protocol_object::protocol_object;

    #[test]
    fun test_extract_and_return_ref() {
        // Test implementation
    }

    #[test]
    #[expected_failure(abort_code = protocol_object::protocol_object::E_NOT_OBJECT)]
    fun test_extract_ref_nonexistent_object() {
        // Test error condition
    }
}
```

## Pull Request Process

1. **Before Starting:**
   - Check existing issues and PRs to avoid duplication
   - Create an issue for discussion if making significant changes
   - Fork the repository and create a feature branch

2. **Development:**
   - Follow the code style guidelines
   - Add appropriate tests for new functionality
   - Update documentation as needed
   - Ensure all tests pass

3. **Submitting:**
   - Write a clear commit message describing the changes
   - Include issue references in commit messages (e.g., "Fixes #123")
   - Create a detailed PR description explaining the changes
   - Request review from maintainers

4. **PR Requirements:**
   - All tests must pass
   - Code must compile without warnings
   - Documentation must be updated for public API changes
   - CHANGELOG.md must be updated for notable changes

## Issue Reporting

### Bug Reports

When reporting bugs, please include:

- Move compiler version
- Aptos CLI version
- Steps to reproduce the issue
- Expected vs. actual behavior
- Relevant code snippets or error messages

### Feature Requests

For feature requests, please include:

- Clear description of the proposed feature
- Use cases and motivation
- Potential implementation approach
- Impact on existing functionality

## Documentation

### Documentation Standards

1. **Code Documentation:**
   - Every public function must be documented
   - Include examples for complex functions
   - Document error conditions and edge cases

2. **README Updates:**
   - Update API reference for new functions
   - Add examples for new features
   - Update installation instructions if needed

3. **CHANGELOG:**
   - Add entries for all notable changes
   - Follow the established format
   - Include migration guidance for breaking changes

## Security Considerations

### Security Review Process

All contributions affecting security-critical code will undergo additional review:

- Capability isolation mechanisms
- Protocol authorization logic
- Object lifecycle management
- Error handling in critical paths

### Reporting Security Issues

For security-related issues, please email [security@yeap.finance](mailto:security@yeap.finance) instead of creating public issues.

## Community

### Communication

- GitHub Issues: For bug reports and feature requests
- GitHub Discussions: For questions and general discussion
- Email: [business@yeap.finance](mailto:business@yeap.finance) for business inquiries

### Code of Conduct

Please read and follow our [Code of Conduct](CODE_OF_CONDUCT.md).

## Recognition

Contributors will be recognized in:
- CHANGELOG.md for significant contributions
- GitHub contributors list
- Special mentions for security improvements

Thank you for contributing to the Protocol Object Framework!
