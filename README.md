# protocol-object

This project appears to be a Move module defining a protocol object.

## Description

This Move module defines a generic `protocol_object` that wraps an underlying object and provides a structured way to manage its capabilities. It leverages the Aptos Framework's `object` module to offer functionalities such as creating objects with specified ownership and transferability, managing references to the underlying object and its capabilities (`ExtendRef`, `DeriveRef`, `DeleteRef`, `TransferRef`), and controlling transfer permissions. This module is designed to enable protocols to interact with and manage objects in a controlled and permissioned manner.

## Installation

To use this module, you need to have the Aptos Move compiler installed.

1. Clone the repository:
   ```bash
   git clone https://github.com/your-repo/protocol-object.git
   cd protocol-object
   ```
2. Build the module:
   ```bash
   aptos move compile --named-addresses protocol_object=<your-account-address>
   ```
   Replace `<your-account-address>` with your Aptos account address.

## Usage

This module is intended to be used by other Move modules or decentralized applications (dApps) that require managing objects under a specific protocol. Key functions include:

*   [`create_object`](sources/protocol_object.move:49): Creates a new protocol-managed object.
*   [`delete`](sources/protocol_object.move:67): Deletes a protocol-managed object.
*   [`extract_ref`](sources/protocol_object.move:33): Extracts a reference to the underlying object and its capabilities.
*   [`return_ref`](sources/protocol_object.move:39): Returns a previously extracted reference.
*   [`object_signer`](sources/protocol_object.move:78): Gets the signer for the object.
*   [`disable_ungated_transfer`](sources/protocol_object.move:84): Disables ungated transfer for the object.
*   [`enable_ungated_transfer`](sources/protocol_object.move:90): Enables ungated transfer for the object.
*   [`generate_linear_transfer_ref`](sources/protocol_object.move:96): Generates a linear transfer reference.
*   [`grant_permission`](sources/protocol_object.move:104): Grants permission to a signer for the object.

Example usage within a Move module:

```move
#[test_only]
module protocol_object::test_module {
    use aptos_framework::object;
    use protocol_object::protocol_object;
    use std::signer;

    struct MyObject has key, store {
        value: u64,
    }

    fun test_create_and_delete(account: &signer) acquires protocol_object::Capability {
        let owner = signer::address_of(account);
        let constructor_ref = protocol_object::create_object(&0u8, owner, true, true);
        let object_address = object::object_address(&constructor_ref);

        object::add(constructor_ref, MyObject { value: 10 });

        // To interact with the object, you might extract a ref
        // let obj_ref = protocol_object::extract_ref<u8, MyObject>(&0u8, object_address);
        // let my_object = protocol_object::ref(&obj_ref);
        // assert!(my_object.value == 10, 0);
        // protocol_object::return_ref(obj_ref);

        protocol_object::delete(&0u8, object_address);
    }
}
```

## License

This project is licensed under the [LICENSE](LICENSE) file.
