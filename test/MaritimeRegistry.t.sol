// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/MaritimeRegistry.sol";

contract MaritimeRegistryTest is Test {
    MaritimeRegistry public registry;

    Vm.Wallet public admin;
    Vm.Wallet public supplier;
    Vm.Wallet public chiefEng;

    string constant IMO = "IMO9876543";
    uint256 constant SUPPLIER_ID = 5500;
    bytes32 constant DELIVERY_ID = keccak256("Bunker_Job_001");
    uint256 constant EXPECTED_SULPHUR = 49; // 0.49%

    function setUp() public {
        admin = vm.createWallet("admin_wallet");
        supplier = vm.createWallet("supplier_wallet");
        chiefEng = vm.createWallet("chief_engineer_wallet");

        vm.prank(admin.addr);
        registry = new MaritimeRegistry();
    }

    function test_InitialOwnership() public view {
        assertEq(registry.owner(), admin.addr);
    }

    function test_Registration() public {
        vm.startPrank(admin.addr);
        registry.registerShip(IMO, chiefEng.addr);
        registry.registerSupplier(SUPPLIER_ID, supplier.addr);
        vm.stopPrank();

        assertEq(registry.shipToChiefEng(IMO), chiefEng.addr);
        assertEq(registry.supplierToBarge(SUPPLIER_ID), supplier.addr);
    }

    function test_Nomination() public {
        test_Registration();

        vm.startPrank(supplier.addr);
        vm.expectEmit(true, false, false, true);
        emit MaritimeRegistry.BunkerNominated(DELIVERY_ID, IMO, SUPPLIER_ID);

        registry.nominateBunker(DELIVERY_ID, IMO, SUPPLIER_ID, 49);
        vm.stopPrank();

        MaritimeRegistry.BunkerNote memory note = registry.getNote(DELIVERY_ID);
        assertEq(uint256(note.status), uint256(MaritimeRegistry.BunkerStatus.Nominated));
        assertEq(note.imoNumber, IMO);
        assertEq(note.sulphurContent, 49);
    }

    function test_FinalizeBunker() public {
        test_Nomination();

        uint256 finalDensity = 991;
        uint256 finalQty = 500;
        string memory sampleId = "SEAL-2026";

        bytes32 messageHash = keccak256(abi.encode(DELIVERY_ID, IMO, SUPPLIER_ID, finalDensity, 49, finalQty, sampleId));
        bytes32 ethSignedHash = MessageHashUtils.toEthSignedMessageHash(messageHash);

        (uint8 vS, bytes32 rS, bytes32 sS) = vm.sign(supplier.privateKey, ethSignedHash);
        bytes memory sigSupplier = abi.encodePacked(rS, sS, vS);

        (uint8 vC, bytes32 rC, bytes32 sC) = vm.sign(chiefEng.privateKey, ethSignedHash);
        bytes memory sigChief = abi.encodePacked(rC, sC, vC);

        vm.prank(admin.addr);
        registry.finalizeBunker(DELIVERY_ID, finalDensity, finalQty, sampleId, sigSupplier, sigChief);

        MaritimeRegistry.BunkerNote memory note = registry.getNote(DELIVERY_ID);
        assertEq(uint256(note.status), uint256(MaritimeRegistry.BunkerStatus.Finalized));
    }

    function test_EndToEnd_BunkerLifecycle() public {
        vm.startPrank(admin.addr);
        registry.registerShip(IMO, chiefEng.addr);
        registry.registerSupplier(SUPPLIER_ID, supplier.addr);
        vm.stopPrank();

        vm.prank(supplier.addr);
        registry.nominateBunker(DELIVERY_ID, IMO, SUPPLIER_ID, EXPECTED_SULPHUR);

        MaritimeRegistry.BunkerNote memory nominatedNote = registry.getNote(DELIVERY_ID);
        assertEq(uint256(nominatedNote.status), uint256(MaritimeRegistry.BunkerStatus.Nominated));

        uint256 finalDensity = 991;
        uint256 finalQty = 500;
        string memory sampleId = "SEAL-2026-X";

        bytes32 messageHash =
            keccak256(abi.encode(DELIVERY_ID, IMO, SUPPLIER_ID, finalDensity, EXPECTED_SULPHUR, finalQty, sampleId));
        bytes32 ethSignedHash = MessageHashUtils.toEthSignedMessageHash(messageHash);

        (uint8 vS, bytes32 rS, bytes32 sS) = vm.sign(supplier.privateKey, ethSignedHash);
        bytes memory sigSupplier = abi.encodePacked(rS, sS, vS);

        (uint8 vC, bytes32 rC, bytes32 sC) = vm.sign(chiefEng.privateKey, ethSignedHash);
        bytes memory sigChief = abi.encodePacked(rC, sC, vC);
        
        vm.prank(admin.addr);
        registry.finalizeBunker(DELIVERY_ID, finalDensity, finalQty, sampleId, sigSupplier, sigChief);

        MaritimeRegistry.BunkerNote memory finalNote = registry.getNote(DELIVERY_ID);
        assertEq(uint256(finalNote.status), uint256(MaritimeRegistry.BunkerStatus.Finalized));
        assertEq(finalNote.quantityMT, finalQty);
        assertEq(finalNote.densityAt15C, finalDensity);
        assertEq(keccak256(bytes(finalNote.sampleId)), keccak256(bytes(sampleId)));
        assertEq(finalNote.signatureSupplier, sigSupplier);

        (bool allValid, string memory verifiedImo, address recChief, address recBarge) =
            registry.verifyStoredNote(DELIVERY_ID);

        assertTrue(allValid, "Audit Failed: Signatures do not match storage");
        assertEq(verifiedImo, IMO);
        assertEq(recChief, chiefEng.addr);
        assertEq(recBarge, supplier.addr);
    }
}
