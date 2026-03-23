package com.example.parental_control_app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.telephony.TelephonyManager

class CallStateReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val state = intent.getStringExtra(TelephonyManager.EXTRA_STATE)
        val incomingNumber = intent.getStringExtra(TelephonyManager.EXTRA_INCOMING_NUMBER)
        if (state != null) {
            val data = mutableMapOf<String, Any?>(
                "id" to System.currentTimeMillis().toString(),
                "phoneNumber" to incomingNumber,
                "timestamp" to System.currentTimeMillis()
            )
            when (state) {
                TelephonyManager.EXTRA_STATE_RINGING -> data["direction"] = "incoming"
                TelephonyManager.EXTRA_STATE_OFFHOOK -> data["direction"] = "active"
                TelephonyManager.EXTRA_STATE_IDLE -> data["direction"] = "ended"
            }
            MainActivity.emit("callCaptured", data)
        }
    }
}


