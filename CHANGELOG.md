# Changelog

All notable changes to the Protocol Object Framework will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2025-06-14

### Added

#### `protocol_object` Module
- Core `Capability<phantom P, R>` and `Ref<phantom P, R>` structs for protocol-managed capability handling
- `extract_ref` and `return_ref` functions for safe capability borrowing
- `delegate_all` function for automatic capability delegation during object initialization
- Individual delegation functions: `delegate_extend_ref`, `delegate_derive_ref`, `delegate_delete_ref`, `delegate_transfer_ref`
- `object_signer` function for getting object signers via ExtendRef
- Transfer control functions: `disable_ungated_transfer`, `enable_ungated_transfer`
- `generate_linear_transfer_ref` for one-time transfer scenarios
- `grant_permission` for delegating transfer rights to specific signers
- `is_delegated` view function for querying capability delegation status
- `revoke` function for removing specific capabilities from objects
- `revoke_all` function for cleaning up all capabilities from objects

#### `protocol_fungible_asset` Module
- Specialized capability management for Aptos fungible assets
- `Capability<phantom P, R>` and `Ref<phantom P, R>` structs (same pattern as protocol_object)
- `extract_ref` and `return_ref` functions for fungible asset capabilities
- `delegate_all` function for delegating all standard fungible asset capabilities
- Delegation functions for fungible asset capabilities:
  - `delegate_mint_ref` - for minting authorization
  - `delegate_burn_ref` - for burning authorization
  - `delegate_transfer_ref` - for transfer/withdrawal authorization
  - `delegate_mutate_metadata_ref` - for metadata modification
  - `delegate_raw_supply_ref` - for direct supply management
  - `delegate_raw_balance_ref` - for direct balance management
- Capability management functions:
  - `revoke` - remove specific capabilities from assets
  - `revoke_all` - remove all capabilities from assets
- Protocol-authorized operations:
  - `mint` - mint fungible assets with protocol authorization
  - `burn` - burn fungible assets with protocol authorization
  - `withdraw` - withdraw from fungible stores with protocol authorization
  - `mutate_metadata` - modify asset metadata with protocol authorization
  - `raw_supply` - read asset supply with protocol authorization
  - `raw_balance` - read store balance with protocol authorization

### Documentation
- Comprehensive README with module overview, API reference, and usage examples
- Code of Conduct for community guidelines
- This CHANGELOG file for tracking changes

### Infrastructure
- Move.toml configuration for Aptos mainnet compatibility
- Build configuration and bytecode compilation
- Source maps for debugging support

## Security Considerations

### Protocol Safety Features
- Phantom type parameters prevent cross-protocol capability misuse
- Extract/return mechanism ensures capabilities cannot be duplicated or lost
- Automatic capability cleanup during object deletion
- Protocol authorization required for all sensitive operations

### Capability Isolation
- Each protocol manages its own capability namespace
- Capabilities are stored on the objects they control
- No global capability registries that could be compromised

## Migration Guide

This is the initial release, so no migration is needed. For future versions, migration guides will be provided here.

## Breaking Changes

None for initial release.

## Known Issues

None currently identified.

## Upcoming Features

Future releases may include:
- Additional capability types for specialized use cases
- Batch operation support for multiple capabilities
- Enhanced error reporting and diagnostics
- Performance optimizations for high-frequency operations
