package com.aqoonle.smsgateway.ui

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.content.Intent
import android.content.SharedPreferences
import android.content.pm.PackageManager
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import android.text.InputType
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.widget.Button
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.Switch
import android.widget.TextView
import android.widget.Toast
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.aqoonle.smsgateway.R
import com.aqoonle.smsgateway.data.GatewayPrefs
import com.aqoonle.smsgateway.data.QueuedSms
import com.aqoonle.smsgateway.data.SmsQueueDb
import com.aqoonle.smsgateway.service.GatewayService
import com.aqoonle.smsgateway.service.QueueDispatcher
import com.aqoonle.smsgateway.service.RetryWorker
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class MainActivity : Activity() {

    private lateinit var prefs: GatewayPrefs
    private lateinit var queueDb: SmsQueueDb

    private lateinit var statusPill: TextView
    private lateinit var summaryText: TextView

    private lateinit var smsPermBadge: TextView
    private lateinit var notifPermBadge: TextView
    private lateinit var batteryPermBadge: TextView

    private lateinit var urlInput: EditText
    private lateinit var secretInput: EditText
    private lateinit var filterSwitch: Switch

    private lateinit var toggleBtn: Button
    private lateinit var testPingBtn: Button
    private lateinit var retryBtn: Button
    private lateinit var logContainer: LinearLayout

    private val timeFormat = SimpleDateFormat("HH:mm:ss", Locale.getDefault())

    private val prefListener = SharedPreferences.OnSharedPreferenceChangeListener { _, _ ->
        runOnUiThread { refreshUi() }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        prefs = GatewayPrefs(this)
        queueDb = SmsQueueDb.get(this)

        setContentView(buildLayout())
        urlInput.setText(prefs.serverBaseUrl)
        secretInput.setText(prefs.webhookSecret)
        filterSwitch.isChecked = prefs.mobileMoneyOnly
        refreshUi()
    }

    override fun onResume() {
        super.onResume()
        prefs.prefs.registerOnSharedPreferenceChangeListener(prefListener)
        refreshUi()
        if (prefs.gatewayEnabled && prefs.hasCredentials() && hasSmsPermission()) {
            runCatching { GatewayService.start(this) }
        }
    }

    override fun onPause() {
        prefs.prefs.unregisterOnSharedPreferenceChangeListener(prefListener)
        super.onPause()
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        refreshUi()
    }

    private fun buildLayout(): View {
        val rootScroll = ScrollView(this).apply {
            setBackgroundColor(c(R.color.bg_primary))
            isFillViewport = true
        }
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(16), dp(20), dp(16), dp(32))
        }
        rootScroll.addView(root)

        // Header
        val headerRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(4), 0, dp(4), dp(6))
        }
        val titleStack = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
        }
        titleStack.addView(
            TextView(this).apply {
                text = "Aqoonle Pay Gateway"
                textSize = 24f
                typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
                setTextColor(c(R.color.text_primary))
            }
        )
        summaryText = TextView(this).apply {
            textSize = 13f
            setTextColor(c(R.color.text_secondary))
            setPadding(0, dp(3), 0, 0)
        }
        titleStack.addView(summaryText)
        headerRow.addView(titleStack)

        statusPill = TextView(this).apply {
            textSize = 12f
            typeface = Typeface.DEFAULT_BOLD
            setPadding(dp(12), dp(6), dp(12), dp(6))
        }
        headerRow.addView(statusPill)
        root.addView(headerRow)

        // Section 1: Phone Setup Checklist
        root.addView(sectionLabel("PHONE RELIABILITY CHECKLIST"))
        val checklistCard = makeCard()
        smsPermBadge = TextView(this)
        checklistCard.addView(
            makeCheckRow("SMS Permission", "Read incoming Zaad / eDahab receipts", smsPermBadge) {
                requestSmsPermission()
            }
        )
        checklistCard.addView(makeSeparator())
        notifPermBadge = TextView(this)
        checklistCard.addView(
            makeCheckRow("Notification Access", "Keeps gateway active in background", notifPermBadge) {
                requestNotificationPermission()
            }
        )
        checklistCard.addView(makeSeparator())
        batteryPermBadge = TextView(this)
        checklistCard.addView(
            makeCheckRow("Battery Unrestricted", "Prevents Android Doze from sleeping 4G", batteryPermBadge) {
                openBatteryOptimizationPrompt()
            }
        )
        root.addView(checklistCard)

        // Section 2: Credentials & Filter
        root.addView(sectionLabel("SERVER CONNECTION"))
        val configCard = makeCard().apply {
            setPadding(dp(16), dp(14), dp(16), dp(16))
        }
        configCard.addView(fieldLabel("Backend Base URL"))
        urlInput = makeInput("https://aqoonle.onrender.com", InputType.TYPE_TEXT_VARIATION_URI)
        configCard.addView(urlInput)

        configCard.addView(fieldLabel("SMS Webhook Secret").apply { setPadding(0, dp(12), 0, dp(6)) })
        secretInput = makeInput(
            "Paste SMS_WEBHOOK_SECRET",
            InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_PASSWORD,
        )
        configCard.addView(secretInput)

        val filterRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(0, dp(14), 0, dp(4))
        }
        val filterTextCol = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
        }
        filterTextCol.addView(
            TextView(this).apply {
                text = "Mobile-Money SMS Only"
                textSize = 15f
                typeface = Typeface.DEFAULT_BOLD
                setTextColor(c(R.color.text_primary))
            }
        )
        filterTextCol.addView(
            TextView(this).apply {
                text = "Keeps personal texts and OTP codes private on device"
                textSize = 12f
                setTextColor(c(R.color.text_secondary))
            }
        )
        filterSwitch = Switch(this).apply {
            setOnCheckedChangeListener { _, isChecked ->
                prefs.mobileMoneyOnly = isChecked
            }
        }
        filterRow.addView(filterTextCol)
        filterRow.addView(filterSwitch)
        configCard.addView(filterRow)

        val saveBtn = makeButton("Save Settings", filled = false) {
            saveInputs()
            Toast.makeText(this, "Settings saved", Toast.LENGTH_SHORT).show()
            refreshUi()
        }
        configCard.addView(saveBtn)
        root.addView(configCard)

        // Section 3: Controls
        root.addView(sectionLabel("CONTROLS"))
        val controlsCard = makeCard().apply {
            setPadding(dp(16), dp(14), dp(16), dp(16))
        }
        toggleBtn = makeButton("Start Gateway", filled = true) {
            handleToggleGateway()
        }
        controlsCard.addView(toggleBtn)

        val secondaryRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            setPadding(0, dp(10), 0, 0)
        }
        testPingBtn = makeButton("Test Ping (1.1.1.1 DoH)", filled = false) {
            runTestPing()
        }.apply {
            layoutParams = LinearLayout.LayoutParams(0, dp(46), 1f).apply {
                marginEnd = dp(8)
            }
        }
        retryBtn = makeButton("Retry Queue", filled = false) {
            retryPendingNow()
        }.apply {
            layoutParams = LinearLayout.LayoutParams(0, dp(46), 1f)
        }
        secondaryRow.addView(testPingBtn)
        secondaryRow.addView(retryBtn)
        controlsCard.addView(secondaryRow)
        root.addView(controlsCard)

        // Section 4: Delivery Log
        root.addView(sectionLabel("RECENT DELIVERY QUEUE"))
        logContainer = makeCard().apply {
            setPadding(dp(14), dp(12), dp(14), dp(12))
        }
        root.addView(logContainer)

        return rootScroll
    }

    private fun saveInputs() {
        prefs.serverBaseUrl = urlInput.text.toString()
        prefs.webhookSecret = secretInput.text.toString()
        prefs.mobileMoneyOnly = filterSwitch.isChecked
    }

    private fun handleToggleGateway() {
        saveInputs()
        if (prefs.gatewayEnabled) {
            prefs.gatewayEnabled = false
            GatewayService.stop(this)
            Toast.makeText(this, "Gateway paused", Toast.LENGTH_SHORT).show()
            refreshUi()
            return
        }

        if (!prefs.hasCredentials()) {
            Toast.makeText(this, "Enter your SMS_WEBHOOK_SECRET first", Toast.LENGTH_LONG).show()
            return
        }
        if (!hasSmsPermission()) {
            requestSmsPermission()
            Toast.makeText(this, "Grant SMS permission first", Toast.LENGTH_LONG).show()
            return
        }
        if (!hasNotificationPermission()) {
            requestNotificationPermission()
        }

        prefs.gatewayEnabled = true
        GatewayService.start(this)
        QueueDispatcher.executeAsync {
            QueueDispatcher.sendHeartbeat(applicationContext)
            QueueDispatcher.flushPending(applicationContext)
            runOnUiThread { refreshUi() }
        }
        refreshUi()
    }

    private fun runTestPing() {
        saveInputs()
        if (!prefs.hasCredentials()) {
            Toast.makeText(this, "Enter SMS_WEBHOOK_SECRET first", Toast.LENGTH_SHORT).show()
            return
        }
        testPingBtn.isEnabled = false
        testPingBtn.text = "Pinging..."
        QueueDispatcher.executeAsync {
            val ok = QueueDispatcher.sendHeartbeat(applicationContext)
            runOnUiThread {
                testPingBtn.isEnabled = true
                testPingBtn.text = "Test Ping (1.1.1.1 DoH)"
                Toast.makeText(
                    this,
                    if (ok) "Server connected (HTTP 200)" else prefs.lastHeartbeatStatus,
                    Toast.LENGTH_LONG,
                ).show()
                refreshUi()
            }
        }
    }

    private fun retryPendingNow() {
        saveInputs()
        val resetCount = queueDb.resetAllToPendingNow()
        RetryWorker.enqueueImmediateRetry(this)
        QueueDispatcher.executeAsync {
            QueueDispatcher.flushPending(applicationContext)
            runOnUiThread {
                Toast.makeText(this, "Queue checked ($resetCount queued)", Toast.LENGTH_SHORT).show()
                refreshUi()
            }
        }
    }

    private fun refreshUi() {
        val pending = queueDb.countPending()
        val sent = queueDb.countSent()
        val hb = prefs.lastHeartbeatStatus
        summaryText.text = "$sent sent  •  $pending retrying  •  $hb"

        val isReady = prefs.gatewayEnabled && prefs.hasCredentials() && hasSmsPermission()
        statusPill.text = when {
            isReady -> "ACTIVE"
            !prefs.hasCredentials() || !hasSmsPermission() -> "SETUP"
            else -> "PAUSED"
        }
        val pillBg = when {
            isReady -> R.color.success_soft
            !prefs.hasCredentials() || !hasSmsPermission() -> R.color.accent_soft
            else -> R.color.bg_input
        }
        val pillFg = when {
            isReady -> R.color.success
            !prefs.hasCredentials() || !hasSmsPermission() -> R.color.accent
            else -> R.color.text_secondary
        }
        statusPill.setTextColor(c(pillFg))
        statusPill.background = GradientDrawable().apply {
            cornerRadius = dp(100).toFloat()
            setColor(c(pillBg))
        }

        updateBadge(smsPermBadge, hasSmsPermission(), "Granted", "Allow")
        updateBadge(notifPermBadge, hasNotificationPermission(), "Granted", "Allow")
        updateBadge(batteryPermBadge, isBatteryUnrestricted(), "Unrestricted", "Fix")

        toggleBtn.text = if (prefs.gatewayEnabled) "Pause Gateway" else "Start Gateway"
        retryBtn.text = if (pending > 0) "Retry ($pending)" else "Retry Queue"

        renderLogs(queueDb.listRecentLogs(30))
    }

    private fun renderLogs(logs: List<QueuedSms>) {
        logContainer.removeAllViews()
        if (logs.isEmpty()) {
            logContainer.addView(
                TextView(this).apply {
                    text = "No payment SMS forwarded yet. Incoming Zaad, eDahab, and EVC Plus receipts will appear here."
                    textSize = 13f
                    setTextColor(c(R.color.text_secondary))
                    setPadding(dp(4), dp(8), dp(4), dp(8))
                }
            )
            return
        }

        logs.forEachIndexed { idx, item ->
            if (idx > 0) {
                logContainer.addView(makeSeparator())
            }
            val row = LinearLayout(this).apply {
                orientation = LinearLayout.VERTICAL
                setPadding(dp(2), dp(10), dp(2), dp(10))
            }
            val top = LinearLayout(this).apply {
                orientation = LinearLayout.HORIZONTAL
                gravity = Gravity.CENTER_VERTICAL
            }
            val senderTv = TextView(this).apply {
                text = "${item.sender.ifBlank { "SMS" }} • ${timeFormat.format(Date(item.createdAtMs))}"
                textSize = 13f
                typeface = Typeface.DEFAULT_BOLD
                setTextColor(c(R.color.text_primary))
                layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
            }
            val badgeTv = TextView(this).apply {
                text = when (item.status) {
                    SmsQueueDb.STATUS_SENT -> "SENT ${item.lastHttpCode}"
                    SmsQueueDb.STATUS_PENDING -> "RETRY #${item.attempts}"
                    else -> "FAILED"
                }
                textSize = 11f
                typeface = Typeface.DEFAULT_BOLD
                val fg = when (item.status) {
                    SmsQueueDb.STATUS_SENT -> R.color.success
                    SmsQueueDb.STATUS_PENDING -> R.color.warning
                    else -> R.color.danger
                }
                setTextColor(c(fg))
            }
            top.addView(senderTv)
            top.addView(badgeTv)
            row.addView(top)

            val preview = item.message.replace('\n', ' ').take(96)
            row.addView(
                TextView(this).apply {
                    text = preview
                    textSize = 12f
                    setTextColor(c(R.color.text_secondary))
                    setPadding(0, dp(3), 0, 0)
                }
            )
            if (item.lastError.isNotBlank()) {
                row.addView(
                    TextView(this).apply {
                        text = item.lastError
                        textSize = 11f
                        setTextColor(
                            c(if (item.status == SmsQueueDb.STATUS_SENT) R.color.text_secondary else R.color.danger)
                        )
                        setPadding(0, dp(2), 0, 0)
                    }
                )
            }
            logContainer.addView(row)
        }
    }

    private fun hasSmsPermission(): Boolean =
        ContextCompat.checkSelfPermission(this, Manifest.permission.RECEIVE_SMS) ==
            PackageManager.PERMISSION_GRANTED

    private fun requestSmsPermission() {
        ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.RECEIVE_SMS), 101)
    }

    private fun hasNotificationPermission(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return true
        return ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
    }

    private fun requestNotificationPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ActivityCompat.requestPermissions(
                this,
                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                102,
            )
        }
    }

    private fun isBatteryUnrestricted(): Boolean {
        val pm = getSystemService(POWER_SERVICE) as PowerManager
        return pm.isIgnoringBatteryOptimizations(packageName)
    }

    @SuppressLint("BatteryLife")
    private fun openBatteryOptimizationPrompt() {
        if (isBatteryUnrestricted()) {
            Toast.makeText(this, "Battery is already unrestricted", Toast.LENGTH_SHORT).show()
            return
        }
        val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
            data = Uri.parse("package:$packageName")
        }
        runCatching { startActivity(intent) }.onFailure {
            startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
        }
    }

    private fun updateBadge(badge: TextView, ok: Boolean, okLabel: String, actionLabel: String) {
        badge.text = if (ok) okLabel else actionLabel
        badge.textSize = 12f
        badge.typeface = Typeface.DEFAULT_BOLD
        badge.setTextColor(c(if (ok) R.color.success else R.color.accent))
        badge.setPadding(dp(10), dp(5), dp(10), dp(5))
        badge.background = GradientDrawable().apply {
            cornerRadius = dp(100).toFloat()
            setColor(c(if (ok) R.color.success_soft else R.color.accent_soft))
        }
    }

    private fun sectionLabel(title: String): TextView = TextView(this).apply {
        text = title
        textSize = 11f
        typeface = Typeface.DEFAULT_BOLD
        letterSpacing = 0.06f
        setTextColor(c(R.color.text_secondary))
        setPadding(dp(6), dp(18), dp(6), dp(8))
    }

    private fun fieldLabel(label: String): TextView = TextView(this).apply {
        text = label
        textSize = 13f
        typeface = Typeface.DEFAULT_BOLD
        setTextColor(c(R.color.text_secondary))
        setPadding(0, 0, 0, dp(6))
    }

    private fun makeCard(): LinearLayout = LinearLayout(this).apply {
        orientation = LinearLayout.VERTICAL
        background = GradientDrawable().apply {
            cornerRadius = dp(16).toFloat()
            setColor(c(R.color.bg_card))
        }
    }

    private fun makeCheckRow(
        title: String,
        subtitle: String,
        badgeView: TextView,
        onClick: () -> Unit,
    ): View {
        val row = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            minimumHeight = dp(56)
            setPadding(dp(16), dp(12), dp(16), dp(12))
            setOnClickListener { onClick() }
        }
        val textCol = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f).apply {
                marginEnd = dp(12)
            }
        }
        textCol.addView(
            TextView(this).apply {
                text = title
                textSize = 15f
                typeface = Typeface.DEFAULT_BOLD
                setTextColor(c(R.color.text_primary))
            }
        )
        textCol.addView(
            TextView(this).apply {
                text = subtitle
                textSize = 12f
                setTextColor(c(R.color.text_secondary))
            }
        )
        row.addView(textCol)
        row.addView(badgeView)
        return row
    }

    private fun makeInput(hintText: String, type: Int): EditText = EditText(this).apply {
        hint = hintText
        inputType = type
        textSize = 15f
        setTextColor(c(R.color.text_primary))
        setHintTextColor(c(R.color.text_secondary))
        setPadding(dp(14), dp(12), dp(14), dp(12))
        minimumHeight = dp(46)
        background = GradientDrawable().apply {
            cornerRadius = dp(12).toFloat()
            setColor(c(R.color.bg_input))
        }
    }

    private fun makeButton(label: String, filled: Boolean, onClick: () -> Unit): Button =
        Button(this).apply {
            text = label
            isAllCaps = false
            textSize = 15f
            typeface = Typeface.DEFAULT_BOLD
            stateListAnimator = null
            setTextColor(if (filled) 0xFFFFFFFF.toInt() else c(R.color.accent))
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                dp(48),
            ).apply {
                topMargin = dp(10)
            }
            background = GradientDrawable().apply {
                cornerRadius = dp(13).toFloat()
                setColor(c(if (filled) R.color.accent else R.color.accent_soft))
            }
            setOnClickListener { onClick() }
        }

    private fun makeSeparator(): View = View(this).apply {
        layoutParams = LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 1).apply {
            marginStart = dp(16)
        }
        setBackgroundColor(c(R.color.separator))
    }

    private fun c(resId: Int): Int = ContextCompat.getColor(this, resId)

    private fun dp(value: Int): Int = (value * resources.displayMetrics.density).toInt()
}
