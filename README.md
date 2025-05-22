# protocol-object

## Description

This Move module defines a generic `protocol_object` that wraps an underlying object and provides a structured way to manage its capabilities. It leverages the Aptos Framework's `object` module to offer functionalities such as creating objects with specified ownership and transferability, managing references to the underlying object and its capabilities (`ExtendRef`, `DeriveRef`, `DeleteRef`, `TransferRef`), and controlling transfer permissions. This module is designed to enable protocols to interact with and manage objects in a controlled and permissioned manner.

## Installation

To use this module, you need to have the Aptos Move compiler installed.

1. Clone the repository:
   ```bash
   git clone https://github.com/yeap-finance/protocol-object.git
   cd protocol-object
   ```
2. Build the module:
   ```bash
   aptos move compile --named-addresses protocol_object=<your-account-address>
   ```
   Replace `<your-account-address>` with your Aptos account address.

## Usage

This module is intended to be used by other Move modules or decentralized applications (dApps) that require managing objects under a specific protocol. Key functions include:

*   [`create_object`](sources/protocol_object.move#L49): Creates a new protocol-managed object.
*   [`delete`](sources/protocol_object.move#L67): Deletes a protocol-managed object.
*   [`extract_ref`](sources/protocol_object.move#L33): Extracts a reference to the underlying object and its capabilities.
*   [`return_ref`](sources/protocol_object.move#L39): Returns a previously extracted reference.
*   [`object_signer`](sources/protocol_object.move#L78): Gets the signer for the object.
*   [`disable_ungated_transfer`](sources/protocol_object.move#L84): Disables ungated transfer for the object.
*   [`enable_ungated_transfer`](sources/protocol_object.move#L90): Enables ungated transfer for the object.
*   [`generate_linear_transfer_ref`](sources/protocol_object.move#L96): Generates a linear transfer reference.
*   [`grant_permission`](sources/protocol_object.move#L104): Grants permission to a signer for the object.


## License

This project is licensed under the [LICENSE](LICENSE) file.
