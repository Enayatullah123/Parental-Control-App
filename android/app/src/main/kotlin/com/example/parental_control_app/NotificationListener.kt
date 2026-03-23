package com.example.parental_control_app

import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

class NotificationListener : NotificationListenerService() {
    override fun onNotificationPosted(sbn: StatusBarNotification) {
        val extras = sbn.notification.extras
        val title = extras.getString("android.title")
        val text = extras.getCharSequence("android.text")?.toString()
        val pkg = sbn.packageName
        val data = mapOf(
            "id" to sbn.id.toString(),
            "package" to pkg,
            "title" to title,
            "messageSnippet" to (text ?: ""),
            "timestamp" to System.currentTimeMillis(),
            "direction" to "incoming"
        )
        MainActivity.emit("smsCaptured", data)
    }
}


