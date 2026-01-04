import os
import json
from web3 import Web3
from dotenv import load_dotenv
from eth_account.messages import encode_defunct
import requests
import time


load_dotenv()

class MaritimeClient:
    def __init__(self, rpc_url, contract_address, abi_path):
        self.w3 = Web3(Web3.HTTPProvider(rpc_url))
        if not self.w3.is_connected():
            raise Exception("Failed to connect to the blockchain node")

        self.admin_private_key = os.getenv("PRIVATE_KEY")
        self.admin_account = self.w3.eth.account.from_key(self.admin_private_key)
        
        with open(abi_path, 'r') as f:
            contract_json = json.load(f)
            abi = contract_json['abi'] if 'abi' in contract_json else contract_json
        
        self.contract = self.w3.eth.contract(address=contract_address, abi=abi)

    def register_ship(self, imo, chief_eng_address):
        print(f"Registering Ship: {imo}...")
        return self._send_transaction(
            self.contract.functions.registerShip(imo, chief_eng_address),
            self.admin_private_key
        )

    def register_supplier(self, supplier_id, barge_address):
        print(f"Registering Supplier ID: {supplier_id}...")
        return self._send_transaction(
            self.contract.functions.registerSupplier(supplier_id, barge_address),
            self.admin_private_key
        )

    def nominate_bunker(self, delivery_id, imo, supplier_id, expected_sulphur, barge_private_key):
        """
        Calls nominateBunker. 
        Note: The 'barge_private_key' must belong to the address registered for this supplier_id.
        """
        print(f"Nominating Bunker for Delivery: {delivery_id.hex()}...")
        return self._send_transaction(
            self.contract.functions.nominateBunker(delivery_id, imo, supplier_id, expected_sulphur),
            barge_private_key
        )
    
    def finalize_bunker(self, delivery_id, density, qty, sample_id, supplier_key, chief_key):
        note = self.contract.functions.getNote(delivery_id).call()
    
        token = ""
        chat_id = ""
        
        bunker_details = (
            f" *BUNKER FINALIZATION REQUEST*\n\n"
            f" *Delivery ID:* `{delivery_id.hex()[:]}`\n"
            f" *IMO:* {note[0]}\n"
            f" *Density:* {density}\n"
            f" *Quantity:* {qty} MT\n"
            f" *Sample ID:* {sample_id}\n\n"
            f"Reply with *'SIGN'* to authorize this transaction."
        )

        print("Sending bunker details to Chief Engineer via Telegram...")
        requests.post(f"https://api.telegram.org/bot{token}/sendMessage", 
                     data={"chat_id": chat_id, "text": bunker_details, "parse_mode": "Markdown"})

        print(" Waiting for Telegram approval (Reply 'SIGN' in the bot)...")
        approved = False
        timeout = 60  
        start_time = time.time()

        while time.time() - start_time < timeout:
            updates = requests.get(f"https://api.telegram.org/bot{token}/getUpdates").json()
            if updates["result"]:
                last_msg = updates["result"][-1]["message"]["text"]
                if last_msg.upper() == "SIGN":
                    print(" Approval received via Telegram!")
                    approved = True
                    break
            time.sleep(3)

        if not approved:
            raise Exception(" Transaction aborted: Telegram approval timed out or denied.")
        
        message_hash = Web3.solidity_keccak(
            ['bytes32', 'string', 'uint256', 'uint256', 'uint256', 'uint256', 'string'],
            [delivery_id, note[0], note[1], density, note[3], qty, sample_id]
        )

        msg_eth_signed = encode_defunct(message_hash)
        
        sig_supplier = self.w3.eth.account.sign_message(msg_eth_signed, private_key=supplier_key).signature
        sig_chief = self.w3.eth.account.sign_message(msg_eth_signed, private_key=chief_key).signature

        receipt = self._send_transaction(
            self.contract.functions.finalizeBunker(
                delivery_id, density, qty, sample_id, sig_supplier, sig_chief
            ),
            self.admin_private_key
        )

        if receipt.status == 1:
            tx_hash_hex = receipt.transactionHash.hex()
            self.notify_telegram_success(delivery_id, tx_hash_hex, qty)
        
        return receipt

    def _send_transaction(self, contract_function, private_key):
        """Helper method to handle the blockchain boilerplate with a specific key"""
        account = self.w3.eth.account.from_key(private_key)
        nonce = self.w3.eth.get_transaction_count(account.address)
        
        txn = contract_function.build_transaction({
            'chainId': self.w3.eth.chain_id,
            'gas': 300000,
            'gasPrice': self.w3.eth.gas_price,
            'nonce': nonce,
        })

        signed_txn = self.w3.eth.account.sign_transaction(txn, private_key=private_key)
        tx_hash = self.w3.eth.send_raw_transaction(signed_txn.raw_transaction)
        return self.w3.eth.wait_for_transaction_receipt(tx_hash)
    
    
    def notify_telegram_success(self, delivery_id, tx_hash, qty):
            """Sends the final transaction confirmation to the Telegram Bot"""
            token = ''
            chat_id = ""


            success_message = (
                f" *eBDN SUCCESSFULLY FINALIZED*\n\n"
                f" *Delivery ID:* `{delivery_id.hex()[:12]}...`\n"
                f" *Final Qty:* {qty} MT\n"
                f" *Tx Hash:* [{tx_hash[:18]}...]\n\n"
                f" The bunker record is now immutable on the blockchain."
            )

            try:
                requests.post(
                    f"https://api.telegram.org/bot{token}/sendMessage",
                    data={"chat_id": chat_id, "text": success_message, "parse_mode": "Markdown"}
                )
                print(" Telegram notification sent successfully!")
            except Exception as e:
                print(f" Failed to send Telegram notification: {e}")
    

def main():
    RPC_URL = os.getenv("LOCAL_RPC_URL", "http://127.0.0.1:8545")
    CONTRACT_ADDRESS = os.getenv("CONTRACT_ADDRESS", "0x5FbDB2315678afecb367f032d93F642f64180aa3") 
    ABI_PATH = "../out/MaritimeRegistry.sol/MaritimeRegistry.json"

    client = MaritimeClient(RPC_URL, CONTRACT_ADDRESS, ABI_PATH)

    test_imo = "IMO9876543"
    chief_key = "0x5de4111afa1a4b94908f83103eb1f1706367c2e68ca870fc3fb9a804cdab365a"
    chief_addr = '0x3C44CdDdB6a900fa2b585dd299e03d12FA4293BC'
    
    barge_key = "0x59c6995e998f97a5a0044966f0945389dc9e86dae88c7a8412f4603b6b78690d"
    barge_addr = '0x70997970C51812dc3A010C7d01b50e0d17dc79C8'
    delivery_id = client.w3.keccak(text="Bunker_Job_001")

    try:
        client.register_ship(test_imo, chief_addr)
        client.register_supplier(5500, barge_addr)
        client.nominate_bunker(delivery_id, test_imo, 5500, 49, barge_key)
        receipt = client.finalize_bunker(delivery_id, 991, 500000, "SEAL-2026", barge_key, chief_key)
        
        print(f"TRANSACTION FINALIZED!")
        print(f"Tx Hash: {receipt.transactionHash.hex()}")
    except Exception as e:
        print(f"Transaction Failed: {e}")

if __name__ == "__main__":
    main()