package com.example.parental_control_app

import android.app.admin.DeviceAdminReceiver
import android.content.Context
import android.content.Intent

class DeviceAdminReceiver : DeviceAdminReceiver() {
    override fun onDisableRequested(context: Context, intent: Intent): CharSequence? {
        // Send broadcast to main activity to trigger alert
        val broadcastIntent = Intent("com.example.parental_control_app.ADMIN_DISABLE_REQUESTED")
        context.sendBroadcast(broadcastIntent)
        
        return "WARNING: Disabling this will notify your parent immediately. Are you sure?"
    }

    override fun onEnabled(context: Context, intent: Intent) {
        super.onEnabled(context, intent)
    }

    override fun onDisabled(context: Context, intent: Intent) {
        super.onDisabled(context, intent)
    }
}
