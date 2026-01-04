import os
import requests
from dotenv import load_dotenv
from telegram import Update
from telegram.ext import Application, MessageHandler, filters, ContextTypes

load_dotenv()
TOKEN = os.getenv('TELEGRAM_TOKEN')
# TOKEN_SUP = os.getenv('TELEGRAM_TOKEN_SUP')

async def echo(update: Update, context: ContextTypes.DEFAULT_TYPE):
    print("listening....")
    await update.message.reply_text(f"Received: {update.message.text}")

if __name__ == '__main__':
    app = Application.builder().token(TOKEN).build()
    app.add_handler(MessageHandler(filters.TEXT, echo))
    
    # app_suppler = Application.builder().token(TOKEN).build()
    # app_suppler.add_handler(MessageHandler(filters.TEXT, echo))
    
    app.run_polling()