package com.memento.memento

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

object AppBlockerStore {
    private const val PREFS_NAME = "memento_app_blocker_prefs"
    private const val KEY_LIMITS_JSON = "app_limits_json"
    private const val KEY_UNLOCKS_JSON = "temp_unlocks_json"
    private const val KEY_WARNINGS_JSON = "warnings_sent_json"
    private const val KEY_LAST_USAGE_MS = "last_usage_update_ms"
    private const val KEY_LAST_BLOCKER_EVENT = "last_blocker_event"
    private const val KEY_LAST_BLOCKER_MS = "last_blocker_ms"

    private fun prefs(context: Context): SharedPreferences =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun getAppLimits(context: Context): Map<String, Int> {
        val raw = prefs(context).getString(KEY_LIMITS_JSON, null)
        if (raw.isNullOrBlank()) {
            // Default Instagram limit preserved for backward compatibility
            return mapOf("com.instagram.android" to 45)
        }
        val obj = JSONObject(raw)
        val result = mutableMapOf<String, Int>()
        val keys = obj.keys()
        while (keys.hasNext()) {
            val k = keys.next()
            val v = obj.optInt(k, -1)
            if (v > 0) result[k] = v
        }
        return result
    }

    fun setAppLimit(context: Context, packageName: String, limitMinutes: Int) {
        val current = getAppLimits(context).toMutableMap()
        if (limitMinutes <= 0) {
            current.remove(packageName)
        } else {
            current[packageName] = limitMinutes
        }
        val obj = JSONObject()
        current.forEach { (k, v) -> obj.put(k, v) }
        prefs(context).edit().putString(KEY_LIMITS_JSON, obj.toString()).apply()
    }

    fun grantTemporaryUnlock(context: Context, packageName: String, minutes: Int) {
        val expiryMs = System.currentTimeMillis() + minutes * 60_000L
        val raw = prefs(context).getString(KEY_UNLOCKS_JSON, "{}") ?: "{}"
        val obj = JSONObject(raw)
        obj.put(packageName, expiryMs)
        prefs(context).edit().putString(KEY_UNLOCKS_JSON, obj.toString()).apply()
        recordBlockerEvent(context, "Temporary unlock: $packageName for ${minutes}m")
    }

    fun isTemporarilyUnlocked(context: Context, packageName: String): Boolean {
        val raw = prefs(context).getString(KEY_UNLOCKS_JSON, null) ?: return false
        val obj = JSONObject(raw)
        val expiryMs = obj.optLong(packageName, 0L)
        return expiryMs > System.currentTimeMillis()
    }

    fun getTemporaryUnlockRemainingMinutes(context: Context, packageName: String): Int {
        val raw = prefs(context).getString(KEY_UNLOCKS_JSON, null) ?: return 0
        val obj = JSONObject(raw)
        val expiryMs = obj.optLong(packageName, 0L)
        val diff = expiryMs - System.currentTimeMillis()
        return if (diff > 0) ((diff / 60_000L) + 1).toInt() else 0
    }

    fun markWarningSentIfNew(context: Context, packageName: String, tag: String): Boolean {
        val today = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        val key = "$today:$packageName:$tag"
        val raw = prefs(context).getString(KEY_WARNINGS_JSON, "{}") ?: "{}"
        val obj = JSONObject(raw)
        if (obj.optBoolean(key, false)) return false
        obj.put(key, true)
        prefs(context).edit().putString(KEY_WARNINGS_JSON, obj.toString()).apply()
        return true
    }

    fun recordUsageUpdate(context: Context) {
        prefs(context).edit().putLong(KEY_LAST_USAGE_MS, System.currentTimeMillis()).apply()
    }

    fun recordBlockerEvent(context: Context, event: String) {
        prefs(context).edit()
            .putString(KEY_LAST_BLOCKER_EVENT, event)
            .putLong(KEY_LAST_BLOCKER_MS, System.currentTimeMillis())
            .apply()
    }

    fun getDiagnostics(context: Context): Map<String, Any?> {
        val p = prefs(context)
        return mapOf(
            "lastUsageUpdateMs" to p.getLong(KEY_LAST_USAGE_MS, 0L),
            "lastBlockerEvent" to (p.getString(KEY_LAST_BLOCKER_EVENT, "") ?: ""),
            "lastBlockerMs" to p.getLong(KEY_LAST_BLOCKER_MS, 0L)
        )
    }
}
