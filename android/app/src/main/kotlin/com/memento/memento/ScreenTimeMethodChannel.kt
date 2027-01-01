package com.memento.memento

import android.accessibilityservice.AccessibilityServiceInfo
import android.app.AppOpsManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.PowerManager
import android.os.Process
import android.provider.Settings
import android.view.accessibility.AccessibilityManager
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Calendar
import java.util.TimeZone

object ScreenTimeMethodChannel {
    private const val CHANNEL = "com.memento.memento/usage_stats"

    fun register(context: Context, flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasUsagePermission" -> result.success(hasUsageStatsPermission(context))
                    "hasAccessibilityPermission" -> result.success(hasAccessibilityPermission(context))
                    "getAccessibilityDebugString" -> result.success(
                        Settings.Secure.getString(
                            context.contentResolver,
                            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
                        ) ?: ""
                    )
                    "openUsageAccessSettings" -> {
                        val intent = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
                            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        context.startActivity(intent)
                        result.success(null)
                    }
                    "openAccessibilitySettings" -> {
                        val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
                            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        context.startActivity(intent)
                        result.success(null)
                    }
                    "getTodayUsageMinutes" -> {
                        val packages = call.argument<List<String>>("packageNames") ?: emptyList()
                        result.success(getTodayUsageMinutes(context, packages))
                    }
                    "isIgnoringBatteryOptimizations" -> {
                        val pm = context.getSystemService(Context.POWER_SERVICE) as PowerManager
                        result.success(pm.isIgnoringBatteryOptimizations(context.packageName))
                    }
                    "requestIgnoreBatteryOptimizations" -> {
                        val intent = Intent(
                            Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                            Uri.parse("package:${context.packageName}")
                        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        context.startActivity(intent)
                        result.success(null)
                    }
                    "launchLockOverlay" -> {
                        val intent = Intent(context, LockOverlayActivity::class.java)
                            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        context.startActivity(intent)
                        result.success(true)
                    }
                    "hasExactAlarmPermission" -> {
                        val am = context.getSystemService(Context.ALARM_SERVICE) as android.app.AlarmManager
                        val granted = if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.S) {
                            am.canScheduleExactAlarms()
                        } else {
                            true
                        }
                        result.success(granted)
                    }
                    "openExactAlarmSettings" -> {
                        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.S) {
                            val intent = Intent(
                                Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,
                                Uri.parse("package:${context.packageName}")
                            ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            context.startActivity(intent)
                        }
                        result.success(null)
                    }
                    "setAppLimit" -> {
                        val pkg = call.argument<String>("packageName") ?: ""
                        val mins = call.argument<Int>("limitMinutes") ?: 0
                        if (pkg.isNotEmpty()) {
                            AppBlockerStore.setAppLimit(context, pkg, mins)
                        }
                        result.success(true)
                    }
                    "getAppLimits" -> {
                        result.success(AppBlockerStore.getAppLimits(context))
                    }
                    "grantTemporaryUnlock" -> {
                        val pkg = call.argument<String>("packageName") ?: ""
                        val mins = call.argument<Int>("minutes") ?: 5
                        if (pkg.isNotEmpty()) {
                            AppBlockerStore.grantTemporaryUnlock(context, pkg, mins)
                        }
                        result.success(true)
                    }
                    "getDiagnostics" -> {
                        val diag = AppBlockerStore.getDiagnostics(context).toMutableMap()
                        diag["usageGranted"] = hasUsageStatsPermission(context)
                        diag["accessibilityGranted"] = hasAccessibilityPermission(context)
                        val pm = context.getSystemService(Context.POWER_SERVICE) as PowerManager
                        diag["batteryUnrestricted"] = pm.isIgnoringBatteryOptimizations(context.packageName)
                        result.success(diag)
                    }
                    "openApp" -> {
                        val app = call.argument<String>("app")?.trim()?.lowercase() ?: ""
                        result.success(openAppByNameOrPackage(context, app))
                    }
                    "openWhatsAppMessage" -> {
                        val phone = call.argument<String>("phone") ?: ""
                        val message = call.argument<String>("message") ?: ""
                        result.success(openWhatsAppShare(context, phone, message))
                    }
                    else -> result.notImplemented()
                }
            }
    }

    fun hasUsageStatsPermission(context: Context): Boolean {
        val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = appOps.unsafeCheckOpNoThrow(
            AppOpsManager.OPSTR_GET_USAGE_STATS,
            Process.myUid(),
            context.packageName
        )
        if (mode == AppOpsManager.MODE_ALLOWED) return true
        if (mode == AppOpsManager.MODE_DEFAULT) {
            return context.checkCallingOrSelfPermission(
                android.Manifest.permission.PACKAGE_USAGE_STATS
            ) == PackageManager.PERMISSION_GRANTED
        }
        return false
    }

    fun hasAccessibilityPermission(context: Context): Boolean {
        val pkg = context.packageName
        val fullName = "$pkg/${InstagramBlockerService::class.java.name}".lowercase()
        val shortName = "$pkg/.InstagramBlockerService".lowercase()
        val enabled = Settings.Secure.getString(
            context.contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
        )?.lowercase() ?: ""
        val parts = enabled.split(":")
        if (parts.any { it == fullName || it == shortName }) {
            return true
        }
        val am = context.getSystemService(Context.ACCESSIBILITY_SERVICE) as AccessibilityManager
        val list = am.getEnabledAccessibilityServiceList(AccessibilityServiceInfo.FEEDBACK_ALL_MASK)
        return list.any { it.resolveInfo?.serviceInfo?.packageName == pkg }
    }

    fun getTodayUsageMinutes(context: Context, packageNames: List<String>): Map<String, Int> {
        val usageStatsManager =
            context.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val localZone = TimeZone.getDefault()
        val cal = Calendar.getInstance(localZone).apply {
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val start = cal.timeInMillis
        val end = System.currentTimeMillis()
        val totalsMs = mutableMapOf<String, Long>()
        val openStartMs = mutableMapOf<String, Long>()
        for (pkg in packageNames) totalsMs[pkg] = 0L

        val events = usageStatsManager.queryEvents(start, end)
        val event = UsageEvents.Event()
        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            val pkg = event.packageName ?: continue
            if (!packageNames.contains(pkg)) continue
            @Suppress("DEPRECATION")
            when (event.eventType) {
                UsageEvents.Event.ACTIVITY_RESUMED,
                UsageEvents.Event.MOVE_TO_FOREGROUND -> {
                    if (!openStartMs.containsKey(pkg)) {
                        openStartMs[pkg] = event.timeStamp
                    }
                }
                UsageEvents.Event.ACTIVITY_PAUSED,
                UsageEvents.Event.MOVE_TO_BACKGROUND -> {
                    val started = openStartMs.remove(pkg)
                    if (started != null && event.timeStamp > started) {
                        totalsMs[pkg] = (totalsMs[pkg] ?: 0L) + (event.timeStamp - started)
                    }
                }
            }
        }
        for ((pkg, started) in openStartMs) {
            if (end > started) {
                totalsMs[pkg] = (totalsMs[pkg] ?: 0L) + (end - started)
            }
        }

        val totals = mutableMapOf<String, Int>()
        for (pkg in packageNames) {
            totals[pkg] = ((totalsMs[pkg] ?: 0L) / 60000L).toInt()
        }

        if (totals.values.all { it == 0 }) {
            val stats = usageStatsManager.queryUsageStats(
                UsageStatsManager.INTERVAL_DAILY,
                start,
                end
            )
            for (item in stats) {
                if (packageNames.contains(item.packageName)) {
                    val mins = (item.totalTimeInForeground / 60000L).toInt()
                    totals[item.packageName] = (totals[item.packageName] ?: 0) + mins
                }
            }
        }
        AppBlockerStore.recordUsageUpdate(context)
        return totals
    }

    private fun openAppByNameOrPackage(context: Context, app: String): Boolean {
        val pkg = when (app) {
            "whatsapp" -> "com.whatsapp"
            "instagram" -> "com.instagram.android"
            "youtube" -> "com.google.android.youtube"
            "calendar" -> "com.google.android.calendar"
            "chrome" -> "com.android.chrome"
            "gmail" -> "com.google.android.gm"
            "spotify" -> "com.spotify.music"
            "signaldesk", "memento" -> context.packageName
            else -> app
        }
        val launch = context.packageManager.getLaunchIntentForPackage(pkg) ?: return false
        launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        context.startActivity(launch)
        return true
    }

    private fun openWhatsAppShare(context: Context, phone: String, message: String): Boolean {
        return try {
            val digits = phone.replace(Regex("[^0-9]"), "")
            val uri = if (digits.isNotEmpty()) {
                Uri.parse("https://wa.me/$digits?text=${Uri.encode(message)}")
            } else {
                Uri.parse("https://wa.me/?text=${Uri.encode(message)}")
            }
            val intent = Intent(Intent.ACTION_VIEW, uri).apply {
                setPackage("com.whatsapp")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }
}
