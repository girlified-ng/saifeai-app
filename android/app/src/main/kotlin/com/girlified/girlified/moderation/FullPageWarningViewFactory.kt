package com.girlified.girlified.moderation

import android.content.Context
import android.content.res.ColorStateList
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.RippleDrawable
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView

/** Builds the full-screen SaifeAI warning block shown when harmful text is detected. */
object FullPageWarningViewFactory {
    const val WARNING_TITLE = "Harmful Content Detected"
    const val WARNING_BODY =
        "SaifeAI found language that may involve bullying or harassment on this screen. " +
            "For your safety, we have paused this view. You can continue scrolling carefully " +
            "or exit the app."
    const val CONTINUE_LABEL = "Continue"
    const val EXIT_APP_LABEL = "Exit App"

    private val colorPurple = Color.parseColor("#FF8B5CF6")
    private val colorPurpleDark = Color.parseColor("#FF6D28D9")
    private val colorRed = Color.parseColor("#FFEF4444")
    private val colorRedDark = Color.parseColor("#FFDC2626")
    private val colorGlassCard = Color.parseColor("#F21A1625")
    private val colorGlassBorder = Color.parseColor("#40FFFFFF")
    private val colorTextMuted = Color.parseColor("#CCFFFFFF")
    private val colorScrim = Color.parseColor("#590A0612")

    fun createOverlayView(
        context: Context,
        matchedKeyword: String,
        onContinue: () -> Unit,
        onExitApp: () -> Unit,
    ): View {
        val screen = context.resources.displayMetrics
        val root = FrameLayout(context).apply {
            setBackgroundColor(colorScrim)
            layoutParams = FrameLayout.LayoutParams(screen.widthPixels, screen.heightPixels)
        }

        val card = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            background = glassCardDrawable(context, radiusDp = 28)
            elevation = dp(context, 24).toFloat()
            setPadding(dp(context, 28), dp(context, 32), dp(context, 28), dp(context, 28))
            val cardWidth = (screen.widthPixels * 0.88f).toInt()
            layoutParams = FrameLayout.LayoutParams(
                cardWidth,
                FrameLayout.LayoutParams.WRAP_CONTENT,
                Gravity.CENTER,
            )
        }

        val iconBadge = FrameLayout(context).apply {
            background = circleDrawable(
                context = context,
                colors = intArrayOf(colorRed, colorRedDark),
                sizeDp = 72,
            )
            layoutParams = LinearLayout.LayoutParams(dp(context, 72), dp(context, 72)).apply {
                gravity = Gravity.CENTER_HORIZONTAL
            }
        }

        val warningIcon = TextView(context).apply {
            text = "!"
            gravity = Gravity.CENTER
            setTextColor(Color.WHITE)
            textSize = 32f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT,
            )
        }
        iconBadge.addView(warningIcon)

        val title = TextView(context).apply {
            text = WARNING_TITLE
            setTextColor(Color.WHITE)
            textSize = 22f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            gravity = Gravity.CENTER
            letterSpacing = -0.02f
            setPadding(0, dp(context, 24), 0, dp(context, 8))
        }

        val body = TextView(context).apply {
            text = WARNING_BODY
            setTextColor(colorTextMuted)
            textSize = 15f
            gravity = Gravity.CENTER
            setLineSpacing(0f, 1.4f)
            setPadding(0, 0, 0, dp(context, 16))
        }

        card.addView(iconBadge)
        card.addView(title)
        card.addView(body)

        if (matchedKeyword.isNotEmpty()) {
            val keywordChip = TextView(context).apply {
                text = "Matched: $matchedKeyword"
                setTextColor(Color.parseColor("#FFFFE4E6"))
                textSize = 13f
                typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
                gravity = Gravity.CENTER
                background = pillDrawable(context, Color.parseColor("#33EF4444"), Color.parseColor("#66EF4444"))
                setPadding(dp(context, 14), dp(context, 8), dp(context, 14), dp(context, 8))
                val lp = LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.WRAP_CONTENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT,
                )
                lp.gravity = Gravity.CENTER_HORIZONTAL
                lp.bottomMargin = dp(context, 20)
                layoutParams = lp
            }
            card.addView(keywordChip)
        }

        val continueButton = actionButton(
            context = context,
            label = CONTINUE_LABEL,
            filled = true,
            onClick = onContinue,
        )
        val exitButton = actionButton(
            context = context,
            label = EXIT_APP_LABEL,
            filled = false,
            onClick = onExitApp,
        )

        val exitLp = exitButton.layoutParams as LinearLayout.LayoutParams
        exitLp.topMargin = dp(context, 12)
        exitButton.layoutParams = exitLp

        card.addView(continueButton)
        card.addView(exitButton)
        root.addView(card)

        return root
    }

    private fun actionButton(
        context: Context,
        label: String,
        filled: Boolean,
        onClick: () -> Unit,
    ): TextView {
        val radius = dp(context, 16).toFloat()
        val shapeBackground = if (filled) {
            gradientDrawable(
                colors = intArrayOf(colorPurple, colorPurpleDark),
                radius = radius,
            )
        } else {
            GradientDrawable().apply {
                setColor(Color.parseColor("#1AFFFFFF"))
                cornerRadius = radius
                setStroke(dp(context, 1), Color.parseColor("#668B5CF6"))
            }
        }

        return TextView(context).apply {
            text = label
            setTextColor(if (filled) Color.WHITE else colorPurple)
            textSize = 16f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            gravity = Gravity.CENTER
            setBackground(
                RippleDrawable(
                    ColorStateList.valueOf(Color.parseColor(if (filled) "#33FFFFFF" else "#228B5CF6")),
                    shapeBackground,
                    null,
                ),
            )
            setPadding(dp(context, 24), dp(context, 16), dp(context, 24), dp(context, 16))
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            )
            isClickable = true
            isFocusable = true
            setOnClickListener { onClick() }
        }
    }

    private fun glassCardDrawable(context: Context, radiusDp: Int): GradientDrawable {
        return GradientDrawable().apply {
            setColor(colorGlassCard)
            cornerRadius = dp(context, radiusDp).toFloat()
            setStroke(dp(context, 1), colorGlassBorder)
        }
    }

    private fun pillDrawable(context: Context, fill: Int, stroke: Int): GradientDrawable {
        return GradientDrawable().apply {
            setColor(fill)
            cornerRadius = dp(context, 100).toFloat()
            setStroke(dp(context, 1), stroke)
        }
    }

    private fun circleDrawable(context: Context, colors: IntArray, sizeDp: Int): GradientDrawable {
        return GradientDrawable(GradientDrawable.Orientation.TL_BR, colors).apply {
            shape = GradientDrawable.OVAL
            val px = dp(context, sizeDp)
            setSize(px, px)
        }
    }

    private fun gradientDrawable(colors: IntArray, radius: Float): GradientDrawable {
        return GradientDrawable(GradientDrawable.Orientation.LEFT_RIGHT, colors).apply {
            cornerRadius = radius
        }
    }

    private fun dp(context: Context, value: Int): Int {
        return TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            value.toFloat(),
            context.resources.displayMetrics,
        ).toInt()
    }
}
