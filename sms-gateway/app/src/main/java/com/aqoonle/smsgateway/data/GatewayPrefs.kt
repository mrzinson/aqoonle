package com.aqoonle.smsgateway.data

import android.content.Context
import android.content.SharedPreferences
import java.nio.charset.StandardCharsets
import java.security.MessageDigest
import java.security.SecureRandom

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

    var appLockEnabled: Boolean
        get() = prefs.getBoolean(KEY_LOCK_ENABLED, true)
        set(value) {
            prefs.edit().putBoolean(KEY_LOCK_ENABLED, value).apply()
        }

    var biometricEnabled: Boolean
        get() = prefs.getBoolean(KEY_BIOMETRIC_ENABLED, true)
        set(value) {
            prefs.edit().putBoolean(KEY_BIOMETRIC_ENABLED, value).apply()
        }

    /** 0 = Immediately, 60 = 1 min, 300 = 5 min */
    var lockTimeoutSeconds: Int
        get() = prefs.getInt(KEY_LOCK_TIMEOUT_SEC, 0)
        set(value) {
            prefs.edit().putInt(KEY_LOCK_TIMEOUT_SEC, value).apply()
        }

    /** "system", "light", "dark" */
    var themeMode: String
        get() = prefs.getString(KEY_THEME_MODE, THEME_SYSTEM).orEmpty().ifBlank { THEME_SYSTEM }
        set(value) {
            prefs.edit().putString(KEY_THEME_MODE, value).apply()
        }

    fun hasCredentials(): Boolean = serverBaseUrl.startsWith("https://") && webhookSecret.isNotEmpty()

    fun hasPin(): Boolean = !prefs.getString(KEY_PIN_HASH, null).isNullOrEmpty()

    fun setPin(pin: String) {
        val salt = ByteArray(16).also { SecureRandom().nextBytes(it) }.joinToString("") { "%02x".format(it) }
        val hash = hashPin(pin, salt)
        prefs.edit()
            .putString(KEY_PIN_SALT, salt)
            .putString(KEY_PIN_HASH, hash)
            .putBoolean(KEY_LOCK_ENABLED, true)
            .apply()
    }

    fun verifyPin(pin: String): Boolean {
        val salt = prefs.getString(KEY_PIN_SALT, null) ?: return false
        val expected = prefs.getString(KEY_PIN_HASH, null) ?: return false
        return MessageDigest.isEqual(
            hashPin(pin, salt).toByteArray(StandardCharsets.UTF_8),
            expected.toByteArray(StandardCharsets.UTF_8),
        )
    }

    fun clearPin() {
        prefs.edit()
            .remove(KEY_PIN_SALT)
            .remove(KEY_PIN_HASH)
            .putBoolean(KEY_LOCK_ENABLED, false)
            .apply()
    }

    fun recordBackgrounded() {
        prefs.edit().putLong(KEY_LAST_BG_MS, System.currentTimeMillis()).apply()
    }

    fun shouldRequireUnlockOnResume(): Boolean {
        if (!appLockEnabled || !hasPin()) return false
        val timeoutMs = lockTimeoutSeconds.coerceAtLeast(0) * 1000L
        if (timeoutMs == 0L) return true
        val lastBg = prefs.getLong(KEY_LAST_BG_MS, 0L)
        if (lastBg == 0L) return true
        return (System.currentTimeMillis() - lastBg) >= timeoutMs
    }

    companion object {
        private const val PREFS_NAME = "aqoonle_gateway_prefs"
        const val DEFAULT_SERVER_URL = "https://aqoonle.onrender.com"

        const val THEME_SYSTEM = "system"
        const val THEME_LIGHT = "light"
        const val THEME_DARK = "dark"

        private const val KEY_SERVER_URL = "server_base_url"
        private const val KEY_SECRET = "webhook_secret"
        private const val KEY_ENABLED = "gateway_enabled"
        private const val KEY_FILTER_ONLY = "mobile_money_only"
        private const val KEY_LAST_HB_STATUS = "last_heartbeat_status"
        private const val KEY_LAST_HB_MS = "last_heartbeat_ms"
        private const val KEY_PIN_SALT = "pin_salt"
        private const val KEY_PIN_HASH = "pin_hash"
        private const val KEY_LOCK_ENABLED = "app_lock_enabled"
        private const val KEY_BIOMETRIC_ENABLED = "biometric_enabled"
        private const val KEY_LOCK_TIMEOUT_SEC = "lock_timeout_seconds"
        private const val KEY_LAST_BG_MS = "last_background_ms"
        private const val KEY_THEME_MODE = "theme_mode"

        fun normalizeBaseUrl(raw: String): String {
            val trimmed = raw.trim().trimEnd('/')
            return if (trimmed.isEmpty()) DEFAULT_SERVER_URL else trimmed
        }

        internal fun hashPin(pin: String, salt: String): String {
            val digest = MessageDigest.getInstance("SHA-256")
            digest.update("$salt:$pin:aqoonle-founder".toByteArray(StandardCharsets.UTF_8))
            return digest.digest().joinToString("") { "%02x".format(it) }
        }
    }
}
