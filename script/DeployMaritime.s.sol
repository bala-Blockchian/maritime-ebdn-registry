// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../src/MaritimeRegistry.sol";

contract DeployMaritime is Script {
    function run() external returns (MaritimeRegistry) {
        uint256 deployerPrivateKey = 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80;

        vm.startBroadcast(deployerPrivateKey);
        MaritimeRegistry registry = new MaritimeRegistry();
        vm.stopBroadcast();

        console.log("MaritimeRegistry deployed at:", address(registry));

        return registry;
    }
}

//todo :
//create the interaction script folow this flow 
// board case the tx 
//  function test_EndToEnd_BunkerLifecycle() public {
//         vm.startPrank(admin.addr);
//         registry.registerShip(IMO, chiefEng.addr);
//         registry.registerSupplier(SUPPLIER_ID, supplier.addr);
//         vm.stopPrank();

//         vm.prank(supplier.addr);
//         registry.nominateBunker(DELIVERY_ID, IMO, SUPPLIER_ID, EXPECTED_SULPHUR);

//         MaritimeRegistry.BunkerNote memory nominatedNote = registry.getNote(DELIVERY_ID);
//         assertEq(uint256(nominatedNote.status), uint256(MaritimeRegistry.BunkerStatus.Nominated));

//         uint256 finalDensity = 991;
//         uint256 finalQty = 500;
//         string memory sampleId = "SEAL-2026-X";

//         bytes32 messageHash =
//             keccak256(abi.encode(DELIVERY_ID, IMO, SUPPLIER_ID, finalDensity, EXPECTED_SULPHUR, finalQty, sampleId));
//         bytes32 ethSignedHash = MessageHashUtils.toEthSignedMessageHash(messageHash);

//         (uint8 vS, bytes32 rS, bytes32 sS) = vm.sign(supplier.privateKey, ethSignedHash);
//         bytes memory sigSupplier = abi.encodePacked(rS, sS, vS);

//         (uint8 vC, bytes32 rC, bytes32 sC) = vm.sign(chiefEng.privateKey, ethSignedHash);
//         bytes memory sigChief = abi.encodePacked(rC, sC, vC);
        
//         vm.prank(admin.addr);
//         registry.finalizeBunker(DELIVERY_ID, finalDensity, finalQty, sampleId, sigSupplier, sigChief);

//         MaritimeRegistry.BunkerNote memory finalNote = registry.getNote(DELIVERY_ID);
//         assertEq(uint256(finalNote.status), uint256(MaritimeRegistry.BunkerStatus.Finalized));
//         assertEq(finalNote.quantityMT, finalQty);
//         assertEq(finalNote.densityAt15C, finalDensity);
//         assertEq(keccak256(bytes(finalNote.sampleId)), keccak256(bytes(sampleId)));
//         assertEq(finalNote.signatureSupplier, sigSupplier);

//         (bool allValid, string memory verifiedImo, address recChief, address recBarge) =
//             registry.verifyStoredNote(DELIVERY_ID);

//         assertTrue(allValid, "Audit Failed: Signatures do not match storage");
//         assertEq(verifiedImo, IMO);
//         assertEq(recChief, chiefEng.addr);
//         assertEq(recBarge, supplier.addr);
//     }
// }


// forge script script/DeployMaritime.s.sol \
//     --rpc-url http://127.0.0.1:8545 \
//     --broadcast \
//     --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80 



// forge script script/DeployMaritime.s.sol     --rpc-url http://127.0.0.1:8545     --broadcast     --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80  --via-ir 
// MaritimeRegistry deployed at: 0x5FbDB2315678afecb367f032d93F642f64180aa3


//anvil --load-state state.json


// forge script script/DeployMaritime.s.sol --rpc-url http://127.0.0.1:8545 --broadcast --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80