package com.aqoonle.smsgateway.data

import android.content.Context
import android.content.SharedPreferences

class GatewayPrefs(context: Context) {

    val prefs: SharedPreferences =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    var serverBaseUrl: String
        get() = normalizeBaseUrl(prefs.getString(KEY_SERVER_URL, DEFAULT_SERVER_URL).orEmpty())
        set(value) {
            prefs.edit().putString(KEY_SERVER_URL, normalizeBaseUrl(value)).apply()
        }

    var webhookSecret: String
        get() = prefs.getString(KEY_SECRET, "").orEmpty().trim()
        set(value) {
            prefs.edit().putString(KEY_SECRET, value.trim()).apply()
        }

    var gatewayEnabled: Boolean
        get() = prefs.getBoolean(KEY_ENABLED, false)
        set(value) {
            prefs.edit().putBoolean(KEY_ENABLED, value).apply()
        }

    var mobileMoneyOnly: Boolean
        get() = prefs.getBoolean(KEY_FILTER_ONLY, true)
        set(value) {
            prefs.edit().putBoolean(KEY_FILTER_ONLY, value).apply()
        }

    var lastHeartbeatStatus: String
        get() = prefs.getString(KEY_LAST_HB_STATUS, "Not checked yet").orEmpty()
        set(value) {
            prefs.edit()
                .putString(KEY_LAST_HB_STATUS, value)
                .putLong(KEY_LAST_HB_MS, System.currentTimeMillis())
                .apply()
        }

    var lastHeartbeatMs: Long
        get() = prefs.getLong(KEY_LAST_HB_MS, 0L)
        private set(_) {}

    fun hasCredentials(): Boolean = serverBaseUrl.startsWith("https://") && webhookSecret.isNotEmpty()

    companion object {
        private const val PREFS_NAME = "aqoonle_gateway_prefs"
        const val DEFAULT_SERVER_URL = "https://aqoonle.onrender.com"

        private const val KEY_SERVER_URL = "server_base_url"
        private const val KEY_SECRET = "webhook_secret"
        private const val KEY_ENABLED = "gateway_enabled"
        private const val KEY_FILTER_ONLY = "mobile_money_only"
        private const val KEY_LAST_HB_STATUS = "last_heartbeat_status"
        private const val KEY_LAST_HB_MS = "last_heartbeat_ms"

        fun normalizeBaseUrl(raw: String): String {
            val trimmed = raw.trim().trimEnd('/')
            return if (trimmed.isEmpty()) DEFAULT_SERVER_URL else trimmed
        }
    }
}
