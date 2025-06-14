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
    public fun extract_ref<Protocol, T: store>(_protocol: &Protocol, object_address: address): Ref<Protocol, T> acquires Capability {
        let obj_signer = object_signer(_protocol, object_address);
        let Capability { inner } = move_from<Capability<Protocol, T>>(object_address);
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


    public fun delegate_all(asset_object_ref: &ConstructorRef) {
        delegate_mint_ref<fungible_asset::MintRef>(asset_object_ref);
        delegate_burn_ref<fungible_asset::BurnRef>(asset_object_ref);
        delegate_transfer_ref<fungible_asset::TransferRef>(asset_object_ref);
        delegate_mutate_metadata_ref<fungible_asset::MutateMetadataRef>(asset_object_ref);
        delegate_raw_supply_ref<fungible_asset::RawSupplyRef>(asset_object_ref);
        delegate_raw_balance_ref<fungible_asset::RawBalanceRef>(asset_object_ref);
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

    public fun revoke<Protocol, R: store>(
        _p: &Protocol, object_address: address
    ): R acquires Capability {
        // This function is used to remove the capability from the object.
        // It is useful for cleaning up capabilities that are no longer needed.
        let Capability { inner } = move_from<Capability<Protocol, R>>(object_address);
        inner
    }

    public fun revoke_all<Protocol>(
        _p: &Protocol, object_address: address
    ) acquires Capability {
        // This function revokes all capabilities from the object.
        // It is useful for cleaning up all capabilities that are no longer needed.
        revoke<Protocol, fungible_asset::MintRef>(_p, object_address);
        revoke<Protocol, fungible_asset::BurnRef>(_p, object_address);
        revoke<Protocol, fungible_asset::TransferRef>(_p, object_address);
        revoke<Protocol, fungible_asset::MutateMetadataRef>(_p, object_address);
        revoke<Protocol, fungible_asset::RawSupplyRef>(_p, object_address);
        revoke<Protocol, fungible_asset::RawBalanceRef>(_p, object_address);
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

    public fun raw_supply<P>(_p: &P, metadata: Object<Metadata>): Option<u128> acquires Capability {
        let cap = borrow_global<Capability<P, fungible_asset::RawSupplyRef>>(object_address(&metadata));
        fungible_asset::supply_with_ref(&cap.inner, metadata)
    }

    public fun raw_balance<P>(_p: &P, store: Object<FungibleStore>): u64 acquires Capability {
        let cap = borrow_global<Capability<P, fungible_asset::RawBalanceRef>>(object_address(&store_metadata(store)));
        fungible_asset::balance_with_ref(&cap.inner, store)
    }
}

