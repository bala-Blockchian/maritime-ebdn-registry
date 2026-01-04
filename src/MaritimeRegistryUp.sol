// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ECDSA} from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import {MessageHashUtils} from "@openzeppelin/contracts/utils/cryptography/MessageHashUtils.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

contract MaritimeRegistry is Ownable {
    using ECDSA for bytes32;
    using MessageHashUtils for bytes32;

    enum BunkerStatus {
        None,
        Nominated,
        Finalized
    }

    struct BunkerNote {
        string imoNumber;
        uint256 supplierId;
        uint256 densityAt15C;
        uint256 sulphurContent;
        uint256 quantityMT;
        uint256 flashpoint;     
        bytes32 pdfHash;       
        string sampleId;
        uint256 timestamp;
        BunkerStatus status;
        bytes signatureSupplier; 
        bytes signatureChiefEng; 
    }

    mapping(string => address) public shipToChiefEng;
    mapping(uint256 => address) public supplierToBarge;
    mapping(bytes32 => BunkerNote) public bunkerNotes;

    event BunkerNominated(bytes32 indexed deliveryId, string imo, uint256 supplierId);
    event BunkerFinalized(bytes32 indexed deliveryId, uint256 finalQuantity, bytes32 pdfHash);

    constructor() Ownable(msg.sender) {}

    function registerShip(string calldata _imo, address _chiefEng) external onlyOwner {
        shipToChiefEng[_imo] = _chiefEng;
    }

    function registerSupplier(uint256 _supplierId, address _barge) external onlyOwner {
        supplierToBarge[_supplierId] = _barge;
    }

    function nominateBunker(
        bytes32 _deliveryId, 
        string calldata _imo, 
        uint256 _supplierId, 
        uint256 _expectedSulphur
    ) external {
        require(msg.sender == supplierToBarge[_supplierId], "Only authorized barge can nominate");
        require(bunkerNotes[_deliveryId].status == BunkerStatus.None, "Delivery ID already exists");
        require(shipToChiefEng[_imo] != address(0), "Ship not registered in registry");

        bunkerNotes[_deliveryId].imoNumber = _imo;
        bunkerNotes[_deliveryId].supplierId = _supplierId;
        bunkerNotes[_deliveryId].sulphurContent = _expectedSulphur;
        bunkerNotes[_deliveryId].status = BunkerStatus.Nominated;

        emit BunkerNominated(_deliveryId, _imo, _supplierId);
    }

    function finalizeBunker(
        bytes32 _deliveryId,
        uint256 _finalDensity,
        uint256 _finalQty,
        uint256 _flashpoint,
        bytes32 _pdfHash,
        string calldata _sampleId,
        bytes calldata _sigSupplier,
        bytes calldata _sigChiefEng
    ) external {
        BunkerNote storage note = bunkerNotes[_deliveryId];
        require(note.status == BunkerStatus.Nominated, "Bunker not nominated");
        require(_flashpoint >= 60, "Safety Alert: Flashpoint below 60C limit");

        bytes32 messageHash = keccak256(
            abi.encode(
                _deliveryId,
                note.imoNumber,
                note.supplierId,
                _finalDensity,
                note.sulphurContent,
                _finalQty,
                _flashpoint,
                _pdfHash,
                _sampleId
            )
        ).toEthSignedMessageHash();

        address recoveredSupplier = messageHash.recover(_sigSupplier);
        address recoveredChief = messageHash.recover(_sigChiefEng);

        require(recoveredSupplier == supplierToBarge[note.supplierId], "Invalid Supplier Signature");
        require(recoveredChief == shipToChiefEng[note.imoNumber], "Invalid Chief Engineer Signature");

        note.densityAt15C = _finalDensity;
        note.quantityMT = _finalQty;
        note.flashpoint = _flashpoint;
        note.pdfHash = _pdfHash;
        note.sampleId = _sampleId;
        note.signatureSupplier = _sigSupplier;
        note.signatureChiefEng = _sigChiefEng;
        note.timestamp = block.timestamp;
        note.status = BunkerStatus.Finalized;

        emit BunkerFinalized(_deliveryId, _finalQty, _pdfHash);
    }

    function verifyStoredNote(bytes32 _deliveryId)
        external
        view
        returns (bool allSignaturesValid, string memory imoVerified, address recoveredChief, address recoveredBarge)
    {
        BunkerNote storage note = bunkerNotes[_deliveryId];
        require(note.status == BunkerStatus.Finalized, "Bunker note not finalized");

        bytes32 messageHash = keccak256(
            abi.encode(
                _deliveryId,
                note.imoNumber,
                note.supplierId,
                note.densityAt15C,
                note.sulphurContent,
                note.quantityMT,
                note.flashpoint,
                note.pdfHash,
                note.sampleId
            )
        ).toEthSignedMessageHash();

        address actualBarge = messageHash.recover(note.signatureSupplier);
        address actualChief = messageHash.recover(note.signatureChiefEng);

        bool supplierMatch = (actualBarge == supplierToBarge[note.supplierId]);
        bool shipMatch = (actualChief == shipToChiefEng[note.imoNumber]);

        return ((supplierMatch && shipMatch), note.imoNumber, actualChief, actualBarge);
    }

    function getNote(bytes32 _deliveryId) external view returns (BunkerNote memory) {
        return bunkerNotes[_deliveryId];
    }
}