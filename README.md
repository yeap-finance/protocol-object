# protocol-object

## Description

This Move module defines a generic `protocol_object` that wraps an underlying Aptos Framework `object` and provides a structured, secure, and standardized way to manage its capabilities.

A **protocol-managed object** is an object whose lifecycle and core functionalities (like extending its data, deriving new objects from it, transferring it, or deleting it) are explicitly controlled by a designated "protocol" module, rather than being freely accessible to any module or the object's owner.

This pattern solves several key problems compared to managing raw objects:
-   **Standardized Capability Handling**: It provides a consistent mechanism for protocols to manage an object's fundamental capabilities (`ExtendRef`, `DeriveRef`, `DeleteRef`, `TransferRef`). Instead of each protocol reinventing how to store or gate access to these, `protocol_object` offers a ready-to-use framework.
-   **Protocol-Specific Logic Encapsulation**: By controlling how and when capabilities are used, protocols can enforce their own rules and logic around object interactions. For example, a protocol might only allow an object to be extended if certain conditions are met, or it might manage transfers through a specific approval process.
-   **Enhanced Security and Control**: It prevents unauthorized modification or misuse of objects by ensuring that critical operations can only be performed through the protocol's explicit authorization. This is achieved by storing capabilities within the object itself, but making them accessible only to the designated protocol.

## Core Concepts

The `protocol_object` module relies on two primary structs to manage capabilities in a controlled manner:

### `Capability<phantom P, R>`

-   **Role**: This struct acts as a persistent store for an object's capabilities. When a `protocol_object` is created, instances of `Capability` are stored directly on the object for each relevant Aptos object system reference (e.g., `ExtendRef`, `DeriveRef`, `DeleteRef`, `TransferRef`).
-   **Protocol Control**: The `P` in `Capability<phantom P, R>` is a phantom type parameter representing the specific `Protocol` that manages this capability. This ensures that only the designated protocol (the one whose type matches `P`) can extract and use the capability.
-   **Resource Type**: The `R` parameter represents the actual type of the capability being stored (e.g., `object::ExtendRef`, `object::DeleteRef`).

By storing capabilities this way, the `protocol_object` ensures that they are tied to the object's existence but are not directly accessible without going through the protocol's defined functions.

### `Ref<phantom P, R>`

-   **Role**: This struct represents a temporary, "borrowed" reference to a capability `R`, under the control of `Protocol` `P`. When a protocol needs to use one of its object's capabilities (e.g., to extend the object), it calls `extract_ref`. This function moves the `Capability<P, R>` from the object's storage and returns a `Ref<P, R>`.
-   **Safe Borrowing Mechanism**: The protocol can then use the `inner` field of the `Ref` (which holds the actual capability like `ExtendRef`) to perform operations. Once done, the protocol *must* call `return_ref` with the `Ref`. This function moves the capability back into a `Capability<P, R>` struct and stores it on the object again.
-   **Ensuring Controlled Access**: This extract/return mechanism ensures that capabilities are not duplicated or lost, and that they are always returned to the object's control under the protocol's supervision. It prevents situations where a capability might be held indefinitely or used improperly.
-   **Phantom Types for Safety**: The phantom type `P` (Protocol) ensures that a `Ref` extracted by one protocol cannot be accidentally returned or used by another. The `R` (Resource/Capability type) ensures type safety for the specific capability being handled.

## Installation

To use this module in your Aptos Move project:

1.  **Add `protocol-object` as a dependency** in your `Move.toml`:
    ```toml
    [dependencies]
    protocol_object = { git = "https://github.com/yeap-finance/protocol-object.git", rev = "<specific-commit-hash-or-tag>" }
    # e.g., rev = "main" or a specific commit SHA
    ```
    Replace `<specific-commit-hash-or-tag>` with the desired version (e.g., a commit SHA, tag, or branch like `main`).
2.  **Import the module** in your Move code:
    ```move
    use protocol_object::protocol_object;
    // If your module also needs to define its own named address for protocol_object,
    // ensure it matches the one used by the protocol_object module itself (typically defined in its own Move.toml).
    ```
3.  **Compile your project**:
    When you compile your project, the Aptos CLI will fetch and build the dependency. You'll typically specify the named address for your own module(s).
    ```bash
    aptos move compile --named-addresses your_module_name=<your-account-address>
    ```

### For Local Development (Cloning this Repository)

If you've cloned this `protocol-object` repository directly and want to build or test it as a standalone project:
1.  Navigate to the cloned directory.
2.  Compile the module:
    ```bash
    aptos move compile --named-addresses protocol_object=<your-account-address>
    ```
3.  Run tests (if available):
    ```bash
    aptos move test --named-addresses protocol_object=<your-account-address>
    ```
    Replace `<your-account-address>` with an Aptos account address for local testing and deployment (e.g., a profile from `aptos init`).


## Usage

This module is intended to be used by other Move modules that act as "protocols" to manage objects.

### Key Functions

*   [`create_object<Protocol>(owner: address, can_delete: bool, transferrable: bool)`](sources/protocol_object.move#L62):
    Creates a new protocol-managed object.
    -   `Protocol`: Your custom module's type that will act as the protocol.
    -   `can_delete`: If `true`, the object can be deleted by the protocol using the `delete` function. The underlying `DeleteRef` is stored as a `Capability`. If `false`, a "sticky" object is created which cannot be deleted through the standard `object::delete` by its owner; only the protocol can delete it via this module's `delete` function (provided it was created with `can_delete: true`).
    -   `transferrable`: If `true`, the object is initially transferable by its owner through standard object mechanisms (if not further restricted by the protocol). If `false`, it's initially untransferable by the owner; the protocol then fully controls its transferability via the `TransferRef` capability.

*   [`delete<Protocol>(_protocol: &Protocol, object_address: address)`](sources/protocol_object.move#L111):
    Deletes a protocol-managed object. This is only possible if the object was created with `can_delete: true`.
    -   Crucially, this function also ensures that all associated `Capability` resources (`ExtendRef`, `DeriveRef`, `DeleteRef`, and `TransferRef` if present) are properly moved out from the object's storage before the object itself is deleted, preventing orphaned resources.

*   [`extract_ref<Protocol, T: store>(_protocol: &Protocol, object_address: address)`](sources/protocol_object.move#L31):
    Extracts a capability `T` (e.g., `ExtendRef`) from the object at `object_address` and wraps it in a `Ref<Protocol, T>`.
    -   This function implements the "borrow" part of the mechanism: it *removes* the `Capability<Protocol, T>` resource from the object's storage and gives the protocol a temporary `Ref` to use it. This ensures the protocol has exclusive access to the capability while it's extracted.

*   [`return_ref<Protocol, T: store>(ref: Ref<Protocol, T>)`](sources/protocol_object.move#L40):
    Returns a previously extracted `Ref<Protocol, T>` (and its inner capability `T`) back to the object's storage.
    -   This is the "return" part of the mechanism: it takes the `Ref`, extracts the inner capability, and stores it back on the object within a `Capability<Protocol, T>` resource. This ensures the capability is safely returned to the object's control.

*   [`object_signer<Protocol>(_protocol: &Protocol, object_address: address)`](sources/protocol_object.move#L129):
    Gets the `signer` for the object.
    -   This signer is derived using the object's `ExtendRef` capability (which is borrowed from the `Capability<Protocol, ExtendRef>` resource stored on the object). The `object_signer` is necessary for the protocol to perform operations that modify the object or add new resources to it (e.g., calling `move_to` with the object's signer).

*   [`disable_ungated_transfer<Protocol>(_protocol: &Protocol, object_address: address)`](sources/protocol_object.move#L138):
    Disables direct, "ungated" transfers of the object by its owner. The protocol must hold the `TransferRef` capability for the object (by borrowing `Capability<Protocol, TransferRef>`). After this, transfers can only be mediated by the protocol.

*   [`enable_ungated_transfer<Protocol>(_protocol: &Protocol, object_address: address)`](sources/protocol_object.move#L147):
    Enables direct, "ungated" transfers of the object by its owner. The protocol must hold the `TransferRef` capability (by borrowing `Capability<Protocol, TransferRef>`).

*   [`generate_linear_transfer_ref<Protocol>(_protocol: &Protocol, object_address: address)`](sources/protocol_object.move#L156):
    Generates a `LinearTransferRef` for the object.
    -   A `LinearTransferRef` is a special type of reference from the Aptos `object` module that ensures an object can only be transferred once using that specific reference. This is useful for scenarios requiring one-time transfer guarantees. This consumes the general `TransferRef` capability stored in `Capability<Protocol, TransferRef>`.

*   [`grant_permission<Protocol, T: key>(_protocol: &Protocol, permissioned_signer: &signer, object: Object<T>)`](sources/protocol_object.move#L170):
    Grants permission to another `signer` (the `permissioned_signer`) to transfer the specified `object`.
    -   This uses the object's `TransferRef` capability, allowing the protocol to delegate transfer rights to other accounts without making the object fully ungated-transferable.

## Example Usage

Here's a concise example of how another Move module might use `protocol_object`:

```move
module your_addr::my_protocol_module {
    use std::signer;
    use aptos_framework::object::{Self, Object, ExtendRef}; // Assuming you need ExtendRef
    use protocol_object::protocol_object;

    /// Define a struct representing our protocol.
    /// It can be empty or hold protocol-specific state.
    struct MyProtocol has key {
        // Protocol-specific fields, if any
        admin: address,
    }

    // Initialize your protocol (example)
    public entry fun initialize_protocol(sender: &signer) {
        move_to(sender, MyProtocol { admin: signer::address_of(sender) });
    }

    // Function to create a new object managed by MyProtocol
    public entry fun create_my_object(
        sender: &signer,
        object_owner: address
    ) {
        // Ensure the sender is authorized to act as the protocol
        // (e.g., by checking against a stored admin or specific capabilities).
        // For this example, we assume the caller `sender` has the authority to act as/for the protocol.
        // A real protocol would have its own authorization logic.
        let protocol_instance_ref = borrow_global<MyProtocol>(signer::address_of(sender));

        let constructor_ref = protocol_object::create_object<MyProtocol>(
            object_owner,
            true,  // can_delete
            false  // not initially transferrable by owner
        );

        // The object is now created, and its capabilities are managed by MyProtocol.
        // The constructor_ref can be used to get the object's address or signer if needed immediately.
        let _object_signer = object::generate_signer(&constructor_ref);
        // object::address_from_constructor_ref(&constructor_ref)
    }

    // Function demonstrating capability extraction and return
    public fun extend_my_object_data(
        protocol_signer: &signer, // Signer of the account holding MyProtocol resource
        object_address: address,
        // ... other data to extend with
    ) acquires MyProtocol {
        let protocol_instance = borrow_global<MyProtocol>(signer::address_of(protocol_signer));

        // 1. Extract the ExtendRef capability
        let extend_capability_ref: protocol_object::Ref<MyProtocol, ExtendRef> =
            protocol_object::extract_ref<MyProtocol, ExtendRef>(protocol_instance, object_address);

        // 2. Get an immutable reference to the actual ExtendRef from our `protocol_object::Ref`
        let extend_ref: &ExtendRef = protocol_object::ref(&extend_capability_ref);

        // 3. Use the ExtendRef. For example, to add a new resource to the object.
        //    Note: To add resources, you'd typically also need the object's signer.
        //    let object_signer = protocol_object::object_signer(protocol_instance_ref, object_address);
        //    move_to(&object_signer, YourDataStruct { /* ... */ }); // Requires YourDataStruct to have `key`
        //    Or, if using object::add_resource:
        //    object::add_resource(object_address, YourDataStruct { /* ... */ }, extend_ref);

        // For this example, we'll just acknowledge we have the ref.
        // In a real scenario, you would perform operations using `extend_ref`.

        // 4. Return the ExtendRef capability back to the protocol_object's management
        protocol_object::return_ref<MyProtocol, ExtendRef>(extend_capability_ref);
    }
}
```

## Error Handling

Functions within the `protocol_object` module use `assert!` to enforce preconditions and maintain invariants. If an assertion fails (e.g., due to incorrect state or missing resources), the transaction will abort.

-   **`E_NOT_OBJECT` (Error Code `1` in this module, defined as `protocol_object::protocol_object::E_NOT_OBJECT`):** This is a common error that can occur if an operation is attempted on an address that does not store the expected object or if a required `Capability` resource (like `Capability<Protocol, ExtendRef>`) is not found at the given object's address. For example:
    -   `return_ref` checks if the object still exists before attempting to return a capability to it. If the object has been deleted in the meantime, this error will be raised.
    -   `extract_ref`, `object_signer`, `disable_ungated_transfer`, etc., will fail with an error (likely leading to an abort if the `borrow_global` for the `Capability` fails) if the required underlying `Capability` resource is not present on the object.

Always ensure that object addresses are valid, that the protocol has been correctly initialized for the object, and that the necessary capabilities exist on the object before calling functions that require them.

## License

This project is licensed under the [LICENSE](LICENSE) file.
```
