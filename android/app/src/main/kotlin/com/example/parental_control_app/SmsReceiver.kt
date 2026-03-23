package com.example.parental_control_app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.provider.Telephony

class SmsReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (Telephony.Sms.Intents.SMS_RECEIVED_ACTION == intent.action) {
            val bundle: Bundle? = intent.extras
            val msgs = Telephony.Sms.Intents.getMessagesFromIntent(intent)
            for (msg in msgs) {
                val data = mapOf(
                    "id" to System.currentTimeMillis().toString(),
                    "direction" to "incoming",
                    "phoneNumber" to msg.originatingAddress,
                    "messageSnippet" to msg.messageBody.take(100),
                    "timestamp" to System.currentTimeMillis()
                )
                MainActivity.emit("smsCaptured", data)
            }
        }
    }
}


