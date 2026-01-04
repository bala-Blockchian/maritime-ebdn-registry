import requests
import json

def get_bot_chat_id(token):
    url = f"https://api.telegram.org/bot{token}/getUpdates"
    print(" Fetching updates from Telegram...")
    
    try:
        response = requests.get(url)
        data = response.json()

        if not data["result"]:
            print(" No messages found!")
            print(" Please open your Telegram bot and send it a message (like 'Hello') first.")
            return

        last_update = data["result"][-1]
        chat_id = last_update["message"]["chat"]["id"]
        user_name = last_update["message"]["from"].get("first_name", "User")

        print("-" * 30)
        print(f" Success! Found last message from: {user_name}")
        print(f" Your Chat ID is: {chat_id}")
        print("-" * 30)
        print(f"\nCopy this ID into your 'finalize_bunker' script.")

    except Exception as e:
        print(f" Error fetching ID: {e}")


if __name__ == "__main__":
    BOT_TOKEN = ""
    get_bot_chat_id(BOT_TOKEN)



#  Success! Found last message from: Balamurugan
#  Your Chat ID is: 8508553850