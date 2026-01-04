
# Maritime eBDN Blockchain Registry

An immutable, decentralized registry for electronic Bunker Delivery Notes (eBDN) designed to streamline fuel procurement, reduce dispute resolution times, and ensure regulatory compliance in the maritime industry.

## Project Overview

This project provides a secure "handshake" protocol between bunker suppliers (barges) and vessel representatives (chief engineers). By utilizing ECDSA cryptographic signatures and a smart-contract-based state machine, the system ensures that fuel quantity and quality data cannot be altered once agreed upon by both parties.

## Key Features

* **Cryptographic Multi-Signature Handshake:** Requires valid signatures from both the Supplier and the Chief Engineer to finalize a delivery.
* **Decentralized Registry:** Maintains a permanent record of IMO numbers, Supplier IDs, and fuel specifications (Density, Sulphur content).
* **Human-in-the-Loop Verification:** Integrated with a Telegram-based approval system to simulate real-world physical confirmation by crew members.
* **Automated Audit Trail:** Each transaction generates a unique hash, providing a verifiable link to the maritime ledger.

## Technical Architecture

The system is built using a modern blockchain stack:

* **Smart Contracts:** Solidity (developed with the Foundry framework).
* **Backend Integration:** Python (utilizing Web3.py for blockchain interaction).
* **Security:** OpenZeppelin ECDSA libraries for signature recovery and EIP-191 compliance.
* **Simulation Environment:** Anvil (local Ethereum node).

## State Machine Logic

The lifecycle of a Bunker Delivery Note (BDN) follows a strict state transition:

2. **Nominated:** A barge initiates the bunker delivery with expected sulphur content.
3. **Finalized:** Both parties have provided signatures, and fuel data (quantity/density) is locked.

## Prerequisites

* Foundry (Forge & Anvil)
* Python 3.12+
* Telegram Bot API Token

## Execution Flow

1. **Registration:** The administrator registers the Vessel IMO and the Supplier ID on-chain.
2. **Nomination:** The Supplier triggers a bunker job via the Python client.
3. **Approval:** The Chief Engineer receives a notification via Telegram and must reply with "SIGN".
4. **Settlement:** The Python backend generates the EIP-191 signatures and submits them to the `finalizeBunker` function.

---