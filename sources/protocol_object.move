/// @module protocol_object
/// This module defines a generic framework for objects that are managed by a specific protocol.
/// It provides a standardized way to create, manage, and interact with objects,
/// ensuring that all operations are authorized by the designated protocol.
/// The core idea is that a protocol "owns" certain capabilities of an object (like extending, deriving, deleting, transferring),
/// and these capabilities are wrapped in `Capability` structs stored with the object.
/// To perform actions, the protocol temporarily extracts these capabilities into `Ref` structs,
/// uses them, and then returns them. This ensures that the protocol maintains control over its objects.
module protocol_object::protocol_object {
    use std::error;
    use std::signer::address_of;
    use aptos_framework::object;
    use aptos_framework::object::{
        ConstructorRef,
        DeleteRef,
        DeriveRef,
        ExtendRef,
        Object,
        TransferRef,
        LinearTransferRef,
        object_address, ObjectCore
    };

    /// Error constant: Signifies an error when an operation expects an object but it's not found or is not a valid object.
    const E_NOT_OBJECT: u64 = 1;

    #[resource_group_member(group = aptos_framework::object::ObjectGroup)]
    /// Represents a capability `R` (e.g., `ExtendRef`, `DeleteRef`) associated with an object,
    /// managed by a specific `Protocol` (represented by the phantom type `P`).
    /// This struct is stored on the object itself and `has key, store` abilities.
    /// `P` (Phantom Protocol): A phantom type parameter that links this capability to a specific protocol.
    ///     This ensures that only the designated protocol can manage and use this capability.
    /// `R` (Resource/Capability Type): The actual type of the capability being stored,
    ///     such as `ExtendRef`, `DeriveRef`, `DeleteRef`, or `TransferRef`.
    struct Capability<phantom P, R> has key, store {
        inner: R
    }

    /// A temporary reference to an underlying object's capability `R`, controlled by `Protocol` P.
    /// This struct allows a protocol to safely borrow and use a capability.
    /// `object`: The signer for the object to which this capability pertains. This is used to
    ///           ensure operations are performed on the correct object and to return the capability.
    /// `inner`: The actual capability `R` (e.g., `ExtendRef`) that this `Ref` provides access to.
    struct Ref<phantom P, R> {
        object: signer,
        inner: R
    }

    /// Returns an immutable reference to the inner capability `R` from a `Ref`.
    /// This allows inspection or use of the capability without consuming the `Ref`.
    /// `self`: A reference to the `Ref` struct.
    public fun ref<P, R>(self: &Ref<P, R>): &R {
        &self.inner
    }

    /// Extracts a capability `T` from an object at `object_address` and wraps it in a `Ref`.
    /// This function is called by the `Protocol` to gain temporary access to one of its object's capabilities.
    /// `Protocol`: The generic type representing the calling protocol.
    /// `T`: The type of capability being extracted (must have `store` ability).
    /// `_protocol`: A reference to the protocol instance, likely used for authorization or type binding,
    ///              ensuring that only the correct protocol can extract capabilities.
    /// `object_address`: The address of the object from which to extract the capability.
    /// Acquires `Capability<Protocol, T>` from `object_address`.
    public fun extract_ref<Protocol, T: store>(
        _protocol: &Protocol,
        object_address: address
    ): Ref<Protocol, T> acquires Capability {
        let obj_signer = object_signer(_protocol, object_address);
        let Capability { inner } = move_from<Capability<Protocol, T>>(object_address);
        Ref { object: obj_signer, inner }
    }

    /// Returns a previously extracted `Ref` (and its inner capability `T`) back to the object's storage.
    /// This function is called by the `Protocol` after it has finished using a capability.
    /// `Protocol`: The generic type representing the calling protocol.
    /// `T`: The type of capability being returned (must have `store` ability).
    /// `ref`: The `Ref` struct containing the capability to be returned.
    public fun return_ref<Protocol, T: store>(ref: Ref<Protocol, T>) {
        let Ref { object, inner } = ref;
        // Ensure the object still exists before returning the capability.
        assert!(
            object::is_object(address_of(&object)),
            error::invalid_state(E_NOT_OBJECT)
        );
        move_to(&object, Capability<Protocol, T> { inner });
    }


    /// Delegates all available capabilities of an object to a specific protocol.
    /// This function is typically called during the initialization of a protocol-managed object.
    /// It automatically delegates `ExtendRef`, `DeriveRef`, and conditionally delegates `DeleteRef`
    /// (if the object can be deleted) and `TransferRef` (if the object is transferable).
    ///
    /// # Type Parameters
    /// - `Protocol`: A phantom type representing the protocol that will manage these capabilities.
    ///
    /// # Arguments
    /// - `constructor_ref`: A `&ConstructorRef` for the object being initialized.
    public fun delegate_all<Protocol>(
        constructor_ref: &ConstructorRef,
    ) {
        if (object::can_generate_delete_ref(constructor_ref)) {
            delegate_delete_ref<Protocol>(constructor_ref);
        };
        if (!object::is_untransferable(object::object_from_constructor_ref<ObjectCore>(constructor_ref))) {
            delegate_transfer_ref<Protocol>(constructor_ref);
        };
        delegate_derive_ref<Protocol>(constructor_ref);
        delegate_extend_ref<Protocol>(constructor_ref);
    }

    /// Generates an `ExtendRef` for the given object and stores it as a `Capability<Protocol, ExtendRef>`
    /// on the object, effectively "delegating" this capability to the specified `Protocol`.
    /// This function is typically called during the initialization of a protocol-managed object.
    ///
    /// Type Parameters:
    /// - `Protocol`: A phantom type representing the protocol that will manage this `ExtendRef` capability.
    ///
    /// Parameters:
    /// - `object_ref`: A `&ConstructorRef` referencing the object for which the `ExtendRef` is generated.
    ///   This reference is used to obtain the object's signer and to generate the `ExtendRef`.
    public fun delegate_extend_ref<Protocol>(
        object_ref: &ConstructorRef
    ) {
        let object_signer = object::generate_signer(object_ref);
        let extend_ref = object::generate_extend_ref(object_ref);
        delegate_inner<Protocol, ExtendRef>(&object_signer, extend_ref);
    }

    /// Generates a `DeriveRef` for the given object and stores it as a `Capability<Protocol, DeriveRef>`
    /// on the object, effectively "delegating" this capability to the specified `Protocol`.
    /// This function is typically called during the initialization of a protocol-managed object.
    ///
    /// Type Parameters:
    /// - `Protocol`: A phantom type representing the protocol that will manage this `DeriveRef` capability.
    ///
    /// Parameters:
    /// - `object_ref`: A `&ConstructorRef` referencing the object for which the `DeriveRef` is generated.
    ///   This reference is used to obtain the object's signer and to generate the `DeriveRef`.
    public fun delegate_derive_ref<Protocol>(
        object_ref: &ConstructorRef
    ) {
        let object_signer = object::generate_signer(object_ref);
        let derive_ref = object::generate_derive_ref(object_ref);
        delegate_inner<Protocol, DeriveRef>(&object_signer, derive_ref);
    }

    /// Generates a `DeleteRef` for the given object and stores it as a `Capability<Protocol, DeleteRef>`
    /// on the object, effectively "delegating" this capability to the specified `Protocol`.
    /// This function is typically called during the initialization of a protocol-managed object,
    /// usually if the object is intended to be deletable by the protocol.
    ///
    /// Type Parameters:
    /// - `Protocol`: A phantom type representing the protocol that will manage this `DeleteRef` capability.
    ///
    /// Parameters:
    /// - `object_ref`: A `&ConstructorRef` referencing the object for which the `DeleteRef` is generated.
    ///   This reference is used to obtain the object's signer and to generate the `DeleteRef`.
    public fun delegate_delete_ref<Protocol>(
        object_ref: &ConstructorRef
    ) {
        let object_signer = object::generate_signer(object_ref);
        let delete_ref = object::generate_delete_ref(object_ref);
        delegate_inner<Protocol, DeleteRef>(&object_signer, delete_ref);
    }

    /// Generates a `TransferRef` for the given object and stores it as a `Capability<Protocol, TransferRef>`
    /// on the object, effectively "delegating" this capability to the specified `Protocol`.
    /// This function is typically called during the initialization of a protocol-managed object,
    /// allowing the protocol to manage the object's transferability.
    ///
    /// Type Parameters:
    /// - `Protocol`: A phantom type representing the protocol that will manage this `TransferRef` capability.
    ///
    /// Parameters:
    /// - `object_ref`: A `&ConstructorRef` referencing the object for which the `TransferRef` is generated.
    ///   This reference is used to obtain the object's signer and to generate the `TransferRef`.
    public fun delegate_transfer_ref<Protocol>(
        object_ref: &ConstructorRef
    ) {
        let object_signer = object::generate_signer(object_ref);
        let transfer_ref = object::generate_transfer_ref(object_ref);
        delegate_inner<Protocol, TransferRef>(&object_signer, transfer_ref);
    }

    inline fun delegate_inner<Protocol, R: store>(object_signer: &signer, ref: R) {
        move_to(
            object_signer,
            Capability<Protocol, R> { inner: ref }
        );
    }

    #[view]
    /// Checks if a specific capability `R` is delegated to the protocol `Protocol` on the given object.
    /// This is a view function that can be used to query the delegation status without modifying state.
    ///
    /// # Type Parameters
    /// - `Protocol`: The phantom type representing the protocol.
    /// - `R`: The type of capability to check for (must have `store` ability).
    ///
    /// # Arguments
    /// - `object`: The address of the object to check.
    ///
    /// # Returns
    /// - `true` if the capability is delegated to the protocol, `false` otherwise.
    public fun is_delegated<Protocol, R: store>(
        object: address
    ): bool {
        exists<Capability<Protocol, R>>(object)
    }

    /// Migrates a specific capability `R` from `OldProtocol` to `NewProtocol`.
    /// This allows transferring the management of an object's capability to a new protocol.
    ///
    /// **Requirements:**
    /// - `ExtendRef` must be delegated to `OldProtocol` to authorize the migration, regardless of which capability `R` is being migrated.
    /// - If migrating `ExtendRef` itself, it should be the last capability migrated, as `ExtendRef` is required to generate the object signer needed for migration.
    public fun migrate<OldProtocol, NewProtocol, R: store>(
        old_protocol: &OldProtocol,
        object_address: address
    ) acquires Capability {
        if (exists<Capability<OldProtocol, R>>(object_address)) {
            let object_signer = object_signer(old_protocol, object_address);
            let Capability { inner } = move_from<Capability<OldProtocol, R>>(object_address);
            move_to(&object_signer, Capability<NewProtocol, R> { inner });
        }
    }

    /// Migrates all standard protocol object capabilities (`ExtendRef`, `DeriveRef`, `DeleteRef`, `TransferRef`)
    /// from `OldProtocol` to `NewProtocol`.
    ///
    /// **Requirements:**
    /// - All capabilities should be in storage (not extracted) before calling this function
    /// - Capabilities that don't exist or are currently extracted will be silently skipped
    public fun migrate_all<OldProtocol, NewProtocol>(
        old_protocol: &OldProtocol,
        object_address: address
    ) acquires Capability {
        migrate<OldProtocol, NewProtocol, DeriveRef>(old_protocol, object_address);
        migrate<OldProtocol, NewProtocol, TransferRef>(old_protocol, object_address);
        migrate<OldProtocol, NewProtocol, DeleteRef>(old_protocol, object_address);
        // Migrate ExtendRef last because each migrate() call requires ExtendRef for authorization.
        // Migrating ExtendRef earlier would make it unavailable for subsequent migrations.
        migrate<OldProtocol, NewProtocol, ExtendRef>(old_protocol, object_address);
    }


    /// Revokes a specific capability from a protocol-managed object and returns it.
    /// This function removes the `Capability<Protocol, R>` from the object's storage
    /// and returns the inner capability `R` to the caller.
    ///
    /// # Type Parameters
    /// - `Protocol`: The phantom type representing the protocol that manages this capability.
    /// - `R`: The type of capability to revoke (must have `store` ability).
    ///
    /// # Arguments
    /// - `_p`: A reference to the protocol instance, used for authorization.
    /// - `object_address`: The address of the object from which to revoke the capability.
    ///
    /// # Returns
    /// - The inner capability `R` that was removed from the object.
    ///
    /// # Acquires
    /// - `Capability<Protocol, R>` from `object_address`.
    public fun revoke<Protocol, R: store>(
        _p: &Protocol, object_address: address
    ): R acquires Capability {
        // This function is used to remove the capability from the object.
        // It is useful for cleaning up capabilities that are no longer needed.
        let Capability { inner } = move_from<Capability<Protocol, R>>(object_address);
        inner
    }

    /// Revokes all capabilities from a protocol-managed object.
    /// This function removes all standard capabilities (`ExtendRef`, `DeriveRef`, `DeleteRef`, `TransferRef`)
    /// that may be stored on the object. It's useful for cleaning up when an object is no longer
    /// managed by the protocol.
    ///
    /// # Type Parameters
    /// - `Protocol`: The phantom type representing the protocol that manages these capabilities.
    ///
    /// # Arguments
    /// - `_protocol`: A reference to the protocol instance, used for authorization.
    /// - `object_address`: The address of the object from which to revoke all capabilities.
    ///
    /// # Acquires
    /// - Various `Capability<Protocol, T>` resources from `object_address`.
    public fun revoke_all<Protocol>(_protocol: &Protocol, object_address: address) acquires Capability {
        // Clean up other capabilities stored on the object.
        revoke_capability<Protocol, DeriveRef>(object_address);
        revoke_capability<Protocol, TransferRef>(object_address);
        revoke_capability<Protocol, ExtendRef>(object_address);
        revoke_capability<Protocol, DeleteRef>(object_address);
    }

    /// Helper function to revoke a specific capability from the object's storage if it exists.
    /// This function is used internally to clean up capabilities that are no longer needed.
    ///
    /// # Type Parameters
    /// - `Protocol`: The phantom type representing the protocol.
    /// - `T`: The type of capability to revoke (must have `store` and `drop` abilities).
    ///
    /// # Arguments
    /// - `object_address`: The address of the object from which to revoke the capability.
    fun revoke_capability<Protocol, T: store+drop>(
        object_address: address
    ) acquires Capability {
        if (exists<Capability<Protocol, T>>(object_address)) {
            let Capability { inner: _ } = move_from<Capability<Protocol, T>>(object_address);
        }
    }

    /// Gets the signer for the object, typically by using its `ExtendRef` capability.
    /// This signer can be used by the `Protocol` to sign operations on behalf of the object,
    /// for example, to add new resources or modify existing ones.
    /// `Protocol`: The generic type representing the protocol managing this object.
    /// `_protocol`: A reference to the protocol instance, used for authorization.
    /// `object_address`: The address of the object for which to get the signer.
    /// Acquires `Capability<Protocol, ExtendRef>` from `object_address`.
    public fun object_signer<Protocol>(_protocol: &Protocol, object_address: address): signer acquires Capability {
        // The ExtendRef capability is borrowed to generate the object's signer.
        // This ensures that only entities with ExtendRef (i.e., the protocol) can get the signer this way.
        object::generate_signer_for_extending(
            &borrow_global<Capability<Protocol, ExtendRef>>(object_address).inner
        )
    }

    /// Disables ungated transfers for the object using its `TransferRef` capability.
    /// After this operation, the object cannot be transferred freely by its owner;
    /// transfers might require protocol-specific logic or permissions.
    /// `Protocol`: The generic type representing the protocol managing this object.
    /// `_protocol`: A reference to the protocol instance, used for authorization.
    /// `object_address`: The address of the object for which to disable ungated transfers.
    /// Acquires `Capability<Protocol, TransferRef>` from `object_address`.
    public fun disable_ungated_transfer<Protocol>(_protocol: &Protocol, object_address: address) acquires Capability {
        object::disable_ungated_transfer(
            &borrow_global<Capability<Protocol, TransferRef>>(object_address).inner
        );
    }

    /// Enables ungated transfers for the object using its `TransferRef` capability.
    /// After this operation, the object can be transferred freely by its owner,
    /// unless other restrictions are in place.
    /// `Protocol`: The generic type representing the protocol managing this object.
    /// `_protocol`: A reference to the protocol instance, used for authorization.
    /// `object_address`: The address of the object for which to enable ungated transfers.
    /// Acquires `Capability<Protocol, TransferRef>` from `object_address`.
    public fun enable_ungated_transfer<Protocol>(_protocol: &Protocol, object_address: address) acquires Capability {
        object::enable_ungated_transfer(
            &borrow_global<Capability<Protocol, TransferRef>>(object_address).inner
        );
    }

    /// Generates a `LinearTransferRef` for the object, consuming the general `TransferRef` capability.
    /// A `LinearTransferRef` ensures that the object can only be transferred once,
    /// enforcing linearity for specific transfer scenarios.
    /// `Protocol`: The generic type representing the protocol managing this object.
    /// `_protocol`: A reference to the protocol instance, used for authorization.
    /// `object_address`: The address of the object for which to generate the `LinearTransferRef`.
    /// Acquires `Capability<Protocol, TransferRef>` from `object_address`.
    /// Returns the `LinearTransferRef`.
    public fun generate_linear_transfer_ref<Protocol>(
        _protocol: &Protocol, object_address: address
    ): LinearTransferRef acquires Capability {
        // This consumes the existing TransferRef capability and replaces it with a LinearTransferRef.
        // Note: The original TransferRef capability is moved out from the object's storage.
        // This function is designed this way in the original object module.
        // If the protocol wants to retain a general TransferRef, it should handle it accordingly.
        object::generate_linear_transfer_ref(
            &borrow_global<Capability<Protocol, TransferRef>>(object_address).inner
        )
    }

    /// Grants transfer permission for the object to a `permissioned_signer`.
    /// This allows the `permissioned_signer` to transfer the object, even if ungated transfers are disabled.
    /// The operation uses the `TransferRef` capability of the object.
    /// `Protocol`: The generic type representing the protocol managing this object.
    /// `T`: The type of the object core data, must have `key` ability.
    /// `_protocol`: A reference to the protocol instance, used for authorization.
    /// `permissioned_signer`: The signer of the account to which transfer permission will be granted.
    /// `object`: The `Object<T>` instance for which to grant transfer permission.
    /// Acquires `Capability<Protocol, TransferRef>` from the object's address.
    public fun grant_permission<Protocol, T: key>(
        _protocol: &Protocol, permissioned_signer: &signer, object: Object<T>
    ) acquires Capability {
        object::grant_permission_with_transfer_ref(
            permissioned_signer,
            &borrow_global<Capability<Protocol, TransferRef>>(object_address(&object)).inner
        );
    }
}
