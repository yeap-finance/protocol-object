/// @module protocol_object is object managed by a protocol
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
        ObjectCore,
        TransferRef,
        LinearTransferRef,
        object_address
    };

    const E_NOT_OBJECT: u64 = 1;

    struct Capability<phantom P, R> has key, store {
        inner: R
    }

    struct Ref<phantom P, R> {
        object: signer,
        inner: R
    }

    public fun ref<P, R>(self: &Ref<P, R>): &R {
        &self.inner
    }

    public fun extract_ref<Protocol, T: store>(_protocol: &Protocol, object_address: address): Ref<Protocol, T> acquires Capability {
        let obj_signer = object_signer(_protocol, object_address);
        let Capability { inner } = move_from<Capability<Protocol, T>>(object_address);
        Ref { object: obj_signer, inner }
    }

    public fun return_ref<Protocol, T: store>(ref: Ref<Protocol, T>) {
        let Ref { object, inner } = ref;
        // ensure object still exists
        assert!(
            object::is_object(address_of(&object)),
            error::invalid_state(E_NOT_OBJECT)
        );
        move_to(&object, Capability<Protocol, T> { inner });
    }

    public fun create_object<Protocol>(
        _protocol: &Protocol, owner: address, can_delete: bool, transferrable: bool
    ): ConstructorRef {
        let object_ref =
            if (can_delete) {
                object::create_object(owner)
            } else {
                object::create_sticky_object(owner)
            };
        let object_signer = object::generate_signer(&object_ref);
        if (!transferrable) {
            object::set_untransferable(&object_ref);
        };

        add_capabilities<Protocol>(&object_signer, &object_ref);
        object_ref
    }

    public fun delete<Protocol>(_protocol: &Protocol, object_address: address) acquires Capability {
        let Capability { inner: delete_ref } = move_from<Capability<Protocol, DeleteRef>>(object_address);
        object::delete(delete_ref);

        let Capability { inner: _ } = move_from<Capability<Protocol, ExtendRef>>(object_address);
        let Capability { inner: _ } = move_from<Capability<Protocol, DeriveRef>>(object_address);
        if (exists<Capability<Protocol, TransferRef>>(object_address)) {
            let Capability { inner: _ } = move_from<Capability<Protocol, TransferRef>>(object_address);
        };
    }

    public fun object_signer<Protocol>(_protocol: &Protocol, object_address: address): signer acquires Capability {
        object::generate_signer_for_extending(
            &borrow_global<Capability<Protocol, ExtendRef>>(object_address).inner
        )
    }

    public fun disable_ungated_transfer<Protocol>(_protocol: &Protocol, object_address: address) acquires Capability {
        object::disable_ungated_transfer(
            &borrow_global<Capability<Protocol, TransferRef>>(object_address).inner
        );
    }

    public fun enable_ungated_transfer<Protocol>(_protocol: &Protocol, object_address: address) acquires Capability {
        object::enable_ungated_transfer(
            &borrow_global<Capability<Protocol, TransferRef>>(object_address).inner
        );
    }

    public fun generate_linear_transfer_ref<Protocol>(
        _protocol: &Protocol, object_address: address
    ): LinearTransferRef acquires Capability {
        object::generate_linear_transfer_ref(
            &borrow_global<Capability<Protocol, TransferRef>>(object_address).inner
        )
    }

    public fun grant_permission<Protocol, T: key>(
        _protocol: &Protocol, permissioned_signer: &signer, object: Object<T>
    ) acquires Capability {
        object::grant_permission_with_transfer_ref(
            permissioned_signer,
            &borrow_global<Capability<Protocol, TransferRef>>(object_address(&object)).inner
        );
    }

    inline fun add_capabilities<Protocol>(object_signer: &signer, object_ref: &ConstructorRef) {
        move_to(
            object_signer,
            Capability<Protocol, ExtendRef> { inner: object::generate_extend_ref(object_ref) }
        );

        move_to(
            object_signer,
            Capability<Protocol, DeriveRef> { inner: object::generate_derive_ref(object_ref) }
        );
        if (object::can_generate_delete_ref(object_ref)) {
            move_to(
                object_signer,
                Capability<Protocol, DeleteRef> { inner: object::generate_delete_ref(object_ref) }
            );
        };

        if (!object::is_untransferable(object::object_from_constructor_ref<ObjectCore>(object_ref))) {
            move_to(
                object_signer,
                Capability<Protocol, TransferRef> { inner: object::generate_transfer_ref(object_ref) }
            )

        };

    }
}
