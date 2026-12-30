package com.aqoonle.smsgateway.ui

import android.animation.ObjectAnimator
import android.content.Context
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.view.Gravity
import android.view.HapticFeedbackConstants
import android.view.View
import android.view.ViewGroup
import android.view.animation.CycleInterpolator
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import androidx.core.content.ContextCompat
import com.aqoonle.smsgateway.R

enum class LockMode {
    UNLOCK,
    SETUP_NEW,
    SETUP_CONFIRM,
}

class LockScreenView(
    context: Context,
    private val palette: ThemePalette,
    initialMode: LockMode,
    private val biometricReady: Boolean,
    private val onVerifyPin: (String) -> Boolean,
    private val onPinCreated: (String) -> Unit,
    private val onRequestFingerprint: () -> Unit,
    private val onCancelSetup: (() -> Unit)? = null,
) : FrameLayout(context) {

    private var mode: LockMode = initialMode
    private var firstPin: String = ""
    private val digits = StringBuilder()

    private val lockIconView: ImageView
    private val titleView: TextView
    private val errorView: TextView
    private val dotsRow: LinearLayout
    private val dotViews = ArrayList<View>(4)
    private val fingerprintKeyBtn: View

    init {
        setBackgroundColor(if (palette.isDark) 0xEB000000.toInt() else 0xECF2F2F7.toInt())
        isClickable = true
        isFocusable = true

        val content = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(dp(24), dp(48), dp(24), dp(28))
            layoutParams = LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT,
            )
        }

        // Animated compact lock badge (no heavy light circle background)
        lockIconView = ImageView(context).apply {
            setImageResource(R.drawable.ic_lock_closed)
            setColorFilter(palette.accent)
            layoutParams = LinearLayout.LayoutParams(dp(34), dp(34)).apply {
                bottomMargin = dp(14)
            }
        }
        content.addView(lockIconView)
        startBreathingLockAnimation()

        titleView = TextView(context).apply {
            textSize = 21f
            typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
            setTextColor(palette.textPrimary)
            gravity = Gravity.CENTER
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.WRAP_CONTENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
            ).apply {
                bottomMargin = dp(18)
            }
        }
        content.addView(titleView)

        dotsRow = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.WRAP_CONTENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
            ).apply {
                bottomMargin = dp(14)
            }
        }
        repeat(4) { idx ->
            val dot = View(context).apply {
                layoutParams = LinearLayout.LayoutParams(dp(14), dp(14)).apply {
                    if (idx > 0) marginStart = dp(16)
                }
            }
            dotViews.add(dot)
            dotsRow.addView(dot)
        }
        content.addView(dotsRow)

        errorView = TextView(context).apply {
            textSize = 13f
            typeface = Typeface.DEFAULT_BOLD
            setTextColor(palette.danger)
            gravity = Gravity.CENTER
            minHeight = dp(22)
            visibility = View.INVISIBLE
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.WRAP_CONTENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
            ).apply {
                bottomMargin = dp(18)
            }
        }
        content.addView(errorView)

        // Spacer pushes keypad comfortably into thumb reach
        content.addView(
            View(context).apply {
                layoutParams = LinearLayout.LayoutParams(1, 0, 1f)
            }
        )

        // Glass numeric keypad (1-9, Fingerprint, 0, Backspace)
        val keypad = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            layoutParams = LinearLayout.LayoutParams(
                dp(292),
                ViewGroup.LayoutParams.WRAP_CONTENT,
            )
        }

        val rows = listOf(
            listOf("1", "2", "3"),
            listOf("4", "5", "6"),
            listOf("7", "8", "9"),
        )
        for (rowNums in rows) {
            val row = LinearLayout(context).apply {
                orientation = LinearLayout.HORIZONTAL
                gravity = Gravity.CENTER
                layoutParams = LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT,
                    ViewGroup.LayoutParams.WRAP_CONTENT,
                ).apply {
                    bottomMargin = dp(14)
                }
            }
            rowNums.forEachIndexed { idx, num ->
                row.addView(makeDigitKey(num, idx > 0))
            }
            keypad.addView(row)
        }

        // Bottom row: Fingerprint / Cancel | 0 | Backspace
        val bottomRow = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
            )
        }

        fingerprintKeyBtn = if (mode == LockMode.UNLOCK && biometricReady) {
            makeIconKey(R.drawable.ic_fingerprint, palette.accent, hasStartGap = false) {
                onRequestFingerprint()
            }
        } else if (onCancelSetup != null) {
            makeTextActionKey("Cancel", hasStartGap = false) { onCancelSetup.invoke() }
        } else {
            View(context).apply {
                layoutParams = LinearLayout.LayoutParams(dp(74), dp(74))
            }
        }
        bottomRow.addView(fingerprintKeyBtn)
        bottomRow.addView(makeDigitKey("0", hasStartGap = true))
        bottomRow.addView(
            makeIconKey(R.drawable.ic_backspace, palette.textSecondary, hasStartGap = true) {
                if (digits.isNotEmpty()) {
                    digits.deleteCharAt(digits.length - 1)
                    errorView.visibility = View.INVISIBLE
                    updateDots()
                }
            }
        )
        keypad.addView(bottomRow)

        content.addView(keypad)
        addView(content)

        updateHeaderText()
        updateDots()
    }

    private fun updateHeaderText() {
        titleView.text = when (mode) {
            LockMode.UNLOCK -> "Unlock Aqoonle Founder"
            LockMode.SETUP_NEW -> "Create 4-Digit PIN"
            LockMode.SETUP_CONFIRM -> "Confirm Your PIN"
        }
    }

    private fun makeDigitKey(digit: String, hasStartGap: Boolean): TextView {
        return TextView(context).apply {
            text = digit
            textSize = 27f
            typeface = Typeface.create("sans-serif-light", Typeface.NORMAL)
            setTextColor(palette.textPrimary)
            gravity = Gravity.CENTER
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(palette.keySurface)
                setStroke(1, palette.glassStroke)
            }
            elevation = dp(1).toFloat()
            layoutParams = LinearLayout.LayoutParams(dp(74), dp(74)).apply {
                if (hasStartGap) marginStart = dp(24)
            }
            LiquidGlass.attachPressScale(this)
            setOnClickListener {
                it.performHapticFeedback(HapticFeedbackConstants.KEYBOARD_TAP)
                onDigitPressed(digit)
            }
        }
    }

    private fun makeIconKey(
        iconRes: Int,
        tint: Int,
        hasStartGap: Boolean,
        onClick: () -> Unit,
    ): FrameLayout {
        val box = FrameLayout(context).apply {
            layoutParams = LinearLayout.LayoutParams(dp(74), dp(74)).apply {
                if (hasStartGap) marginStart = dp(24)
            }
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(if (iconRes == R.drawable.ic_fingerprint) palette.accentSoft else Color.TRANSPARENT)
            }
            LiquidGlass.attachPressScale(this)
            setOnClickListener {
                it.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
                onClick()
            }
        }
        val iv = ImageView(context).apply {
            setImageResource(iconRes)
            setColorFilter(tint)
            layoutParams = LayoutParams(dp(28), dp(28), Gravity.CENTER)
        }
        box.addView(iv)
        return box
    }

    private fun makeTextActionKey(label: String, hasStartGap: Boolean, onClick: () -> Unit): TextView {
        return TextView(context).apply {
            text = label
            textSize = 14f
            typeface = Typeface.DEFAULT_BOLD
            setTextColor(palette.textSecondary)
            gravity = Gravity.CENTER
            layoutParams = LinearLayout.LayoutParams(dp(74), dp(74)).apply {
                if (hasStartGap) marginStart = dp(24)
            }
            setOnClickListener { onClick() }
        }
    }

    private fun onDigitPressed(digit: String) {
        if (digits.length >= 4) return
        errorView.visibility = View.INVISIBLE
        digits.append(digit)
        updateDots()

        if (digits.length == 4) {
            val entered = digits.toString()
            postDelayed({ handlePinComplete(entered) }, 90L)
        }
    }

    private fun handlePinComplete(entered: String) {
        when (mode) {
            LockMode.UNLOCK -> {
                if (onVerifyPin(entered)) {
                    digits.clear()
                    updateDots()
                } else {
                    showWrongPin("Wrong PIN — try again")
                }
            }
            LockMode.SETUP_NEW -> {
                firstPin = entered
                digits.clear()
                mode = LockMode.SETUP_CONFIRM
                updateHeaderText()
                updateDots()
            }
            LockMode.SETUP_CONFIRM -> {
                if (entered == firstPin) {
                    digits.clear()
                    updateDots()
                    onPinCreated(entered)
                } else {
                    firstPin = ""
                    mode = LockMode.SETUP_NEW
                    updateHeaderText()
                    showWrongPin("PINs did not match")
                }
            }
        }
    }

    private fun showWrongPin(msg: String) {
        digits.clear()
        updateDots()
        errorView.text = msg
        errorView.visibility = View.VISIBLE

        ObjectAnimator.ofFloat(dotsRow, "translationX", 0f, 18f).apply {
            duration = 320L
            interpolator = CycleInterpolator(3f)
            start()
        }
        ObjectAnimator.ofFloat(errorView, "translationX", 0f, 14f).apply {
            duration = 320L
            interpolator = CycleInterpolator(3f)
            start()
        }
        doubleBuzz()
    }

    @Suppress("DEPRECATION")
    private fun doubleBuzz() {
        val vibrator: Vibrator? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val vm = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
            vm?.defaultVibrator
        } else {
            context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
        vibrator ?: return
        if (!vibrator.hasVibrator()) return
        runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vibrator.vibrate(VibrationEffect.createWaveform(longArrayOf(0, 45, 70, 55), -1))
            } else {
                vibrator.vibrate(longArrayOf(0, 45, 70, 55), -1)
            }
        }
    }

    private fun updateDots() {
        dotViews.forEachIndexed { idx, v ->
            val filled = idx < digits.length
            v.background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                if (filled) {
                    setColor(palette.accent)
                } else {
                    setColor(Color.TRANSPARENT)
                    setStroke(dp(2), palette.textSecondary)
                }
            }
        }
    }

    private fun startBreathingLockAnimation() {
        lockIconView.animate()
            .scaleX(1.1f)
            .scaleY(1.1f)
            .setDuration(900L)
            .withEndAction {
                lockIconView.animate()
                    .scaleX(1f)
                    .scaleY(1f)
                    .setDuration(900L)
                    .withEndAction { if (isAttachedToWindow) startBreathingLockAnimation() }
                    .start()
            }
            .start()
    }

    private fun dp(value: Int): Int = LiquidGlass.dp(context, value)

    @Suppress("unused")
    private fun ensureColorCompatRef(): Int = ContextCompat.getColor(context, R.color.accent)
}
