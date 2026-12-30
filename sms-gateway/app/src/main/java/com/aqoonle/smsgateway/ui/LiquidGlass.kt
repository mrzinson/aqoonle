package com.aqoonle.smsgateway.ui

import android.content.Context
import android.content.res.Configuration
import android.graphics.Color
import android.graphics.RenderEffect
import android.graphics.Shader
import android.graphics.Typeface
import android.graphics.drawable.Drawable
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.view.Gravity
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.widget.Button
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.TextView
import androidx.core.content.ContextCompat
import com.aqoonle.smsgateway.R
import com.aqoonle.smsgateway.data.GatewayPrefs

class ThemePalette(
    val isDark: Boolean,
    val bgPrimary: Int,
    val ambientOrb: Int,
    val cardGlass: Int,
    val dockGlass: Int,
    val glassStroke: Int,
    val inputBg: Int,
    val keySurface: Int,
    val textPrimary: Int,
    val textSecondary: Int,
    val separator: Int,
    val accent: Int,
    val accentSoft: Int,
    val success: Int,
    val successSoft: Int,
    val warning: Int,
    val warningSoft: Int,
    val danger: Int,
    val dangerSoft: Int,
) {
    companion object {
        fun resolve(context: Context, mode: String): ThemePalette {
            val dark = when (mode) {
                GatewayPrefs.THEME_DARK -> true
                GatewayPrefs.THEME_LIGHT -> false
                else -> (context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK) ==
                    Configuration.UI_MODE_NIGHT_YES
            }
            return if (dark) {
                ThemePalette(
                    isDark = true,
                    bgPrimary = 0xFF000000.toInt(),
                    ambientOrb = 0x2DFF7A45.toInt(),
                    cardGlass = 0xCC1C1C1E.toInt(),
                    dockGlass = 0xE21C1C1E.toInt(),
                    glassStroke = 0x2EFFFFFF.toInt(),
                    inputBg = 0xFF2C2C2E.toInt(),
                    keySurface = 0xB82C2C2E.toInt(),
                    textPrimary = 0xFFFFFFFF.toInt(),
                    textSecondary = 0xFF98989F.toInt(),
                    separator = 0x22FFFFFF.toInt(),
                    accent = 0xFFFF7A45.toInt(),
                    accentSoft = 0x2BFF7A45.toInt(),
                    success = 0xFF32D74B.toInt(),
                    successSoft = 0x2432D74B.toInt(),
                    warning = 0xFFFF9F0A.toInt(),
                    warningSoft = 0x24FF9F0A.toInt(),
                    danger = 0xFFFF453A.toInt(),
                    dangerSoft = 0x24FF453A.toInt(),
                )
            } else {
                ThemePalette(
                    isDark = false,
                    bgPrimary = 0xFFF2F2F7.toInt(),
                    ambientOrb = 0x26E8541E.toInt(),
                    cardGlass = 0xDBFFFFFF.toInt(),
                    dockGlass = 0xECFFFFFF.toInt(),
                    glassStroke = 0xCCFFFFFF.toInt(),
                    inputBg = 0xFFE8E8EE.toInt(),
                    keySurface = 0xEBFFFFFF.toInt(),
                    textPrimary = 0xFF111113.toInt(),
                    textSecondary = 0xFF6C6C70.toInt(),
                    separator = 0x16000000.toInt(),
                    accent = 0xFFE8541E.toInt(),
                    accentSoft = 0x1CE8541E.toInt(),
                    success = 0xFF1E9E56.toInt(),
                    successSoft = 0x1C1E9E56.toInt(),
                    warning = 0xFFD97706.toInt(),
                    warningSoft = 0x1CD97706.toInt(),
                    danger = 0xFFDC2626.toInt(),
                    dangerSoft = 0x1CDC2626.toInt(),
                )
            }
        }
    }
}

object LiquidGlass {

    fun dp(context: Context, value: Int): Int =
        (value * context.resources.displayMetrics.density).toInt()

    fun applyBackgroundBlur(view: View, enabled: Boolean) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            view.setRenderEffect(
                if (enabled) RenderEffect.createBlurEffect(28f, 28f, Shader.TileMode.CLAMP) else null
            )
        }
    }

    fun glassCardBackground(context: Context, palette: ThemePalette, radiusDp: Int = 22): Drawable {
        return GradientDrawable().apply {
            cornerRadius = dp(context, radiusDp).toFloat()
            setColor(palette.cardGlass)
            setStroke(1, palette.glassStroke)
        }
    }

    fun heroGlassBackground(context: Context, palette: ThemePalette): Drawable {
        val tintTop = if (palette.isDark) 0xD9241B17.toInt() else 0xF2FFF9F6.toInt()
        val tintBot = palette.cardGlass
        return GradientDrawable(
            GradientDrawable.Orientation.TL_BR,
            intArrayOf(tintTop, tintBot),
        ).apply {
            cornerRadius = dp(context, 24).toFloat()
            setStroke(2, palette.glassStroke)
        }
    }

    fun dockBackground(context: Context, palette: ThemePalette): Drawable {
        return GradientDrawable().apply {
            cornerRadius = dp(context, 28).toFloat()
            setColor(palette.dockGlass)
            setStroke(1, palette.glassStroke)
        }
    }

    fun pillDrawable(context: Context, bgColor: Int, strokeColor: Int = Color.TRANSPARENT): Drawable {
        return GradientDrawable().apply {
            cornerRadius = dp(context, 100).toFloat()
            setColor(bgColor)
            if (strokeColor != Color.TRANSPARENT) {
                setStroke(1, strokeColor)
            }
        }
    }

    fun makeGlassCard(
        context: Context,
        palette: ThemePalette,
        paddingH: Int = 16,
        paddingV: Int = 14,
        bottomMarginDp: Int = 12,
    ): LinearLayout = LinearLayout(context).apply {
        orientation = LinearLayout.VERTICAL
        background = glassCardBackground(context, palette)
        setPadding(dp(context, paddingH), dp(context, paddingV), dp(context, paddingH), dp(context, paddingV))
        layoutParams = LinearLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT,
            ViewGroup.LayoutParams.WRAP_CONTENT,
        ).apply {
            bottomMargin = dp(context, bottomMarginDp)
        }
        elevation = dp(context, 1).toFloat()
    }

    fun makeSectionHeader(context: Context, palette: ThemePalette, title: String): TextView =
        TextView(context).apply {
            text = title
            textSize = 11f
            typeface = Typeface.DEFAULT_BOLD
            letterSpacing = 0.06f
            setTextColor(palette.textSecondary)
            setPadding(dp(context, 6), dp(context, 10), dp(context, 6), dp(context, 8))
        }

    fun makeSeparator(context: Context, palette: ThemePalette, startMarginDp: Int = 0): View =
        View(context).apply {
            layoutParams = LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 1).apply {
                marginStart = dp(context, startMarginDp)
            }
            setBackgroundColor(palette.separator)
        }

    fun makeTactileButton(
        context: Context,
        palette: ThemePalette,
        label: String,
        filled: Boolean = true,
        bgColorOverride: Int? = null,
        textColorOverride: Int? = null,
        heightDp: Int = 46,
        onClick: () -> Unit,
    ): Button = Button(context).apply {
        text = label
        isAllCaps = false
        textSize = 15f
        typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
        stateListAnimator = null
        val bg = bgColorOverride ?: if (filled) palette.accent else palette.accentSoft
        val fg = textColorOverride ?: if (filled) Color.WHITE else palette.accent
        setTextColor(fg)
        background = GradientDrawable().apply {
            cornerRadius = dp(context, 14).toFloat()
            setColor(bg)
        }
        layoutParams = LinearLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT,
            dp(context, heightDp),
        )
        attachPressScale(this)
        setOnClickListener {
            it.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
            onClick()
        }
    }

    fun makeInput(
        context: Context,
        palette: ThemePalette,
        hintText: String,
        inputType: Int,
    ): EditText = EditText(context).apply {
        hint = hintText
        this.inputType = inputType
        textSize = 15f
        setTextColor(palette.textPrimary)
        setHintTextColor(palette.textSecondary)
        setPadding(dp(context, 14), dp(context, 11), dp(context, 14), dp(context, 11))
        minimumHeight = dp(context, 46)
        background = GradientDrawable().apply {
            cornerRadius = dp(context, 13).toFloat()
            setColor(palette.inputBg)
        }
    }

    fun makeBadge(
        context: Context,
        textLabel: String,
        textColor: Int,
        bgColor: Int,
    ): TextView = TextView(context).apply {
        text = textLabel
        textSize = 11f
        typeface = Typeface.DEFAULT_BOLD
        setTextColor(textColor)
        gravity = Gravity.CENTER
        setPadding(dp(context, 10), dp(context, 5), dp(context, 10), dp(context, 5))
        background = pillDrawable(context, bgColor)
    }

    fun attachPressScale(view: View) {
        view.setOnTouchListener { v, event ->
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN ->
                    v.animate().scaleX(0.96f).scaleY(0.96f).setDuration(90).start()
                MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL ->
                    v.animate().scaleX(1f).scaleY(1f).setDuration(140).start()
            }
            false
        }
    }

    @Suppress("unused")
    private fun unusedPaletteCheck(context: Context): Int =
        ContextCompat.getColor(context, R.color.accent)
}
