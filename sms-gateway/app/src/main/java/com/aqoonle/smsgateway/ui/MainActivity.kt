package com.aqoonle.smsgateway.ui

import android.Manifest
import android.annotation.SuppressLint
import android.content.Intent
import android.content.SharedPreferences
import android.content.pm.PackageManager
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import android.text.Editable
import android.text.InputType
import android.text.TextWatcher
import android.view.Gravity
import android.view.HapticFeedbackConstants
import android.view.View
import android.view.ViewGroup
import android.widget.Button
import android.widget.EditText
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.Switch
import android.widget.TextView
import android.widget.Toast
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.fragment.app.FragmentActivity
import com.aqoonle.smsgateway.R
import com.aqoonle.smsgateway.data.GatewayPrefs
import com.aqoonle.smsgateway.data.QueuedSms
import com.aqoonle.smsgateway.data.SmsQueueDb
import com.aqoonle.smsgateway.net.FounderApiClient
import com.aqoonle.smsgateway.net.FounderDashboardData
import com.aqoonle.smsgateway.net.FounderSystemData
import com.aqoonle.smsgateway.net.FounderUsersData
import com.aqoonle.smsgateway.security.BiometricAvailability
import com.aqoonle.smsgateway.security.BiometricHelper
import com.aqoonle.smsgateway.service.GatewayService
import com.aqoonle.smsgateway.service.QueueDispatcher
import com.aqoonle.smsgateway.service.RetryWorker
import java.text.NumberFormat
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class MainActivity : FragmentActivity() {

    private lateinit var prefs: GatewayPrefs
    private lateinit var queueDb: SmsQueueDb
    private lateinit var palette: ThemePalette

    private lateinit var rootFrame: FrameLayout
    private lateinit var appShell: LinearLayout
    private lateinit var scrollView: ScrollView
    private lateinit var tabContent: LinearLayout
    private lateinit var dockContainer: LinearLayout
    private var lockOverlay: LockScreenView? = null

    private var activeTab = TAB_ACCOUNTANT
    private var selectedDays = 30
    private var userSearchQuery = ""
    private var selectedUserPlan = "all"

    private var dashboardData: FounderDashboardData? = null
    private var dashboardError: String = ""
    private var dashboardLoading = false

    private var usersData: FounderUsersData? = null
    private var usersError: String = ""
    private var usersLoading = false

    private var systemData: FounderSystemData? = null
    private var systemError: String = ""
    private var systemLoading = false

    private var isUnlockedSession = false
    private var biometricAutoPromptedThisLock = false
    private var activeScrollY = 0

    private val timeFormat = SimpleDateFormat("HH:mm:ss", Locale.getDefault())
    private val usdFormat = NumberFormat.getCurrencyInstance(Locale.US)

    private val prefListener = SharedPreferences.OnSharedPreferenceChangeListener { _, key ->
        if (key == null || key.startsWith("last_heartbeat")) {
            runOnUiThread {
                if (activeTab == TAB_GATEWAY && !isLocked()) {
                    renderCurrentTab()
                }
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        prefs = GatewayPrefs(this)
        queueDb = SmsQueueDb.get(this)

        buildShell()

        if (!prefs.hasPin()) {
            // Require creating a 4-digit PIN first to guard founder finances & user data
            showLockOverlay(LockMode.SETUP_NEW)
        } else if (prefs.appLockEnabled) {
            showLockOverlay(LockMode.UNLOCK)
        } else {
            isUnlockedSession = true
            refreshAllTabsData()
        }
    }

    override fun onResume() {
        super.onResume()
        prefs.prefs.registerOnSharedPreferenceChangeListener(prefListener)

        if (prefs.gatewayEnabled && prefs.hasCredentials() && hasSmsPermission()) {
            runCatching { GatewayService.start(this) }
        }

        if (!isUnlockedSession || prefs.shouldRequireUnlockOnResume()) {
            if (prefs.hasPin() && prefs.appLockEnabled) {
                isUnlockedSession = false
                showLockOverlay(LockMode.UNLOCK)
            } else if (!prefs.hasPin()) {
                showLockOverlay(LockMode.SETUP_NEW)
            }
        } else {
            refreshCurrentTabData()
            renderCurrentTab()
        }
    }

    override fun onStop() {
        super.onStop()
        prefs.recordBackgrounded()
        if (prefs.appLockEnabled && prefs.lockTimeoutSeconds == 0 && prefs.hasPin()) {
            isUnlockedSession = false
            biometricAutoPromptedThisLock = false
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
        if (!isLocked()) renderCurrentTab()
    }

    private fun buildShell() {
        palette = ThemePalette.resolve(this, prefs.themeMode)
        window.statusBarColor = palette.bgPrimary
        window.navigationBarColor = palette.bgPrimary

        rootFrame = FrameLayout(this).apply {
            setBackgroundColor(palette.bgPrimary)
        }

        // Subtle ambient orange liquid aura behind frosted cards
        rootFrame.addView(
            View(this).apply {
                layoutParams = FrameLayout.LayoutParams(dp(320), dp(320), Gravity.TOP or Gravity.END).apply {
                    topMargin = -dp(90)
                    marginEnd = -dp(70)
                }
                background = GradientDrawable().apply {
                    gradientType = GradientDrawable.RADIAL_GRADIENT
                    gradientRadius = dp(160).toFloat()
                    colors = intArrayOf(palette.ambientOrb, Color.TRANSPARENT)
                }
            }
        )

        appShell = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT,
            )
        }

        scrollView = ScrollView(this).apply {
            isFillViewport = true
            layoutParams = LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f)
            setOnScrollChangeListener { _, _, scrollY, _, _ -> activeScrollY = scrollY }
        }
        tabContent = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(16), dp(18), dp(16), dp(20))
        }
        scrollView.addView(tabContent)
        appShell.addView(scrollView)

        dockContainer = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
            background = LiquidGlass.dockBackground(this@MainActivity, palette)
            elevation = dp(6).toFloat()
            setPadding(dp(8), dp(8), dp(8), dp(8))
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
            ).apply {
                setMargins(dp(14), dp(6), dp(14), dp(14))
            }
        }
        appShell.addView(dockContainer)
        rootFrame.addView(appShell)

        setContentView(rootFrame)
        renderDock()
        renderCurrentTab()
    }

    private fun isLocked(): Boolean = lockOverlay != null

    private fun showLockOverlay(mode: LockMode, allowCancel: Boolean = false) {
        lockOverlay?.let { rootFrame.removeView(it) }
        LiquidGlass.applyBackgroundBlur(appShell, true)

        val canBio = prefs.biometricEnabled &&
            BiometricHelper.checkAvailability(this) == BiometricAvailability.READY

        val view = LockScreenView(
            context = this,
            palette = palette,
            initialMode = mode,
            biometricReady = canBio,
            onVerifyPin = { pin ->
                if (prefs.verifyPin(pin)) {
                    unlockSucceeded()
                    true
                } else {
                    false
                }
            },
            onPinCreated = { newPin ->
                prefs.setPin(newPin)
                Toast.makeText(this, "PIN saved", Toast.LENGTH_SHORT).show()
                unlockSucceeded()
                if (!allowCancel && BiometricHelper.checkAvailability(this) == BiometricAvailability.READY) {
                    // Offer immediate fingerprint verification right after setting first PIN
                    prefs.biometricEnabled = true
                    triggerFingerprintPrompt()
                }
            },
            onRequestFingerprint = { triggerFingerprintPrompt() },
            onCancelSetup = if (allowCancel) {
                { dismissLockOverlayOnly() }
            } else {
                null
            },
        )
        lockOverlay = view
        rootFrame.addView(
            view,
            FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT,
            ),
        )

        if (mode == LockMode.UNLOCK && canBio && !biometricAutoPromptedThisLock) {
            biometricAutoPromptedThisLock = true
            view.postDelayed({
                if (isLocked() && !isFinishing) triggerFingerprintPrompt()
            }, 180L)
        }
    }

    private fun triggerFingerprintPrompt() {
        BiometricHelper.promptUnlock(
            activity = this,
            onSuccess = { unlockSucceeded() },
            onError = { err ->
                Toast.makeText(this, err, Toast.LENGTH_SHORT).show()
            },
        )
    }

    private fun unlockSucceeded() {
        isUnlockedSession = true
        biometricAutoPromptedThisLock = false
        dismissLockOverlayOnly()
        refreshAllTabsData()
        renderCurrentTab()
    }

    private fun dismissLockOverlayOnly() {
        lockOverlay?.let { rootFrame.removeView(it) }
        lockOverlay = null
        LiquidGlass.applyBackgroundBlur(appShell, false)
    }

    private fun refreshAllTabsData() {
        if (!prefs.hasCredentials()) return
        fetchDashboardAsync()
        fetchUsersAsync()
        fetchSystemAsync()
    }

    private fun refreshCurrentTabData() {
        if (!prefs.hasCredentials()) return
        when (activeTab) {
            TAB_ACCOUNTANT -> fetchDashboardAsync()
            TAB_USERS -> fetchUsersAsync()
            TAB_SYSTEM -> fetchSystemAsync()
            TAB_GATEWAY -> Unit
        }
    }

    private fun fetchDashboardAsync() {
        if (dashboardLoading || !prefs.hasCredentials()) return
        dashboardLoading = true
        if (activeTab == TAB_ACCOUNTANT) renderCurrentTab()
        val days = selectedDays
        val url = prefs.serverBaseUrl
        val sec = prefs.webhookSecret
        QueueDispatcher.executeAsync {
            val res = FounderApiClient.fetchDashboard(url, sec, days)
            runOnUiThread {
                dashboardLoading = false
                if (res.ok && res.data != null) {
                    dashboardData = res.data
                    dashboardError = ""
                } else {
                    dashboardError = res.error
                }
                if (activeTab == TAB_ACCOUNTANT && !isLocked()) renderCurrentTab()
            }
        }
    }

    private fun fetchUsersAsync() {
        if (usersLoading || !prefs.hasCredentials()) return
        usersLoading = true
        val q = userSearchQuery
        val p = selectedUserPlan
        val url = prefs.serverBaseUrl
        val sec = prefs.webhookSecret
        QueueDispatcher.executeAsync {
            val res = FounderApiClient.fetchUsers(url, sec, q, p)
            runOnUiThread {
                usersLoading = false
                if (res.ok && res.data != null) {
                    usersData = res.data
                    usersError = ""
                } else {
                    usersError = res.error
                }
                if (activeTab == TAB_USERS && !isLocked()) renderCurrentTab()
            }
        }
    }

    private fun fetchSystemAsync() {
        if (systemLoading || !prefs.hasCredentials()) return
        systemLoading = true
        val url = prefs.serverBaseUrl
        val sec = prefs.webhookSecret
        QueueDispatcher.executeAsync {
            val res = FounderApiClient.fetchSystemStatus(url, sec)
            runOnUiThread {
                systemLoading = false
                if (res.ok && res.data != null) {
                    systemData = res.data
                    systemError = ""
                } else {
                    systemError = res.error
                }
                if (activeTab == TAB_SYSTEM && !isLocked()) renderCurrentTab()
            }
        }
    }

    private fun renderDock() {
        dockContainer.removeAllViews()
        val tabs = listOf(
            Triple(TAB_ACCOUNTANT, "Xisaab", R.drawable.ic_tab_accountant),
            Triple(TAB_USERS, "Users", R.drawable.ic_tab_users),
            Triple(TAB_GATEWAY, "Gateway", R.drawable.ic_tab_gateway),
            Triple(TAB_SYSTEM, "System", R.drawable.ic_tab_system),
        )
        for ((idx, label, iconRes) in tabs) {
            val active = idx == activeTab
            val item = LinearLayout(this).apply {
                orientation = LinearLayout.VERTICAL
                gravity = Gravity.CENTER
                layoutParams = LinearLayout.LayoutParams(0, dp(52), 1f)
                background = if (active) LiquidGlass.pillDrawable(this@MainActivity, palette.accentSoft) else null
                setPadding(dp(4), dp(6), dp(4), dp(6))
                LiquidGlass.attachPressScale(this)
                setOnClickListener {
                    it.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
                    if (activeTab != idx) {
                        activeTab = idx
                        activeScrollY = 0
                        renderDock()
                        renderCurrentTab()
                        refreshCurrentTabData()
                    }
                }
            }
            item.addView(
                ImageView(this).apply {
                    setImageResource(iconRes)
                    setColorFilter(if (active) palette.accent else palette.textSecondary)
                    layoutParams = LinearLayout.LayoutParams(dp(20), dp(20)).apply {
                        bottomMargin = dp(2)
                    }
                }
            )
            item.addView(
                TextView(this).apply {
                    text = label
                    textSize = 11f
                    typeface = if (active) Typeface.DEFAULT_BOLD else Typeface.DEFAULT
                    setTextColor(if (active) palette.accent else palette.textSecondary)
                }
            )
            dockContainer.addView(item)
        }
    }

    private fun renderCurrentTab() {
        val savedScroll = activeScrollY
        tabContent.removeAllViews()
        when (activeTab) {
            TAB_ACCOUNTANT -> renderAccountantTab()
            TAB_USERS -> renderUsersTab()
            TAB_GATEWAY -> renderGatewayTab()
            TAB_SYSTEM -> renderSystemTab()
        }
        scrollView.post { scrollView.scrollTo(0, savedScroll) }
    }

    // -------------------------------------------------------------------------
    // TAB 1: XISAAB (ACCOUNTANT & PROFIT)
    // -------------------------------------------------------------------------
    private fun renderAccountantTab() {
        tabContent.addView(
            makeTabHeader(
                title = "Xisaabiyaha",
                subtitle = if (dashboardLoading) "Syncing live books..." else "Revenue, Gemini API bill & Net Profit",
                badgeText = if (prefs.gatewayEnabled) "LIVE" else "PAUSED",
                badgeFg = if (prefs.gatewayEnabled) palette.success else palette.textSecondary,
                badgeBg = if (prefs.gatewayEnabled) palette.successSoft else palette.inputBg,
            ) {
                fetchDashboardAsync()
            }
        )

        if (!prefs.hasCredentials()) {
            renderMissingSecretPrompt()
            return
        }

        // Period selector pills
        val periods = listOf(1 to "Today", 7 to "7 Days", 30 to "30 Days", 3650 to "All Time")
        val pillRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
            ).apply {
                bottomMargin = dp(12)
            }
        }
        periods.forEachIndexed { idx, (daysVal, label) ->
            val selected = selectedDays == daysVal
            pillRow.addView(
                TextView(this).apply {
                    text = label
                    textSize = 13f
                    typeface = Typeface.DEFAULT_BOLD
                    gravity = Gravity.CENTER
                    setTextColor(if (selected) Color.WHITE else palette.textSecondary)
                    background = LiquidGlass.pillDrawable(
                        this@MainActivity,
                        if (selected) palette.accent else palette.cardGlass,
                        if (selected) Color.TRANSPARENT else palette.glassStroke,
                    )
                    setPadding(dp(8), dp(9), dp(8), dp(9))
                    layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f).apply {
                        if (idx > 0) marginStart = dp(8)
                    }
                    setOnClickListener {
                        selectedDays = daysVal
                        fetchDashboardAsync()
                    }
                }
            )
        }
        tabContent.addView(pillRow)

        val d = dashboardData
        if (d == null) {
            val statusCard = LiquidGlass.makeGlassCard(this, palette)
            statusCard.addView(
                TextView(this).apply {
                    text = if (dashboardError.isNotBlank()) "Error: $dashboardError" else "Loading Aqoonle ledger..."
                    textSize = 14f
                    setTextColor(if (dashboardError.isNotBlank()) palette.danger else palette.textSecondary)
                }
            )
            tabContent.addView(statusCard)
            return
        }

        // Hero Liquid Glass Profit Card
        val heroCard = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            background = LiquidGlass.heroGlassBackground(this@MainActivity, palette)
            setPadding(dp(18), dp(18), dp(18), dp(18))
            elevation = dp(2).toFloat()
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
            ).apply {
                bottomMargin = dp(12)
            }
        }
        val heroTop = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }
        heroTop.addView(
            TextView(this).apply {
                text = "NET PROFIT (FAA'IIDADA SAAFIGA AH)"
                textSize = 11f
                typeface = Typeface.DEFAULT_BOLD
                letterSpacing = 0.05f
                setTextColor(palette.textSecondary)
                layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
            }
        )
        heroTop.addView(
            LiquidGlass.makeBadge(
                this,
                "${fmtDec(d.marginPercent, 1)}% Margin",
                palette.success,
                palette.successSoft,
            )
        )
        heroCard.addView(heroTop)

        heroCard.addView(
            TextView(this).apply {
                text = usdFormat.format(d.netProfitUsd)
                textSize = 36f
                typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
                setTextColor(palette.textPrimary)
                setPadding(0, dp(4), 0, dp(14))
            }
        )

        val miniCols = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
        }
        miniCols.addView(
            makeMiniMetric("Gross Revenue", "$${fmtDec(d.revenuePeriodUsd, 2)}", palette.textPrimary, false)
        )
        miniCols.addView(
            makeMiniMetric("Gemini Paid Cost", "-$${fmtDec(d.paidAiCostUsd, 4)}", palette.accent, true)
        )
        miniCols.addView(
            makeMiniMetric("Today Revenue", "$${fmtDec(d.revenueTodayUsd, 2)}", palette.success, true)
        )
        heroCard.addView(miniCols)
        tabContent.addView(heroCard)

        // Pending Approvals (Actionable!)
        if (d.pendingPayments.isNotEmpty()) {
            tabContent.addView(
                LiquidGlass.makeSectionHeader(
                    this,
                    palette,
                    "PENDING APPROVALS (${d.pendingPayments.size})",
                )
            )
            val pendCard = LiquidGlass.makeGlassCard(this, palette)
            d.pendingPayments.forEachIndexed { idx, p ->
                if (idx > 0) pendCard.addView(LiquidGlass.makeSeparator(this, palette))
                val itemBox = LinearLayout(this).apply {
                    orientation = LinearLayout.VERTICAL
                    setPadding(0, dp(10), 0, dp(10))
                }
                val topRow = LinearLayout(this).apply {
                    orientation = LinearLayout.HORIZONTAL
                    gravity = Gravity.CENTER_VERTICAL
                }
                topRow.addView(
                    TextView(this).apply {
                        text = "#${p.id} • ${p.userName} (${p.plan.uppercase()})"
                        textSize = 14f
                        typeface = Typeface.DEFAULT_BOLD
                        setTextColor(palette.textPrimary)
                        layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
                    }
                )
                val amtStr = if (p.currency == "SLSH") "SL.Sh ${p.amountLocal.toLong()}" else "$${fmtDec(p.amountUsd, 2)}"
                topRow.addView(LiquidGlass.makeBadge(this, amtStr, palette.accent, palette.accentSoft))
                itemBox.addView(topRow)

                itemBox.addView(
                    TextView(this).apply {
                        text = "${p.provider.uppercase()} • From ${p.senderPhone} • ${p.userContact}"
                        textSize = 12f
                        setTextColor(palette.textSecondary)
                        setPadding(0, dp(4), 0, dp(8))
                    }
                )

                val btnRow = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
                btnRow.addView(
                    LiquidGlass.makeTactileButton(
                        this,
                        palette,
                        "Approve",
                        bgColorOverride = palette.successSoft,
                        textColorOverride = palette.success,
                        heightDp = 38,
                    ) {
                        submitPaymentDecisionAsync(p.id, "approve")
                    }.apply {
                        layoutParams = LinearLayout.LayoutParams(0, dp(38), 1f).apply { marginEnd = dp(8) }
                    }
                )
                btnRow.addView(
                    LiquidGlass.makeTactileButton(
                        this,
                        palette,
                        "Reject",
                        bgColorOverride = palette.dangerSoft,
                        textColorOverride = palette.danger,
                        heightDp = 38,
                    ) {
                        submitPaymentDecisionAsync(p.id, "reject")
                    }.apply {
                        layoutParams = LinearLayout.LayoutParams(0, dp(38), 1f)
                    }
                )
                itemBox.addView(btnRow)
                pendCard.addView(itemBox)
            }
            tabContent.addView(pendCard)
        }

        // Revenue by Mobile Money Channel
        tabContent.addView(LiquidGlass.makeSectionHeader(this, palette, "REVENUE BY PAYMENT CHANNEL"))
        val revCard = LiquidGlass.makeGlassCard(this, palette)
        d.byProvider.forEachIndexed { idx, row ->
            if (idx > 0) revCard.addView(LiquidGlass.makeSeparator(this, palette))
            val subText = if (row.currency == "SLSH" && row.local > 0) {
                "${row.count} orders • SL.Sh ${NumberFormat.getInstance().format(row.local.toLong())}"
            } else {
                "${row.count} orders"
            }
            revCard.addView(
                makeKeyValueRow(row.label, subText, "$${fmtDec(row.usd, 2)}", palette.textPrimary)
            )
        }
        revCard.addView(LiquidGlass.makeSeparator(this, palette))
        revCard.addView(
            makeKeyValueRow(
                "All-Time Gross Revenue",
                "${d.approvedCount} approved in selected window",
                "$${fmtDec(d.revenueAllTimeUsd, 2)}",
                palette.success,
            )
        )
        tabContent.addView(revCard)

        // Gemini API Accountant Card
        tabContent.addView(LiquidGlass.makeSectionHeader(this, palette, "GEMINI API ACCOUNTANT"))
        val aiCard = LiquidGlass.makeGlassCard(this, palette)
        aiCard.addView(
            makeKeyValueRow(
                "Paid API Key Cost",
                "${d.totalAiRequests} requests • ${fmtTokens(d.promptTokens)} in / ${fmtTokens(d.outputTokens)} out",
                "$${fmtDec(d.paidAiCostUsd, 5)}",
                palette.accent,
            )
        )
        aiCard.addView(LiquidGlass.makeSeparator(this, palette))
        aiCard.addView(
            makeKeyValueRow(
                "Free Pool Key Savings",
                "Free Trial traffic covered without paid billing",
                "$${fmtDec(d.freePoolAiCostUsd, 5)}",
                palette.success,
            )
        )
        if (d.legacySubSpentUsd > 0.0001 && d.paidAiCostUsd < d.legacySubSpentUsd) {
            aiCard.addView(LiquidGlass.makeSeparator(this, palette))
            aiCard.addView(
                makeKeyValueRow(
                    "Active Subscription Caps (Pre-Ledger)",
                    "Historical internal_spent_usd on active subs",
                    "$${fmtDec(d.legacySubSpentUsd, 4)}",
                    palette.textSecondary,
                )
            )
        }
        for (m in d.byModel) {
            aiCard.addView(LiquidGlass.makeSeparator(this, palette))
            val tag = if (m.usedFreePool) "Free Pool" else "Paid Key"
            aiCard.addView(
                makeKeyValueRow(
                    "${m.model} ($tag)",
                    "${m.requests} reqs • ${fmtTokens(m.promptTokens + m.outputTokens)} tokens",
                    "$${fmtDec(m.costUsd, 5)}",
                    palette.textPrimary,
                )
            )
        }
        tabContent.addView(aiCard)

        // Plans revenue & active count
        tabContent.addView(LiquidGlass.makeSectionHeader(this, palette, "REVENUE BY PLAN"))
        val planCard = LiquidGlass.makeGlassCard(this, palette)
        d.byPlan.forEachIndexed { idx, p ->
            if (idx > 0) planCard.addView(LiquidGlass.makeSeparator(this, palette))
            planCard.addView(
                makeKeyValueRow(p.label, "${p.count} purchases", "$${fmtDec(p.usd, 2)}", palette.textPrimary)
            )
        }
        tabContent.addView(planCard)

        if (d.recentPayments.isNotEmpty()) {
            tabContent.addView(LiquidGlass.makeSectionHeader(this, palette, "RECENT PAYMENTS"))
            val recentCard = LiquidGlass.makeGlassCard(this, palette)
            d.recentPayments.take(10).forEachIndexed { idx, item ->
                if (idx > 0) recentCard.addView(LiquidGlass.makeSeparator(this, palette))
                val isApproved = item.status == "approved"
                recentCard.addView(
                    makeKeyValueRow(
                        "#${item.id} ${item.userName} • ${item.plan.uppercase()}",
                        "${item.provider.uppercase()} (${item.senderPhone})",
                        if (isApproved) "+$${fmtDec(item.amountUsd, 2)}" else "REJECTED",
                        if (isApproved) palette.success else palette.danger,
                    )
                )
            }
            tabContent.addView(recentCard)
        }
    }

    private fun submitPaymentDecisionAsync(paymentId: Long, action: String) {
        val url = prefs.serverBaseUrl
        val sec = prefs.webhookSecret
        QueueDispatcher.executeAsync {
            val res = FounderApiClient.submitPaymentDecision(url, sec, paymentId, action)
            runOnUiThread {
                Toast.makeText(
                    this,
                    if (res.ok) "Payment #$paymentId -> ${res.data}" else "Error: ${res.error}",
                    Toast.LENGTH_SHORT,
                ).show()
                fetchDashboardAsync()
            }
        }
    }

    // -------------------------------------------------------------------------
    // TAB 2: USERS & SUBSCRIPTIONS
    // -------------------------------------------------------------------------
    private fun renderUsersTab() {
        val d = dashboardData
        val uData = usersData

        tabContent.addView(
            makeTabHeader(
                title = "Ardayda",
                subtitle = if (usersLoading) "Loading students..." else "${uData?.totalUsers ?: d?.totalUsers ?: 0} registered accounts",
                badgeText = "+${d?.newUsersInPeriod ?: 0} NEW",
                badgeFg = palette.accent,
                badgeBg = palette.accentSoft,
            ) {
                fetchUsersAsync()
                fetchDashboardAsync()
            }
        )

        if (!prefs.hasCredentials()) {
            renderMissingSecretPrompt()
            return
        }

        // Plan summary cards
        val summaryCard = LiquidGlass.makeGlassCard(this, palette)
        val row1 = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
        row1.addView(makeMiniMetric("Free Trial", "${d?.freeTrialUsers ?: 0}", palette.textPrimary, false))
        row1.addView(makeMiniMetric("Starter", "${d?.starterActive ?: 0}", palette.warning, true))
        row1.addView(makeMiniMetric("Plus", "${d?.plusActive ?: 0}", palette.accent, true))
        row1.addView(makeMiniMetric("Pro", "${d?.proActive ?: 0}", palette.success, true))
        summaryCard.addView(row1)

        if (uData != null) {
            summaryCard.addView(LiquidGlass.makeSeparator(this, palette).apply {
                setPadding(0, dp(10), 0, dp(10))
            })
            summaryCard.addView(
                TextView(this).apply {
                    text = "Curriculum: Somaliland ${uData.somalilandCount}  •  Somalia Federal ${uData.somaliaFederalCount}  •  Unset ${uData.unsetCount}"
                    textSize = 12f
                    setTextColor(palette.textSecondary)
                    setPadding(0, dp(8), 0, 0)
                }
            )
        }
        tabContent.addView(summaryCard)

        // Search + Filter Card
        val filterCard = LiquidGlass.makeGlassCard(this, palette)
        val searchBox = LiquidGlass.makeInput(
            this,
            palette,
            "Search name, phone, or email...",
            InputType.TYPE_CLASS_TEXT,
        ).apply {
            setText(userSearchQuery)
        }
        var lastChangeTimer: Runnable? = null
        searchBox.addTextChangedListener(object : TextWatcher {
            override fun beforeTextChanged(s: CharSequence?, start: Int, count: Int, after: Int) = Unit
            override fun onTextChanged(s: CharSequence?, start: Int, before: Int, count: Int) = Unit
            override fun afterTextChanged(s: Editable?) {
                userSearchQuery = s?.toString().orEmpty()
                lastChangeTimer?.let { searchBox.removeCallbacks(it) }
                val r = Runnable { fetchUsersAsync() }
                lastChangeTimer = r
                searchBox.postDelayed(r, 380L)
            }
        })
        filterCard.addView(searchBox)

        val planFilters = listOf("all" to "All", "pro" to "Pro", "plus" to "Plus", "starter" to "Starter", "free_trial" to "Trial")
        val chipRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            setPadding(0, dp(10), 0, 0)
        }
        planFilters.forEachIndexed { idx, (key, label) ->
            val active = selectedUserPlan == key
            chipRow.addView(
                TextView(this).apply {
                    text = label
                    textSize = 12f
                    typeface = Typeface.DEFAULT_BOLD
                    gravity = Gravity.CENTER
                    setTextColor(if (active) Color.WHITE else palette.textSecondary)
                    background = LiquidGlass.pillDrawable(
                        this@MainActivity,
                        if (active) palette.accent else palette.inputBg,
                    )
                    setPadding(dp(6), dp(7), dp(6), dp(7))
                    layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f).apply {
                        if (idx > 0) marginStart = dp(6)
                    }
                    setOnClickListener {
                        selectedUserPlan = key
                        fetchUsersAsync()
                        renderCurrentTab()
                    }
                }
            )
        }
        filterCard.addView(chipRow)
        tabContent.addView(filterCard)

        // Users List
        val listCard = LiquidGlass.makeGlassCard(this, palette)
        if (uData == null) {
            listCard.addView(
                TextView(this).apply {
                    text = if (usersError.isNotBlank()) "Error: $usersError" else "Loading students..."
                    textSize = 13f
                    setTextColor(if (usersError.isNotBlank()) palette.danger else palette.textSecondary)
                }
            )
        } else if (uData.items.isEmpty()) {
            listCard.addView(
                TextView(this).apply {
                    text = "No matching students found."
                    textSize = 13f
                    setTextColor(palette.textSecondary)
                }
            )
        } else {
            uData.items.forEachIndexed { idx, u ->
                if (idx > 0) listCard.addView(LiquidGlass.makeSeparator(this, palette))
                val row = LinearLayout(this).apply {
                    orientation = LinearLayout.VERTICAL
                    setPadding(0, dp(10), 0, dp(10))
                }
                val top = LinearLayout(this).apply {
                    orientation = LinearLayout.HORIZONTAL
                    gravity = Gravity.CENTER_VERTICAL
                }
                top.addView(
                    TextView(this).apply {
                        text = u.name
                        textSize = 15f
                        typeface = Typeface.DEFAULT_BOLD
                        setTextColor(palette.textPrimary)
                        layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
                    }
                )
                val planBadgeColor = when (u.plan) {
                    "pro" -> palette.success
                    "plus" -> palette.accent
                    "starter" -> palette.warning
                    else -> palette.textSecondary
                }
                val planBadgeBg = when (u.plan) {
                    "pro" -> palette.successSoft
                    "plus" -> palette.accentSoft
                    "starter" -> palette.warningSoft
                    else -> palette.inputBg
                }
                val label = if (u.isExpired) "${u.plan.uppercase()} EXP" else u.plan.uppercase()
                top.addView(LiquidGlass.makeBadge(this, label, planBadgeColor, planBadgeBg))
                row.addView(top)

                val contact = listOf(u.phone, u.email).filter { it.isNotBlank() }.joinToString(" • ")
                val gradeStr = u.grade?.let { "G$it" } ?: "No grade"
                val curStr = when (u.curriculum) {
                    "somaliland" -> "Somaliland"
                    "somalia_federal" -> "Federal${if (u.state.isNotBlank()) " (${u.state})" else ""}"
                    else -> "No region"
                }
                row.addView(
                    TextView(this).apply {
                        text = "$contact  •  $gradeStr · $curStr"
                        textSize = 12f
                        setTextColor(palette.textSecondary)
                        setPadding(0, dp(3), 0, dp(2))
                    }
                )
                row.addView(
                    TextView(this).apply {
                        text = "Paid: $${fmtDec(u.totalPaidUsd, 2)}  •  AI Cost: $${fmtDec(u.aiCostUsd, 4)}  •  Msgs: ${u.messagesUsed}"
                        textSize = 12f
                        setTextColor(palette.textPrimary)
                    }
                )
                listCard.addView(row)
            }
        }
        tabContent.addView(listCard)
    }

    // -------------------------------------------------------------------------
    // TAB 3: GATEWAY (SMS AUTO-PAY)
    // -------------------------------------------------------------------------
    private fun renderGatewayTab() {
        val pending = queueDb.countPending()
        val sent = queueDb.countSent()
        val ready = prefs.gatewayEnabled && prefs.hasCredentials() && hasSmsPermission()

        tabContent.addView(
            makeTabHeader(
                title = "SMS Gateway",
                subtitle = "$sent sent  •  $pending retrying  •  ${prefs.lastHeartbeatStatus}",
                badgeText = when {
                    ready -> "ACTIVE"
                    !prefs.hasCredentials() || !hasSmsPermission() -> "SETUP"
                    else -> "PAUSED"
                },
                badgeFg = if (ready) palette.success else palette.accent,
                badgeBg = if (ready) palette.successSoft else palette.accentSoft,
            ) {
                renderCurrentTab()
            }
        )

        tabContent.addView(LiquidGlass.makeSectionHeader(this, palette, "PHONE RELIABILITY CHECKLIST"))
        val checkCard = LiquidGlass.makeGlassCard(this, palette, paddingH = 0, paddingV = 4)
        checkCard.addView(
            makeActionRow(
                "SMS Permission",
                "Read incoming Zaad, eDahab & EVC Plus receipts",
                if (hasSmsPermission()) "Granted" else "Allow",
                hasSmsPermission(),
            ) { requestSmsPermission() }
        )
        checkCard.addView(LiquidGlass.makeSeparator(this, palette, 16))
        checkCard.addView(
            makeActionRow(
                "Notification Access",
                "Keeps foreground listener alive with screen off",
                if (hasNotificationPermission()) "Granted" else "Allow",
                hasNotificationPermission(),
            ) { requestNotificationPermission() }
        )
        checkCard.addView(LiquidGlass.makeSeparator(this, palette, 16))
        checkCard.addView(
            makeActionRow(
                "Battery Unrestricted",
                "Prevents Samsung/Android Doze from sleeping 4G",
                if (isBatteryUnrestricted()) "Unrestricted" else "Fix",
                isBatteryUnrestricted(),
            ) { openBatteryOptimizationPrompt() }
        )
        tabContent.addView(checkCard)

        tabContent.addView(LiquidGlass.makeSectionHeader(this, palette, "CONTROLS"))
        val ctrlCard = LiquidGlass.makeGlassCard(this, palette)
        ctrlCard.addView(
            LiquidGlass.makeTactileButton(
                this,
                palette,
                if (prefs.gatewayEnabled) "Pause Gateway" else "Start Gateway",
                filled = true,
            ) {
                handleToggleGateway()
            }
        )
        val btnRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            setPadding(0, dp(10), 0, 0)
        }
        btnRow.addView(
            LiquidGlass.makeTactileButton(this, palette, "Test Ping (1.1.1.1)", filled = false) {
                runTestPing()
            }.apply {
                layoutParams = LinearLayout.LayoutParams(0, dp(44), 1f).apply { marginEnd = dp(8) }
            }
        )
        btnRow.addView(
            LiquidGlass.makeTactileButton(
                this,
                palette,
                if (pending > 0) "Retry ($pending)" else "Retry Queue",
                filled = false,
            ) {
                retryPendingNow()
            }.apply {
                layoutParams = LinearLayout.LayoutParams(0, dp(44), 1f)
            }
        )
        ctrlCard.addView(btnRow)

        val filterRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(0, dp(14), 0, 0)
        }
        val filterText = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
        }
        filterText.addView(
            TextView(this).apply {
                text = "Mobile-Money SMS Only"
                textSize = 14f
                typeface = Typeface.DEFAULT_BOLD
                setTextColor(palette.textPrimary)
            }
        )
        filterText.addView(
            TextView(this).apply {
                text = "Keeps personal chats and OTP codes private on device"
                textSize = 12f
                setTextColor(palette.textSecondary)
            }
        )
        filterRow.addView(filterText)
        filterRow.addView(
            Switch(this).apply {
                isChecked = prefs.mobileMoneyOnly
                setOnCheckedChangeListener { _, checked -> prefs.mobileMoneyOnly = checked }
            }
        )
        ctrlCard.addView(filterRow)
        tabContent.addView(ctrlCard)

        tabContent.addView(LiquidGlass.makeSectionHeader(this, palette, "RECENT DELIVERY QUEUE"))
        val logs = queueDb.listRecentLogs(30)
        val logCard = LiquidGlass.makeGlassCard(this, palette)
        renderLogsInto(logCard, logs)
        tabContent.addView(logCard)
    }

    private fun renderLogsInto(container: LinearLayout, logs: List<QueuedSms>) {
        if (logs.isEmpty()) {
            container.addView(
                TextView(this).apply {
                    text = "No payment SMS forwarded yet. Incoming Zaad, eDahab, and EVC Plus receipts appear here."
                    textSize = 13f
                    setTextColor(palette.textSecondary)
                }
            )
            return
        }
        logs.forEachIndexed { idx, item ->
            if (idx > 0) container.addView(LiquidGlass.makeSeparator(this, palette))
            val box = LinearLayout(this).apply {
                orientation = LinearLayout.VERTICAL
                setPadding(0, dp(9), 0, dp(9))
            }
            val top = LinearLayout(this).apply {
                orientation = LinearLayout.HORIZONTAL
                gravity = Gravity.CENTER_VERTICAL
            }
            top.addView(
                TextView(this).apply {
                    text = "${item.sender.ifBlank { "SMS" }} • ${timeFormat.format(Date(item.createdAtMs))}"
                    textSize = 13f
                    typeface = Typeface.DEFAULT_BOLD
                    setTextColor(palette.textPrimary)
                    layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
                }
            )
            val statusTxt = when (item.status) {
                SmsQueueDb.STATUS_SENT -> "SENT ${item.lastHttpCode}"
                SmsQueueDb.STATUS_PENDING -> "RETRY #${item.attempts}"
                else -> "FAILED"
            }
            val statusFg = when (item.status) {
                SmsQueueDb.STATUS_SENT -> palette.success
                SmsQueueDb.STATUS_PENDING -> palette.warning
                else -> palette.danger
            }
            top.addView(
                TextView(this).apply {
                    text = statusTxt
                    textSize = 11f
                    typeface = Typeface.DEFAULT_BOLD
                    setTextColor(statusFg)
                }
            )
            box.addView(top)
            box.addView(
                TextView(this).apply {
                    text = item.message.replace('\n', ' ').take(96)
                    textSize = 12f
                    setTextColor(palette.textSecondary)
                    setPadding(0, dp(3), 0, 0)
                }
            )
            if (item.lastError.isNotBlank()) {
                box.addView(
                    TextView(this).apply {
                        text = item.lastError
                        textSize = 11f
                        setTextColor(if (item.status == SmsQueueDb.STATUS_SENT) palette.textSecondary else palette.danger)
                        setPadding(0, dp(2), 0, 0)
                    }
                )
            }
            container.addView(box)
        }
    }

    // -------------------------------------------------------------------------
    // TAB 4: SYSTEM HEALTH, SECURITY & SETTINGS
    // -------------------------------------------------------------------------
    private fun renderSystemTab() {
        val sys = systemData
        tabContent.addView(
            makeTabHeader(
                title = "System & Lock",
                subtitle = if (systemLoading) "Checking Render, MySQL & Qdrant..." else "Live infrastructure, security & appearance",
                badgeText = sys?.appEnv?.uppercase() ?: "LOCAL",
                badgeFg = if (sys?.databaseOk == true) palette.success else palette.textSecondary,
                badgeBg = if (sys?.databaseOk == true) palette.successSoft else palette.inputBg,
            ) {
                fetchSystemAsync()
            }
        )

        if (sys != null) {
            tabContent.addView(LiquidGlass.makeSectionHeader(this, palette, "LIVE INFRASTRUCTURE"))
            val infraCard = LiquidGlass.makeGlassCard(this, palette)
            infraCard.addView(
                makeKeyValueRow(
                    "Hostinger MySQL",
                    if (sys.databaseOk) "Connected via Render pool" else "Disconnected",
                    if (sys.databaseOk) "${sys.databaseLatencyMs} ms" else "DOWN",
                    if (sys.databaseOk) palette.success else palette.danger,
                )
            )
            infraCard.addView(LiquidGlass.makeSeparator(this, palette))
            infraCard.addView(
                makeKeyValueRow(
                    "Auto-Pay Mode",
                    "Cap: $${fmtDec(sys.autoPayMaxUsd, 2)} • Rate: ${sys.slshRate} SL.Sh",
                    if (!sys.autoPayEnabled) "OFF" else if (sys.autoPayDryRun) "DRY RUN" else "LIVE",
                    if (!sys.autoPayEnabled) palette.danger else if (sys.autoPayDryRun) palette.warning else palette.success,
                )
            )
            infraCard.addView(LiquidGlass.makeSeparator(this, palette))
            infraCard.addView(
                makeKeyValueRow(
                    "SMS Receipts Matched",
                    "Total ${sys.smsReceiptsTotal} logged on backend",
                    "${sys.smsReceiptsMatched} matched",
                    palette.textPrimary,
                )
            )
            infraCard.addView(LiquidGlass.makeSeparator(this, palette))
            infraCard.addView(
                makeKeyValueRow(
                    "Books & Past Exams",
                    "WebP ready: ${sys.booksReady}/${sys.booksTotal} books • ${sys.pagesIndexed} RAG pages",
                    "${sys.examsTotal} exams",
                    palette.textPrimary,
                )
            )
            infraCard.addView(LiquidGlass.makeSeparator(this, palette))
            infraCard.addView(
                makeKeyValueRow(
                    "Qdrant Vector Search",
                    if (sys.qdrantConfigured) "Collection aqoonle_pages" else "Not configured",
                    if (sys.qdrantOnline) "${sys.qdrantVectorsCount} vectors" else "OFFLINE",
                    if (sys.qdrantOnline) palette.success else palette.warning,
                )
            )
            infraCard.addView(LiquidGlass.makeSeparator(this, palette))
            infraCard.addView(
                makeKeyValueRow(
                    "Gemini Models",
                    "Chat: ${sys.chatModel}\nVision: ${sys.visionModel}",
                    "${sys.freeTrialKeysCount} Free Keys",
                    palette.accent,
                )
            )
            tabContent.addView(infraCard)
        } else if (systemError.isNotBlank()) {
            val errCard = LiquidGlass.makeGlassCard(this, palette)
            errCard.addView(
                TextView(this).apply {
                    text = "System check: $systemError"
                    textSize = 13f
                    setTextColor(palette.danger)
                }
            )
            tabContent.addView(errCard)
        }

        // Security & Fingerprint Settings
        tabContent.addView(LiquidGlass.makeSectionHeader(this, palette, "APP LOCK & FINGERPRINT"))
        val secCard = LiquidGlass.makeGlassCard(this, palette)

        val bioStatus = BiometricHelper.checkAvailability(this)
        val fpRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(0, dp(4), 0, dp(10))
        }
        val fpCol = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
        }
        fpCol.addView(
            TextView(this).apply {
                text = "Fingerprint Unlock"
                textSize = 15f
                typeface = Typeface.DEFAULT_BOLD
                setTextColor(palette.textPrimary)
            }
        )
        fpCol.addView(
            TextView(this).apply {
                text = BiometricHelper.statusSummary(this@MainActivity)
                textSize = 12f
                setTextColor(if (bioStatus == BiometricAvailability.READY) palette.success else palette.textSecondary)
            }
        )
        fpRow.addView(fpCol)
        fpRow.addView(
            Switch(this).apply {
                isChecked = prefs.biometricEnabled && bioStatus == BiometricAvailability.READY
                isEnabled = bioStatus == BiometricAvailability.READY
                setOnCheckedChangeListener { _, checked ->
                    if (checked) {
                        BiometricHelper.promptUnlock(
                            activity = this@MainActivity,
                            title = "Confirm Fingerprint",
                            subtitle = "Verify your fingerprint to enable quick unlock",
                            onSuccess = {
                                prefs.biometricEnabled = true
                                Toast.makeText(this@MainActivity, "Fingerprint enabled", Toast.LENGTH_SHORT).show()
                                renderCurrentTab()
                            },
                            onError = {
                                prefs.biometricEnabled = false
                                isChecked = false
                            },
                        )
                    } else {
                        prefs.biometricEnabled = false
                    }
                }
            }
        )
        secCard.addView(fpRow)
        secCard.addView(LiquidGlass.makeSeparator(this, palette))

        // Lock timeout selector
        secCard.addView(
            TextView(this).apply {
                text = "Auto-Lock Timing"
                textSize = 14f
                typeface = Typeface.DEFAULT_BOLD
                setTextColor(palette.textPrimary)
                setPadding(0, dp(10), 0, dp(8))
            }
        )
        val timeouts = listOf(0 to "Immediately", 60 to "After 1 min", 300 to "After 5 min")
        val toRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            setPadding(0, 0, 0, dp(12))
        }
        timeouts.forEachIndexed { idx, (secVal, label) ->
            val selected = prefs.lockTimeoutSeconds == secVal
            toRow.addView(
                TextView(this).apply {
                    text = label
                    textSize = 12f
                    typeface = Typeface.DEFAULT_BOLD
                    gravity = Gravity.CENTER
                    setTextColor(if (selected) Color.WHITE else palette.textSecondary)
                    background = LiquidGlass.pillDrawable(
                        this@MainActivity,
                        if (selected) palette.accent else palette.inputBg,
                    )
                    setPadding(dp(6), dp(8), dp(6), dp(8))
                    layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f).apply {
                        if (idx > 0) marginStart = dp(8)
                    }
                    setOnClickListener {
                        prefs.lockTimeoutSeconds = secVal
                        renderCurrentTab()
                    }
                }
            )
        }
        secCard.addView(toRow)

        val lockBtns = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
        lockBtns.addView(
            LiquidGlass.makeTactileButton(this, palette, "Change PIN", filled = false) {
                showLockOverlay(LockMode.SETUP_NEW, allowCancel = true)
            }.apply {
                layoutParams = LinearLayout.LayoutParams(0, dp(42), 1f).apply { marginEnd = dp(8) }
            }
        )
        lockBtns.addView(
            LiquidGlass.makeTactileButton(this, palette, "Lock Now", filled = false) {
                isUnlockedSession = false
                biometricAutoPromptedThisLock = false
                showLockOverlay(LockMode.UNLOCK)
            }.apply {
                layoutParams = LinearLayout.LayoutParams(0, dp(42), 1f)
            }
        )
        secCard.addView(lockBtns)
        tabContent.addView(secCard)

        // Appearance
        tabContent.addView(LiquidGlass.makeSectionHeader(this, palette, "APPEARANCE"))
        val themeCard = LiquidGlass.makeGlassCard(this, palette)
        val modes = listOf(
            GatewayPrefs.THEME_SYSTEM to "System",
            GatewayPrefs.THEME_LIGHT to "Light",
            GatewayPrefs.THEME_DARK to "Dark",
        )
        val modeRow = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
        modes.forEachIndexed { idx, (key, label) ->
            val selected = prefs.themeMode == key
            modeRow.addView(
                TextView(this).apply {
                    text = label
                    textSize = 13f
                    typeface = Typeface.DEFAULT_BOLD
                    gravity = Gravity.CENTER
                    setTextColor(if (selected) Color.WHITE else palette.textSecondary)
                    background = LiquidGlass.pillDrawable(
                        this@MainActivity,
                        if (selected) palette.accent else palette.inputBg,
                    )
                    setPadding(dp(8), dp(9), dp(8), dp(9))
                    layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f).apply {
                        if (idx > 0) marginStart = dp(8)
                    }
                    setOnClickListener {
                        prefs.themeMode = key
                        buildShell()
                    }
                }
            )
        }
        themeCard.addView(modeRow)
        tabContent.addView(themeCard)

        // Server Credentials
        tabContent.addView(LiquidGlass.makeSectionHeader(this, palette, "SERVER CONNECTION"))
        val cfgCard = LiquidGlass.makeGlassCard(this, palette)
        cfgCard.addView(
            TextView(this).apply {
                text = "Backend Base URL"
                textSize = 12f
                typeface = Typeface.DEFAULT_BOLD
                setTextColor(palette.textSecondary)
                setPadding(0, 0, 0, dp(6))
            }
        )
        val urlInput = LiquidGlass.makeInput(
            this,
            palette,
            "https://aqoonle.onrender.com",
            InputType.TYPE_TEXT_VARIATION_URI,
        ).apply { setText(prefs.serverBaseUrl) }
        cfgCard.addView(urlInput)

        cfgCard.addView(
            TextView(this).apply {
                text = "SMS Webhook & Founder Secret"
                textSize = 12f
                typeface = Typeface.DEFAULT_BOLD
                setTextColor(palette.textSecondary)
                setPadding(0, dp(12), 0, dp(6))
            }
        )
        val secretInput = LiquidGlass.makeInput(
            this,
            palette,
            "Paste SMS_WEBHOOK_SECRET",
            InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_PASSWORD,
        ).apply { setText(prefs.webhookSecret) }
        cfgCard.addView(secretInput)

        cfgCard.addView(
            LiquidGlass.makeTactileButton(this, palette, "Save & Sync All Data", filled = true) {
                prefs.serverBaseUrl = urlInput.text.toString()
                prefs.webhookSecret = secretInput.text.toString()
                Toast.makeText(this, "Saved — refreshing dashboard", Toast.LENGTH_SHORT).show()
                refreshAllTabsData()
                renderCurrentTab()
            }.apply {
                layoutParams = LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT,
                    dp(46),
                ).apply { topMargin = dp(12) }
            }
        )
        tabContent.addView(cfgCard)
    }

    private fun renderMissingSecretPrompt() {
        val card = LiquidGlass.makeGlassCard(this, palette)
        card.addView(
            TextView(this).apply {
                text = "Enter SMS_WEBHOOK_SECRET in System tab"
                textSize = 16f
                typeface = Typeface.DEFAULT_BOLD
                setTextColor(palette.textPrimary)
            }
        )
        card.addView(
            TextView(this).apply {
                text = "Your Founder Accountant, Users list, and SMS Gateway authenticate securely using your server secret."
                textSize = 13f
                setTextColor(palette.textSecondary)
                setPadding(0, dp(6), 0, dp(12))
            }
        )
        card.addView(
            LiquidGlass.makeTactileButton(this, palette, "Open System Settings", filled = true) {
                activeTab = TAB_SYSTEM
                activeScrollY = 0
                renderDock()
                renderCurrentTab()
            }
        )
        tabContent.addView(card)
    }

    // -------------------------------------------------------------------------
    // SHARED UI COMPONENTS & GATEWAY ACTIONS
    // -------------------------------------------------------------------------
    private fun makeTabHeader(
        title: String,
        subtitle: String,
        badgeText: String,
        badgeFg: Int,
        badgeBg: Int,
        onRefresh: () -> Unit,
    ): View {
        val row = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(4), 0, dp(4), dp(14))
        }
        val col = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f).apply {
                marginEnd = dp(10)
            }
        }
        col.addView(
            TextView(this).apply {
                text = title
                textSize = 26f
                typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
                setTextColor(palette.textPrimary)
            }
        )
        col.addView(
            TextView(this).apply {
                text = subtitle
                textSize = 12f
                setTextColor(palette.textSecondary)
                setPadding(0, dp(2), 0, 0)
            }
        )
        row.addView(col)
        row.addView(
            LiquidGlass.makeBadge(this, badgeText, badgeFg, badgeBg).apply {
                setOnClickListener {
                    it.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
                    onRefresh()
                }
            }
        )
        return row
    }

    private fun makeMiniMetric(label: String, value: String, valueColor: Int, marginStart: Boolean): View {
        val col = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f).apply {
                if (marginStart) this.marginStart = dp(8)
            }
        }
        col.addView(
            TextView(this).apply {
                text = label
                textSize = 11f
                setTextColor(palette.textSecondary)
            }
        )
        col.addView(
            TextView(this).apply {
                text = value
                textSize = 15f
                typeface = Typeface.DEFAULT_BOLD
                setTextColor(valueColor)
                setPadding(0, dp(2), 0, 0)
            }
        )
        return col
    }

    private fun makeKeyValueRow(title: String, subtitle: String, value: String, valueColor: Int): View {
        val row = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(0, dp(10), 0, dp(10))
        }
        val left = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f).apply {
                marginEnd = dp(10)
            }
        }
        left.addView(
            TextView(this).apply {
                text = title
                textSize = 14f
                typeface = Typeface.DEFAULT_BOLD
                setTextColor(palette.textPrimary)
            }
        )
        left.addView(
            TextView(this).apply {
                text = subtitle
                textSize = 12f
                setTextColor(palette.textSecondary)
                setPadding(0, dp(2), 0, 0)
            }
        )
        row.addView(left)
        row.addView(
            TextView(this).apply {
                text = value
                textSize = 14f
                typeface = Typeface.DEFAULT_BOLD
                setTextColor(valueColor)
                gravity = Gravity.END
            }
        )
        return row
    }

    private fun makeActionRow(
        title: String,
        subtitle: String,
        badgeLabel: String,
        ok: Boolean,
        onClick: () -> Unit,
    ): View {
        val row = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            minimumHeight = dp(56)
            setPadding(dp(16), dp(10), dp(16), dp(10))
            setOnClickListener { onClick() }
        }
        val left = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f).apply {
                marginEnd = dp(10)
            }
        }
        left.addView(
            TextView(this).apply {
                text = title
                textSize = 14f
                typeface = Typeface.DEFAULT_BOLD
                setTextColor(palette.textPrimary)
            }
        )
        left.addView(
            TextView(this).apply {
                text = subtitle
                textSize = 12f
                setTextColor(palette.textSecondary)
            }
        )
        row.addView(left)
        row.addView(
            LiquidGlass.makeBadge(
                this,
                badgeLabel,
                if (ok) palette.success else palette.accent,
                if (ok) palette.successSoft else palette.accentSoft,
            )
        )
        return row
    }

    private fun handleToggleGateway() {
        if (prefs.gatewayEnabled) {
            prefs.gatewayEnabled = false
            GatewayService.stop(this)
            Toast.makeText(this, "Gateway paused", Toast.LENGTH_SHORT).show()
            renderCurrentTab()
            return
        }
        if (!prefs.hasCredentials()) {
            Toast.makeText(this, "Enter SMS_WEBHOOK_SECRET in System tab first", Toast.LENGTH_LONG).show()
            return
        }
        if (!hasSmsPermission()) {
            requestSmsPermission()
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
            runOnUiThread { if (!isLocked()) renderCurrentTab() }
        }
        renderCurrentTab()
    }

    private fun runTestPing() {
        if (!prefs.hasCredentials()) {
            Toast.makeText(this, "Enter SMS_WEBHOOK_SECRET in System tab first", Toast.LENGTH_SHORT).show()
            return
        }
        QueueDispatcher.executeAsync {
            val ok = QueueDispatcher.sendHeartbeat(applicationContext)
            runOnUiThread {
                Toast.makeText(
                    this,
                    if (ok) "Server connected (HTTP 200)" else prefs.lastHeartbeatStatus,
                    Toast.LENGTH_LONG,
                ).show()
                if (!isLocked()) renderCurrentTab()
            }
        }
    }

    private fun retryPendingNow() {
        val resetCount = queueDb.resetAllToPendingNow()
        RetryWorker.enqueueImmediateRetry(this)
        QueueDispatcher.executeAsync {
            QueueDispatcher.flushPending(applicationContext)
            runOnUiThread {
                Toast.makeText(this, "Queue checked ($resetCount queued)", Toast.LENGTH_SHORT).show()
                if (!isLocked()) renderCurrentTab()
            }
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
            ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.POST_NOTIFICATIONS), 102)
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

    private fun fmtDec(v: Double, decimals: Int): String =
        String.format(Locale.US, "%.${decimals}f", v)

    private fun fmtTokens(tokens: Long): String = when {
        tokens >= 1_000_000L -> String.format(Locale.US, "%.2fM", tokens / 1_000_000.0)
        tokens >= 1_000L -> String.format(Locale.US, "%.1fK", tokens / 1_000.0)
        else -> tokens.toString()
    }

    private fun dp(value: Int): Int = LiquidGlass.dp(this, value)

    companion object {
        private const val TAB_ACCOUNTANT = 0
        private const val TAB_USERS = 1
        private const val TAB_GATEWAY = 2
        private const val TAB_SYSTEM = 3
    }
}
