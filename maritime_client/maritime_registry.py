import os
import json
from web3 import Web3
from dotenv import load_dotenv

load_dotenv()

class MaritimeClient:
    def __init__(self, rpc_url, contract_address, abi_path):
        self.w3 = Web3(Web3.HTTPProvider(rpc_url))
        if not self.w3.is_connected():
            raise Exception("Failed to connect to the blockchain node")

        self.private_key = os.getenv("PRIVATE_KEY")
        self.account = self.w3.eth.account.from_key(self.private_key)
        
        with open(abi_path, 'r') as f:
            contract_json = json.load(f)
            abi = contract_json['abi'] if 'abi' in contract_json else contract_json
        
        self.contract = self.w3.eth.contract(address=contract_address, abi=abi)

    def register_ship(self, imo, chief_eng_address):
        """Calls the registerShip function on the smart contract"""

        print(f"Registering Ship: {imo} with Chief Engineer: {chief_eng_address}...")

        nonce = self.w3.eth.get_transaction_count(self.account.address)
        txn = self.contract.functions.registerShip(
            imo, 
            chief_eng_address
        ).build_transaction({
            'chainId': self.w3.eth.chain_id,
            'gas': 200000,
            'gasPrice': self.w3.eth.gas_price,
            'nonce': nonce,
        })

        signed_txn = self.w3.eth.account.sign_transaction(txn, private_key=self.private_key)
        tx_hash = self.w3.eth.send_raw_transaction(signed_txn.raw_transaction)
        
        receipt = self.w3.eth.wait_for_transaction_receipt(tx_hash)
        return receipt
    
    #create the function to call the registerSupplier

def main():
    RPC_URL = os.getenv("LOCAL_RPC_URL", "http://127.0.0.1:8545")
    CONTRACT_ADDRESS = "0x5FbDB2315678afecb367f032d93F642f64180aa3" 
    ABI_PATH = "../out/MaritimeRegistry.sol/MaritimeRegistry.json"

    client = MaritimeClient(RPC_URL, CONTRACT_ADDRESS, ABI_PATH)

    test_imo = "IMO9876543"
    test_chief_eng = "0x70997970C51812dc3A010C7d01b50e0d17dc79C8" #anvil 1 

    try:
        receipt = client.register_ship(test_imo, test_chief_eng)
        print(f"Success! Transaction Hash: {receipt.transactionHash.hex()}")
        print(f"Status: {'Confirmed' if receipt.status == 1 else 'Failed'}")
        #call the function here 
    except Exception as e:
        print(f"Error: {e}")

if __name__ == "__main__":
    main()