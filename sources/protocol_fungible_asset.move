// SPDX-License-Identifier: Apache-2.0

/// This module provides a framework for managing fungible assets within a protocol context.
/// It defines generic `Capability` and `Ref` structs to handle references and capabilities
/// for different asset types, gated by a protocol (`P`).
/// It includes functions for:
/// - Extracting and returning references to assets (`extract_ref`, `return_ref`).
/// - Delegating capabilities like mint, burn, transfer, and metadata mutation
///   (`delegate`, `delegate_mint_ref`, `delegate_burn_ref`, `delegate_transfer_ref`, `delegate_mutate_metadata_ref`).
/// - Performing standard fungible asset operations such as `mint`, `burn`, and `withdraw`,
///   all contingent upon holding the appropriate protocol capability.
module protocol_object::protocol_fungible_asset {
    use std::error;
    use std::option::Option;
    use std::signer::address_of;
    use std::string::String;
    use aptos_framework::fungible_asset;
    use aptos_framework::fungible_asset::{FungibleAsset, FungibleStore, Metadata, MintRef, store_metadata};
    use aptos_framework::object;
    use aptos_framework::object::{ConstructorRef, Object, object_address};

    use protocol_object::protocol_object::object_signer;

    #[resource_group_member(group = aptos_framework::object::ObjectGroup)]
    struct Capability<phantom P, R> has key {
        inner: R
    }

    struct Ref<phantom P, R> {
        object: signer,
        inner: R
    }

    /// Returns an immutable reference to the inner resource `R` contained within a `Ref<P, R>`.
    ///
    /// This function allows controlled access to the underlying resource `R` managed by the protocol `P`.
    ///
    /// # Type Parameters
    /// - `P`: A phantom type parameter representing the protocol governing access to the resource.
    /// - `R`: The type of the inner resource being referenced.
    ///
    /// # Arguments
    /// - `self`: An immutable reference to the `Ref` struct from which to extract the inner resource reference.
    ///
    /// # Returns
    /// - An immutable reference `&R` to the inner resource.
    public fun ref<P, R>(self: &Ref<P, R>): &R {
        &self.inner
    }

    const E_NOT_OBJECT: u64 = 1;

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
    public fun extract_ref<Protocol, T: store>(_protocol: &Protocol, metadata: address): Ref<Protocol, T> acquires Capability {
        let obj_signer = object_signer(_protocol, metadata);
        let Capability { inner } = move_from<Capability<Protocol, T>>(metadata);
        Ref { object: obj_signer, inner }
    }

    /// Returns a previously extracted capability `T` back to its original object.
    ///
    /// This function takes a `Ref<Protocol, T>` (which contains the capability and the object's signer),
    /// and moves the `Capability<Protocol, T>` back to the object's address.
    /// It ensures the object still exists before returning the capability.
    ///
    /// # Type Parameters
    /// - `Protocol`: The protocol type that governed access to the capability.
    /// - `T`: The type of the capability resource being returned. Must have the `store` ability.
    ///
    /// # Arguments
    /// - `ref`: The `Ref<Protocol, T>` struct containing the capability and object signer.
    ///
    /// # Aborts if
    /// - The object at `address_of(&object)` no longer exists (e.g., has been deleted), to prevent moving
    ///   resources to a non-existent object. This is checked by `object::is_object`.
    public fun return_ref<Protocol, T: store>(ref: Ref<Protocol, T>) {
        let Ref { object, inner } = ref;
        // ensure object still exists
        assert!(
            object::is_object(address_of(&object)),
            error::invalid_state(E_NOT_OBJECT)
        );
        move_to(&object, Capability<Protocol, T> { inner });
    }


    /// Delegates all standard fungible asset capabilities to a protocol.
    /// This convenience function delegates all available fungible asset capabilities
    /// in a single call, using the capability type as the protocol type parameter.
    ///
    /// # Arguments
    /// - `asset_object_ref`: A `ConstructorRef` for the fungible asset object.
    ///
    /// # Capabilities Delegated
    /// - `MintRef` capability
    /// - `BurnRef` capability
    /// - `TransferRef` capability
    /// - `MutateMetadataRef` capability
    /// - `RawSupplyRef` capability
    /// - `RawBalanceRef` capability
    public fun delegate_all<P>(asset_object_ref: &ConstructorRef) {
        delegate_mint_ref<P>(asset_object_ref);
        delegate_burn_ref<P>(asset_object_ref);
        delegate_transfer_ref<P>(asset_object_ref);
        delegate_mutate_metadata_ref<P>(asset_object_ref);
        delegate_raw_supply_ref<P>(asset_object_ref);
        delegate_raw_balance_ref<P>(asset_object_ref);
    }

    /// Delegates a `MintRef` capability for a fungible asset to its own object under protocol `P`.
    ///
    /// This function generates a `MintRef` for the asset object (identified by `asset_object_ref`)
    /// and then stores it as a `Capability<P, MintRef>` on the asset object itself.
    /// This allows entities holding the protocol `P` object to later mint instances of this fungible asset.
    ///
    /// # Type Parameters
    /// - `P`: A phantom type parameter representing the protocol governing the minting capability.
    ///
    /// # Arguments
    /// - `asset_object_ref`: A `ConstructorRef` for the fungible asset object to which the `MintRef` will be delegated.
    public fun delegate_mint_ref<P>(asset_object_ref: &ConstructorRef) {
            let asset_object_signer = object::generate_signer(asset_object_ref);
            move_to(
                &asset_object_signer,
                Capability<P, MintRef> { inner: fungible_asset::generate_mint_ref(asset_object_ref) }
            );
    }

    /// Delegates a `BurnRef` capability for a fungible asset to its own object under protocol `P`.
    ///
    /// Similar to `delegate_mint_ref`, this generates a `BurnRef` and stores it as a
    /// `Capability<P, fungible_asset::BurnRef>` on the asset object. This allows entities with protocol `P`
    /// to burn instances of this fungible asset.
    ///
    /// # Type Parameters
    /// - `P`: A phantom type parameter representing the protocol governing the burning capability.
    ///
    /// # Arguments
    /// - `asset_object_ref`: A `ConstructorRef` for the fungible asset object.
    public fun delegate_burn_ref<P>(asset_object_ref: &ConstructorRef) {
            let asset_object_signer = object::generate_signer(asset_object_ref);
            move_to(
                &asset_object_signer,
                Capability<P, fungible_asset::BurnRef> { inner: fungible_asset::generate_burn_ref(asset_object_ref) }
            );
    }

    /// Delegates a `TransferRef` capability for a fungible asset to its own object under protocol `P`.
    ///
    /// Generates a `TransferRef` and stores it as a `Capability<P, fungible_asset::TransferRef>`
    /// on the asset object. This allows entities with protocol `P` to perform transfer operations
    /// related to this fungible asset (e.g., withdraw from stores).
    ///
    /// # Type Parameters
    /// - `P`: A phantom type parameter representing the protocol governing the transfer capability.
    ///
    /// # Arguments
    /// - `asset_object_ref`: A `ConstructorRef` for the fungible asset object.
    public fun delegate_transfer_ref<P>(asset_object_ref: &ConstructorRef) {
            let asset_object_signer = object::generate_signer(asset_object_ref);
            move_to(
                &asset_object_signer,
                Capability<P, fungible_asset::TransferRef> { inner: fungible_asset::generate_transfer_ref(asset_object_ref) }
            );
    }

    /// Delegates a `MutateMetadataRef` capability for a fungible asset to its own object under protocol `P`.
    ///
    /// Generates a `MutateMetadataRef` and stores it as a
    /// `Capability<P, fungible_asset::MutateMetadataRef>` on the asset object.
    /// This allows entities with protocol `P` to modify the metadata of this fungible asset.
    ///
    /// # Type Parameters
    /// - `P`: A phantom type parameter representing the protocol governing the metadata mutation capability.
    ///
    /// # Arguments
    /// - `asset_object_ref`: A `ConstructorRef` for the fungible asset object.
    public fun delegate_mutate_metadata_ref<P>(asset_object_ref: &ConstructorRef) {
            let asset_object_signer = object::generate_signer(asset_object_ref);
            move_to(
                &asset_object_signer,
                Capability<P, fungible_asset::MutateMetadataRef> {
                    inner: fungible_asset::generate_mutate_metadata_ref(asset_object_ref)
                }
            );
    }

    /// Delegates a `RawSupplyRef` capability for a fungible asset to its own object under protocol `P`.
    ///
    /// Generates a `RawSupplyRef` and stores it as a `Capability<P, fungible_asset::RawSupplyRef>`
    /// on the asset object. This allows entities with protocol `P` to directly read the supply
    /// of this fungible asset without going through the standard supply functions.
    ///
    /// # Type Parameters
    /// - `P`: A phantom type parameter representing the protocol governing the raw supply capability.
    ///
    /// # Arguments
    /// - `asset_object_ref`: A `ConstructorRef` for the fungible asset object.
    public fun delegate_raw_supply_ref<P>(
        asset_object_ref: &ConstructorRef
    ) {
        let asset_object_signer = object::generate_signer(asset_object_ref);
        move_to(
            &asset_object_signer,
            Capability<P, fungible_asset::RawSupplyRef> {
                inner: fungible_asset::generate_raw_supply_ref(asset_object_ref)
            }
        );
    }

    /// Delegates a `RawBalanceRef` capability for a fungible asset to its own object under protocol `P`.
    ///
    /// Generates a `RawBalanceRef` and stores it as a `Capability<P, fungible_asset::RawBalanceRef>`
    /// on the asset object. This allows entities with protocol `P` to directly read balances
    /// from fungible stores without going through the standard balance functions.
    ///
    /// # Type Parameters
    /// - `P`: A phantom type parameter representing the protocol governing the raw balance capability.
    ///
    /// # Arguments
    /// - `asset_object_ref`: A `ConstructorRef` for the fungible asset object.
    public fun delegate_raw_balance_ref<P>(
        asset_object_ref: &ConstructorRef
    ) {
        let asset_object_signer = object::generate_signer(asset_object_ref);
        move_to(
            &asset_object_signer,
            Capability<P, fungible_asset::RawBalanceRef> {
                inner: fungible_asset::generate_raw_balance_ref(asset_object_ref)
            }
        );
    }

    /// Revokes a specific capability from a protocol-managed fungible asset and returns it.
    /// This function removes the `Capability<Protocol, R>` from the asset object's storage
    /// and returns the inner capability `R` to the caller.
    ///
    /// # Type Parameters
    /// - `Protocol`: The phantom type representing the protocol that manages this capability.
    /// - `R`: The type of capability to revoke (must have `store` ability).
    ///
    /// # Arguments
    /// - `_p`: A reference to the protocol instance, used for authorization.
    /// - `object_address`: The address of the fungible asset object from which to revoke the capability.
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

    /// Revokes all standard fungible asset capabilities from a protocol-managed asset.
    /// This function removes all standard capabilities (`MintRef`, `BurnRef`, `TransferRef`,
    /// `MutateMetadataRef`, `RawSupplyRef`, `RawBalanceRef`) that may be stored on the asset object.
    /// It's useful for cleaning up when an asset is no longer managed by the protocol.
    ///
    /// # Type Parameters
    /// - `Protocol`: The phantom type representing the protocol that manages these capabilities.
    ///
    /// # Arguments
    /// - `_p`: A reference to the protocol instance, used for authorization.
    /// - `object_address`: The address of the fungible asset object from which to revoke all capabilities.
    ///
    /// # Acquires
    /// - Various `Capability<Protocol, T>` resources from `object_address`.
    public fun revoke_all<Protocol>(
        _p: &Protocol, object_address: address
    ) acquires Capability {
        // This function revokes all capabilities from the object.
        // It is useful for cleaning up all capabilities that are no longer needed.
        revoke_capability<Protocol, fungible_asset::MintRef>(object_address);
        revoke_capability<Protocol, fungible_asset::BurnRef>(object_address);
        revoke_capability<Protocol, fungible_asset::TransferRef>(object_address);
        revoke_capability<Protocol, fungible_asset::MutateMetadataRef>(object_address);
        revoke_capability<Protocol, fungible_asset::RawSupplyRef>(object_address);
        revoke_capability<Protocol, fungible_asset::RawBalanceRef>(object_address);
        // Note: We do not return the capabilities here, as they are not needed after revocation.
    }

    fun revoke_capability<Protocol, R: store+drop>(
        object_address: address
    ) acquires Capability {
        if (exists<Capability<Protocol,R>>(object_address)) {
            let Capability {inner: _} =move_from<Capability<Protocol,R>>(object_address);
        }
    }


    /// Mints a specified `amount` of a fungible asset, authorized by protocol `P`.
    ///
    /// This function requires the caller to provide a reference to the protocol object `_p`.
    /// It then borrows the `Capability<P, MintRef>` associated with the `asset_metadata` object
    /// to perform the mint operation using `fungible_asset::mint`.
    ///
    /// # Type Parameters
    /// - `P`: The protocol type that authorizes the minting operation.
    ///
    /// # Arguments
    /// - `_p`: A reference to the protocol object `P`, proving authorization.
    /// - `asset_metadata`: An `Object<Metadata>` of the fungible asset to be minted.
    /// - `amount`: The quantity of the asset to mint.
    ///
    /// # Returns
    /// - A `FungibleAsset` struct representing the newly minted assets.
    ///
    /// # Acquires
    /// - `Capability`: Acquires (borrows globally) the `Capability<P, MintRef>` stored at the
    ///   `object_address(asset_metadata)`. This capability holds the `MintRef` necessary for minting.
    public fun mint<P>(_p: &P, asset_metadata: &Object<Metadata>, amount: u64): FungibleAsset acquires Capability {
        let cap = borrow_global<Capability<P, MintRef>>(object_address(asset_metadata));
        fungible_asset::mint(&cap.inner, amount)
    }

    /// Burns a given `FungibleAsset`, authorized by protocol `P`.
    ///
    /// Similar to `mint`, this requires a reference to the protocol object `_p`.
    /// It borrows the `Capability<P, fungible_asset::BurnRef>` from the `asset_metadata` object
    /// to perform the burn operation using `fungible_asset::burn`.
    ///
    /// # Type Parameters
    /// - `P`: The protocol type that authorizes the burning operation.
    ///
    /// # Arguments
    /// - `_p`: A reference to the protocol object `P`, proving authorization.
    /// - `asset_metadata`: An `Object<Metadata>` of the fungible asset whose instance is to be burned.
    /// - `asset`: The `FungibleAsset` instance to burn.
    ///
    /// # Acquires
    /// - `Capability`: Acquires (borrows globally) the `Capability<P, fungible_asset::BurnRef>` stored at the
    ///   `object_address(asset_metadata)`. This capability holds the `BurnRef` necessary for burning.
    public fun burn<P>(_p: &P, asset_metadata: &Object<Metadata>, asset: FungibleAsset) acquires Capability {
        let cap = borrow_global<Capability<P, fungible_asset::BurnRef>>(object_address(asset_metadata));
        fungible_asset::burn(&cap.inner, asset)
    }

    /// Withdraws a specified `amount` of a fungible asset from a `FungibleStore`, authorized by protocol `P`.
    ///
    /// Requires a reference to the protocol object `_p`. It borrows the `Capability<P, fungible_asset::TransferRef>`
    /// associated with the asset type of the `store` (derived from its metadata) to perform the
    /// withdrawal using `fungible_asset::withdraw_with_ref`.
    ///
    /// # Type Parameters
    /// - `P`: The protocol type that authorizes the withdrawal operation.
    ///
    /// # Arguments
    /// - `_p`: A reference to the protocol object `P`, proving authorization.
    /// - `store`: The `Object<FungibleStore>` from which to withdraw assets.
    /// - `amount`: The quantity of the asset to withdraw.
    ///
    /// # Returns
    /// - A `FungibleAsset` struct representing the withdrawn assets.
    ///
    /// # Acquires
    /// - `Capability`: Acquires (borrows globally) the `Capability<P, fungible_asset::TransferRef>` stored at the
    ///   address of the metadata object associated with the `store`. This capability holds the `TransferRef`
    ///   necessary for withdrawal.
    public fun withdraw<P>(_p: &P, store: Object<FungibleStore>, amount: u64): FungibleAsset acquires Capability {
        let cap = borrow_global<Capability<P, fungible_asset::TransferRef>>(object_address(&store_metadata(store)));
        fungible_asset::withdraw_with_ref(&cap.inner, store, amount)
    }

    /// Mutates the metadata of a fungible asset, authorized by protocol `P`.
    ///
    /// This function allows the protocol to modify various metadata fields of a fungible asset.
    /// It borrows the `Capability<P, fungible_asset::MutateMetadataRef>` from the asset metadata object
    /// to perform the mutation operation.
    ///
    /// # Type Parameters
    /// - `P`: The protocol type that authorizes the metadata mutation operation.
    ///
    /// # Arguments
    /// - `_p`: A reference to the protocol object `P`, proving authorization.
    /// - `metadata`: The `Object<Metadata>` of the fungible asset to mutate.
    /// - `name`: Optional new name for the asset.
    /// - `symbol`: Optional new symbol for the asset.
    /// - `decimals`: Optional new decimal places for the asset.
    /// - `icon_uri`: Optional new icon URI for the asset.
    /// - `project_uri`: Optional new project URI for the asset.
    ///
    /// # Acquires
    /// - `Capability<P, fungible_asset::MutateMetadataRef>` from the metadata object.
    public fun mutate_metadata<P>(
        _p: &P,
        metadata: Object<Metadata>,
        name: Option<String>,
        symbol: Option<String>,
        decimals: Option<u8>,
        icon_uri: Option<String>,
        project_uri: Option<String>,
    ) acquires Capability {
        let cap = borrow_global<Capability<P, fungible_asset::MutateMetadataRef>>(object_address(&metadata));
        fungible_asset::mutate_metadata(&cap.inner, name, symbol, decimals, icon_uri, project_uri)
    }

    /// Gets the raw supply of a fungible asset using protocol authorization.
    ///
    /// This function allows the protocol to directly read the supply of a fungible asset
    /// by borrowing the `Capability<P, fungible_asset::RawSupplyRef>` from the asset metadata object.
    ///
    /// # Type Parameters
    /// - `P`: The protocol type that authorizes the supply reading operation.
    ///
    /// # Arguments
    /// - `_p`: A reference to the protocol object `P`, proving authorization.
    /// - `metadata`: The `Object<Metadata>` of the fungible asset to query.
    ///
    /// # Returns
    /// - `Option<u128>` representing the current supply, or `None` if supply tracking is disabled.
    ///
    /// # Acquires
    /// - `Capability<P, fungible_asset::RawSupplyRef>` from the metadata object.
    public fun raw_supply<P>(_p: &P, metadata: Object<Metadata>): Option<u128> acquires Capability {
        let cap = borrow_global<Capability<P, fungible_asset::RawSupplyRef>>(object_address(&metadata));
        fungible_asset::supply_with_ref(&cap.inner, metadata)
    }

    /// Gets the raw balance of a fungible store using protocol authorization.
    ///
    /// This function allows the protocol to directly read the balance of a fungible store
    /// by borrowing the `Capability<P, fungible_asset::RawBalanceRef>` associated with the store's metadata.
    ///
    /// # Type Parameters
    /// - `P`: The protocol type that authorizes the balance reading operation.
    ///
    /// # Arguments
    /// - `_p`: A reference to the protocol object `P`, proving authorization.
    /// - `store`: The `Object<FungibleStore>` to query the balance of.
    ///
    /// # Returns
    /// - `u64` representing the current balance in the store.
    ///
    /// # Acquires
    /// - `Capability<P, fungible_asset::RawBalanceRef>` from the store's metadata object.
    public fun raw_balance<P>(_p: &P, store: Object<FungibleStore>): u64 acquires Capability {
        let cap = borrow_global<Capability<P, fungible_asset::RawBalanceRef>>(object_address(&store_metadata(store)));
        fungible_asset::balance_with_ref(&cap.inner, store)
    }

    #[view]
    /// Checks if a specific capability `R` is delegated to the protocol `Protocol` on the given fungible asset.
    /// This is a view function that can be used to query the delegation status without modifying state.
    ///
    /// # Type Parameters
    /// - `Protocol`: The phantom type representing the protocol.
    /// - `R`: The type of capability to check for (must have `store` ability).
    ///
    /// # Arguments
    /// - `object`: The address of the fungible asset object to check.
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
    /// # Requirements
    /// - The underlying fungible asset object must have `ExtendRef` delegated to `OldProtocol` (via `protocol_object` module).
    /// - The function uses the object's `ExtendRef` to authorize moving capabilities.
    public fun migrate<OldProtocol, NewProtocol, R: store>(
        old_protocol: &OldProtocol,
        object_address: address
    ) acquires Capability {
        if (exists<Capability<OldProtocol, R>>(object_address)) {
            let object_signer = protocol_object::protocol_object::object_signer(old_protocol, object_address);
            let Capability { inner } = move_from<Capability<OldProtocol, R>>(object_address);
            move_to(&object_signer, Capability<NewProtocol, R> { inner });
        }
    }

    /// Migrates all standard fungible asset capabilities from `OldProtocol` to `NewProtocol`.
    ///
    /// **Requirements:**
    /// - All capabilities should be in storage (not extracted) before calling this function
    /// - Capabilities that don't exist or are currently extracted will be silently skipped
    /// - The underlying object must have `ExtendRef` delegated to `OldProtocol`
    public fun migrate_all<OldProtocol, NewProtocol>(
        old_protocol: &OldProtocol,
        object_address: address
    ) acquires Capability {
        migrate<OldProtocol, NewProtocol, fungible_asset::MintRef>(old_protocol, object_address);
        migrate<OldProtocol, NewProtocol, fungible_asset::BurnRef>(old_protocol, object_address);
        migrate<OldProtocol, NewProtocol, fungible_asset::TransferRef>(old_protocol, object_address);
        migrate<OldProtocol, NewProtocol, fungible_asset::MutateMetadataRef>(old_protocol, object_address);
        migrate<OldProtocol, NewProtocol, fungible_asset::RawSupplyRef>(old_protocol, object_address);
        migrate<OldProtocol, NewProtocol, fungible_asset::RawBalanceRef>(old_protocol, object_address);
    }
}

