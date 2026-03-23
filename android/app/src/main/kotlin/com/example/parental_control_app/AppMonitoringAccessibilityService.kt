package com.example.parental_control_app

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.AccessibilityServiceInfo
import android.content.Intent
import android.view.accessibility.AccessibilityEvent
import io.flutter.plugin.common.MethodChannel

class AppMonitoringAccessibilityService : AccessibilityService() {

    companion object {
        var instance: AppMonitoringAccessibilityService? = null
        private val blockedApps = mutableSetOf<String>()
        private var methodChannel: MethodChannel? = null

        fun updateBlockedApps(packages: List<String>) {
            blockedApps.clear()
            blockedApps.addAll(packages)
        }

        fun setMethodChannel(channel: MethodChannel) {
            methodChannel = channel
        }
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this

        val info = AccessibilityServiceInfo().apply {
            eventTypes = AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED
            feedbackType = AccessibilityServiceInfo.FEEDBACK_GENERIC
            flags = AccessibilityServiceInfo.FLAG_INCLUDE_NOT_IMPORTANT_VIEWS
            notificationTimeout = 100
        }
        serviceInfo = info
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event?.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
            event.packageName?.toString()?.let { packageName ->
                if (blockedApps.contains(packageName)) {
                    // Go to home screen to prevent app from opening
                    performGlobalAction(GLOBAL_ACTION_HOME)
                    
                    // Trigger Flutter blocking overlay via MethodChannel
                    android.os.Handler(android.os.Looper.getMainLooper()).post {
                        // Bring app to foreground first
                        val intent = Intent(this, MainActivity::class.java)
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        intent.addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP)
                        intent.addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP)
                        intent.putExtra("blockedPackage", packageName)
                        startActivity(intent)

                        // Also invoke method channel as backup/trigger
                        methodChannel?.invokeMethod("showBlockingOverlay", mapOf(
                            "packageName" to packageName
                        ))
                    }
                }
            }
        }
    }

    override fun onInterrupt() {
        // Service was interrupted
    }

    override fun onDestroy() {
        super.onDestroy()
        instance = null
    }
}
