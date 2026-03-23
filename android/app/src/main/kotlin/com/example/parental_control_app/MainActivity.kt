package com.example.parental_control_app

import android.app.ActivityManager
import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {

    private val CHANNEL = "com.example.parental_control_app/foreground_service"
    companion object {
        private const val NATIVE_CHANNEL = "com.app.native_channel"
        private var methodChannel: MethodChannel? = null

        fun emit(method: String, args: Map<String, Any?>) {
            methodChannel?.invokeMethod(method, args)
        }
    }

    private var foregroundChannel: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        // Existing screen-share foreground service control
        MethodChannel(flutterEngine!!.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "startService" -> {
                    startForegroundService(Intent(this, ScreenShareForegroundService::class.java))
                    result.success(null)
                }
                "stopService" -> {
                    stopService(Intent(this, ScreenShareForegroundService::class.java))
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        // Parental control native bridge channel for logs/events
        val bridge = MethodChannel(flutterEngine!!.dartExecutor.binaryMessenger, NATIVE_CHANNEL)
        methodChannel = bridge
        bridge.setMethodCallHandler { call, result ->
            when (call.method) {
                "startMonitoring" -> {
                    // TODO: start native listeners/services if needed
                    result.success(null)
                }
                "stopMonitoring" -> {
                    // TODO: stop native listeners/services if needed
                    result.success(null)
                }
                "getUsageStats" -> {
                    result.success(getUsageStats())
                }
                "getInstalledApps" -> {
                    result.success(getInstalledApps())
                }
                "blockApp" -> {
                    val packageName = call.argument<String>("packageName")
                    // TODO: Implement blocking logic (e.g., add to blocked list in shared prefs or DB)
                    result.success(null)
                }
                "unblockApp" -> {
                    val packageName = call.argument<String>("packageName")
                    // TODO: Implement unblocking logic
                    result.success(null)
                }
                "lockDevice" -> {
                    lockDevice()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        
        handleIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleIntent(intent)
    }

    private fun handleIntent(intent: Intent) {
        val blockedPackage = intent.getStringExtra("blockedPackage")
        if (blockedPackage != null) {
            // Delay slightly to ensure Flutter engine is ready
            // Delay to ensure Flutter engine is ready
            android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                if (foregroundChannel != null) {
                    foregroundChannel?.invokeMethod("showBlockingOverlay", mapOf("packageName" to blockedPackage))
                } else {
                    // Retry once more if channel is not ready
                    android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                        foregroundChannel?.invokeMethod("showBlockingOverlay", mapOf("packageName" to blockedPackage))
                    }, 1000)
                }
            }, 1000)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Existing native channel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "native_channel").apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "getUsageStats" -> result.success(getUsageStats())
                    "getInstalledApps" -> result.success(getInstalledApps())
                    "blockApp" -> {
                        val packageName = call.argument<String>("packageName")
                        result.success(packageName != null)
                    }
                    "unblockApp" -> {
                        val packageName = call.argument<String>("packageName")
                        result.success(packageName != null)
                    }
                    "lockDevice" -> {
                        lockDevice()
                        result.success(true)
                    }
                    "requestDeviceAdmin" -> {
                        try {
                            val intent = Intent(DevicePolicyManager.ACTION_ADD_DEVICE_ADMIN)
                            intent.putExtra(DevicePolicyManager.EXTRA_DEVICE_ADMIN, ComponentName(this@MainActivity, DeviceAdminReceiver::class.java))
                            intent.putExtra(DevicePolicyManager.EXTRA_ADD_EXPLANATION, "Enable this to prevent unauthorized uninstallation.")
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            Log.e("MainActivity", "Error requesting device admin", e)
                            result.success(false)
                        }
                    }
                    "isDeviceAdminActive" -> {
                        val devicePolicyManager = getSystemService(DEVICE_POLICY_SERVICE) as DevicePolicyManager
                        val isAdmin = devicePolicyManager.isAdminActive(ComponentName(this@MainActivity, DeviceAdminReceiver::class.java))
                        result.success(isAdmin)
                    }
                    else -> result.notImplemented()
                }
            }
        }

        // Foreground service channel
        foregroundChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, 
            "com.example.parental_control_app/foreground").apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "startService" -> {
                        val intent = Intent(this@MainActivity, MonitoringService::class.java)
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            startForegroundService(intent)
                        } else {
                            startService(intent)
                        }
                        result.success(true)
                    }
                    "stopService" -> {
                        val intent = Intent(this@MainActivity, MonitoringService::class.java)
                        stopService(intent)
                        result.success(true)
                    }
                    "isServiceRunning" -> {
                        result.success(isServiceRunning())
                    }
                    "openAccessibilitySettings" -> {
                        val intent = Intent(android.provider.Settings.ACTION_ACCESSIBILITY_SETTINGS)
                        startActivity(intent)
                        result.success(true)
                    }
                    "updateBlockedApps" -> {
                        val packages = call.argument<List<String>>("packages") ?: emptyList()
                        AppMonitoringAccessibilityService.updateBlockedApps(packages)
                        result.success(true)
                    }
                    "checkPermission" -> {
                        val permission = call.argument<String>("permission")
                        Log.d("MainActivity", "Checking permission: $permission")
                        when (permission) {
                            "usage_stats" -> {
                                val appOps = getSystemService(Context.APP_OPS_SERVICE) as android.app.AppOpsManager
                                val mode = appOps.checkOpNoThrow(android.app.AppOpsManager.OPSTR_GET_USAGE_STATS, 
                                    android.os.Process.myUid(), packageName)
                                val isGranted = mode == android.app.AppOpsManager.MODE_ALLOWED
                                Log.d("MainActivity", "Usage stats permission: $isGranted (mode: $mode)")
                                result.success(isGranted)
                            }
                            "accessibility" -> {
                                val enabledServices = android.provider.Settings.Secure.getString(
                                    contentResolver,
                                    android.provider.Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
                                )
                                Log.d("MainActivity", "Enabled accessibility services: $enabledServices")
                                
                                // Check for both possible formats
                                val ourServiceName1 = "${packageName}/.AppMonitoringAccessibilityService"
                                val ourServiceName2 = "${packageName}/com.example.parental_control_app.AppMonitoringAccessibilityService"
                                val isEnabled = enabledServices?.contains(ourServiceName1) == true || 
                                               enabledServices?.contains(ourServiceName2) == true ||
                                               enabledServices?.contains("AppMonitoringAccessibilityService") == true
                                
                                Log.d("MainActivity", "Accessibility permission: $isEnabled")
                                result.success(isEnabled)
                            }
                            "overlay" -> {
                                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                                    val isGranted = android.provider.Settings.canDrawOverlays(this@MainActivity)
                                    Log.d("MainActivity", "Overlay permission: $isGranted")
                                    result.success(isGranted)
                                } else {
                                    result.success(true)
                                }
                            }
                            "notification_listener" -> {
                                val flat = android.provider.Settings.Secure.getString(contentResolver, "enabled_notification_listeners")
                                // Check for full component name
                                val componentName1 = "${packageName}/.NotificationListener"
                                val componentName2 = "${packageName}/com.example.parental_control_app.NotificationListener"
                                val isEnabled = flat != null && (flat.contains(componentName1) || flat.contains(componentName2) || flat.contains("NotificationListener"))
                                Log.d("MainActivity", "Notification listener permission: $isEnabled (enabled: $flat)")
                                result.success(isEnabled)
                            }
                            else -> {
                                Log.d("MainActivity", "Unknown permission type: $permission")
                                result.success(false)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        }

        // Set the method channel reference in AccessibilityService for blocking overlay
        if (foregroundChannel != null) {
            AppMonitoringAccessibilityService.setMethodChannel(foregroundChannel!!)
        }
    }

    private fun isServiceRunning(): Boolean {
        val manager = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
        for (service in manager.getRunningServices(Integer.MAX_VALUE)) {
            if (MonitoringService::class.java.name == service.service.className) {
                return true
            }
        }
        return false
    }

    private fun lockDevice() {
        val devicePolicyManager = getSystemService(DEVICE_POLICY_SERVICE) as android.app.admin.DevicePolicyManager
        if (devicePolicyManager.isAdminActive(android.content.ComponentName(this, DeviceAdminReceiver::class.java))) {
            devicePolicyManager.lockNow()
        } else {
            // Request device admin permission (usually done in UI, but here we just log or toast)
            // android.widget.Toast.makeText(this, "Device Admin not enabled", android.widget.Toast.LENGTH_SHORT).show()
        }
    }

    private fun getUsageStats(): List<Map<String, Any>> {
        val usageStatsManager = getSystemService(USAGE_STATS_SERVICE) as android.app.usage.UsageStatsManager
        val calendar = java.util.Calendar.getInstance()
        val endTime = calendar.timeInMillis
        calendar.add(java.util.Calendar.DAY_OF_YEAR, -1)
        val startTime = calendar.timeInMillis

        val queryUsageStats = usageStatsManager.queryUsageStats(
            android.app.usage.UsageStatsManager.INTERVAL_DAILY, startTime, endTime
        )

        val stats = mutableListOf<Map<String, Any>>()
        val packageManager = packageManager

        for (usageStat in queryUsageStats) {
            if (usageStat.totalTimeInForeground > 0) {
                try {
                    val appInfo = packageManager.getApplicationInfo(usageStat.packageName, 0)
                    val appName = packageManager.getApplicationLabel(appInfo).toString()
                    stats.add(
                        mapOf(
                            "packageName" to usageStat.packageName,
                            "appName" to appName,
                            "usageTime" to (usageStat.totalTimeInForeground / 1000).toDouble(), // seconds
                            "lastUsed" to usageStat.lastTimeUsed
                        )
                    )
                } catch (e: Exception) {
                    // App might be uninstalled or system app without label
                }
            }
        }
        return stats
    }

    private fun getInstalledApps(): List<Map<String, Any>> {
        val packageManager = packageManager
        val apps = packageManager.getInstalledApplications(android.content.pm.PackageManager.GET_META_DATA)
        val installedApps = mutableListOf<Map<String, Any>>()

        for (app in apps) {
            if (packageManager.getLaunchIntentForPackage(app.packageName) != null) {
                val appName = packageManager.getApplicationLabel(app).toString()
                // Icon handling is complex to pass via method channel, skipping for now or send as bytes if needed
                installedApps.add(
                    mapOf(
                        "packageName" to app.packageName,
                        "appName" to appName,
                        "isBlocked" to false // Default
                    )
                )
            }
        }
        return installedApps
    }
}
