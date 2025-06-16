#[test_only]
module protocol_object::test_protocol_framework {
    use std::signer;
    use std::string;
    use std::option;
    use aptos_framework::object::{Self, ExtendRef, DeleteRef};
    use aptos_framework::fungible_asset::{Self, Metadata, MintRef, BurnRef};
    use protocol_object::protocol_object;
    use protocol_object::protocol_fungible_asset;

    struct TestProtocol has key, drop {
        name: string::String,
        admin: address,
    }

    struct TestData has key {
        value: u64,
    }

    #[test(admin = @0x123)]
    fun test_protocol_object_lifecycle(admin: &signer) acquires TestProtocol {
        let admin_addr = signer::address_of(admin);

        // Initialize protocol
        move_to(admin, TestProtocol {
            name: string::utf8(b"TestProtocol"),
            admin: admin_addr,
        });

        // Create object
        let constructor_ref = object::create_object(admin_addr);
        let object_addr = object::address_from_constructor_ref(&constructor_ref);

        // Delegate capabilities
        protocol_object::delegate_all<TestProtocol>(&constructor_ref);

        // Verify capabilities are delegated
        assert!(protocol_object::is_delegated<TestProtocol, ExtendRef>(object_addr), 1);
        assert!(protocol_object::is_delegated<TestProtocol, DeleteRef>(object_addr), 2);

        // Add test data to object
        let object_signer = object::generate_signer(&constructor_ref);
        move_to(&object_signer, TestData { value: 42 });

        // Test capability extraction and return
        let protocol = borrow_global<TestProtocol>(admin_addr);
        let extend_ref = protocol_object::extract_ref<TestProtocol, ExtendRef>(protocol, object_addr);

        // Verify we can't extract again (should fail)
        // let extend_ref2 = protocol_object::extract_ref<TestProtocol, ExtendRef>(protocol, object_addr);

        protocol_object::return_ref(extend_ref);

        // Verify capability is back
        assert!(protocol_object::is_delegated<TestProtocol, ExtendRef>(object_addr), 3);
    }

    #[test(admin = @0x123)]
    fun test_capability_revocation(admin: &signer) acquires TestProtocol {
        let admin_addr = signer::address_of(admin);

        // Initialize protocol
        move_to(admin, TestProtocol {
            name: string::utf8(b"TestProtocol"),
            admin: admin_addr,
        });

        // Create object
        let constructor_ref = object::create_object(admin_addr);
        let object_addr = object::address_from_constructor_ref(&constructor_ref);

        // Delegate capabilities
        protocol_object::delegate_extend_ref<TestProtocol>(&constructor_ref);
        protocol_object::delegate_delete_ref<TestProtocol>(&constructor_ref);

        // Verify capabilities exist
        assert!(protocol_object::is_delegated<TestProtocol, ExtendRef>(object_addr), 1);
        assert!(protocol_object::is_delegated<TestProtocol, DeleteRef>(object_addr), 2);

        // Revoke specific capability
        let protocol = borrow_global<TestProtocol>(admin_addr);
        let _extend_ref = protocol_object::revoke<TestProtocol, ExtendRef>(protocol, object_addr);

        // Verify it's no longer delegated
        assert!(!protocol_object::is_delegated<TestProtocol, ExtendRef>(object_addr), 3);
        assert!(protocol_object::is_delegated<TestProtocol, DeleteRef>(object_addr), 4);

        // Revoke all remaining capabilities
        protocol_object::revoke_all<TestProtocol>(protocol, object_addr);

        // Verify all are gone
        assert!(!protocol_object::is_delegated<TestProtocol, DeleteRef>(object_addr), 5);
    }

    #[test(admin = @0x123)]
    fun test_fungible_asset_protocol(admin: &signer) acquires TestProtocol {
        let admin_addr = signer::address_of(admin);

        // Initialize protocol
        move_to(admin, TestProtocol {
            name: string::utf8(b"TestTokenProtocol"),
            admin: admin_addr,
        });

        // Create fungible asset
        let constructor_ref = object::create_named_object(admin, b"test_token");
        let token_addr = object::address_from_constructor_ref(&constructor_ref);

        fungible_asset::add_fungibility(
            &constructor_ref,
            option::some(1000000u128), // max supply
            string::utf8(b"Test Token"),
            string::utf8(b"TEST"),
            8,
            string::utf8(b"https://example.com/icon.png"),
            string::utf8(b"https://example.com"),
        );

        // Delegate capabilities
        protocol_fungible_asset::delegate_mint_ref<TestProtocol>(&constructor_ref);
        protocol_fungible_asset::delegate_burn_ref<TestProtocol>(&constructor_ref);
        protocol_fungible_asset::delegate_transfer_ref<TestProtocol>(&constructor_ref);

        // Verify capabilities are delegated
        assert!(protocol_fungible_asset::is_delegated<TestProtocol, MintRef>(token_addr), 1);
        assert!(protocol_fungible_asset::is_delegated<TestProtocol, BurnRef>(token_addr), 2);

        // Test minting
        let protocol = borrow_global<TestProtocol>(admin_addr);
        let metadata = object::address_to_object<Metadata>(token_addr);
        let tokens = protocol_fungible_asset::mint<TestProtocol>(protocol, &metadata, 1000);

        // Test burning
        protocol_fungible_asset::burn<TestProtocol>(protocol, &metadata, tokens);

        // Test capability revocation
        let _mint_ref = protocol_fungible_asset::revoke<TestProtocol, MintRef>(protocol, token_addr);
        assert!(!protocol_fungible_asset::is_delegated<TestProtocol, MintRef>(token_addr), 3);

        // Test revoke all
        protocol_fungible_asset::revoke_all<TestProtocol>(protocol, token_addr);
        assert!(!protocol_fungible_asset::is_delegated<TestProtocol, BurnRef>(token_addr), 4);
    }

    #[test(admin = @0x123)]
    fun test_delegate_all_functions(admin: &signer) {
        let admin_addr = signer::address_of(admin);

        move_to(admin, TestProtocol {
            name: string::utf8(b"TestProtocol"),
            admin: admin_addr,
        });

        // Test protocol_object delegate_all
        let obj_constructor_ref = object::create_named_object(admin, b"test_obj_all");
        let obj_addr = object::address_from_constructor_ref(&obj_constructor_ref);

        protocol_object::delegate_all<TestProtocol>(&obj_constructor_ref);
        assert!(protocol_object::is_delegated<TestProtocol, ExtendRef>(obj_addr), 1);

        // Test protocol_fungible_asset delegate_all
        let token_constructor_ref = object::create_named_object(admin, b"test_token_all");
        let token_addr = object::address_from_constructor_ref(&token_constructor_ref);

        fungible_asset::add_fungibility(
            &token_constructor_ref,
            option::none(), // unlimited supply
            string::utf8(b"All Test Token"),
            string::utf8(b"ALL"),
            6,
            string::utf8(b""),
            string::utf8(b""),
        );

        protocol_fungible_asset::delegate_all<TestProtocol>(&token_constructor_ref);

        // Note: delegate_all uses capability types as protocol parameters
        assert!(protocol_fungible_asset::is_delegated<TestProtocol, MintRef>(token_addr), 2);
        assert!(protocol_fungible_asset::is_delegated<TestProtocol, BurnRef>(token_addr), 3);
    }
}
