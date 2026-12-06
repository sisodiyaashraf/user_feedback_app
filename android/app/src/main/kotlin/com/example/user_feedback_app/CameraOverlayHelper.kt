package com.example.user_feedback_app

import android.content.Context
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.view.Gravity
import android.view.View
import android.widget.Button
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import androidx.camera.view.PreviewView

class CameraOverlayViews(
    val root: FrameLayout,
    val previewView: PreviewView,
    val capturedImageView: ImageView,
    val closeBtn: Button,
    val flashBtn: Button,
    val switchBtn: Button,
    val shutterBtn: View,
    val captureBar: LinearLayout,
    val confirmBar: LinearLayout,
    val retakeBtn: Button,
    val usePhotoBtn: Button
)

object CameraOverlayBuilder {
    fun build(
        context: Context,
        onClose: () -> Unit,
        onFlash: () -> Unit,
        onSwitch: () -> Unit,
        onShutter: () -> Unit,
        onRetake: () -> Unit,
        onUsePhoto: () -> Unit
    ): CameraOverlayViews {
        val density = context.resources.displayMetrics.density
        fun dp(v: Int) = (v * density).toInt()

        val root = FrameLayout(context).apply { setBackgroundColor(Color.BLACK) }
        val previewView = PreviewView(context).apply {
            implementationMode = PreviewView.ImplementationMode.COMPATIBLE
            scaleType = PreviewView.ScaleType.FIT_CENTER
        }
        val capturedView = ImageView(context).apply {
            setBackgroundColor(Color.BLACK)
            scaleType = ImageView.ScaleType.FIT_CENTER
            visibility = View.GONE
        }
        root.addView(previewView, FrameLayout.LayoutParams(-1, -1))
        root.addView(capturedView, FrameLayout.LayoutParams(-1, -1))

        val closeBtn = pillButton(context, "Cancel") { onClose() }
        val flashBtn = pillButton(context, "Flash: Auto") { onFlash() }
        val switchBtn = pillButton(context, "Flip") { onSwitch() }

        val topBar = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(16), dp(42), dp(16), dp(12))
            setBackgroundColor(0x66000000)
            addView(closeBtn)
            addView(View(context), LinearLayout.LayoutParams(0, 1, 1f))
            addView(flashBtn)
            addView(View(context), LinearLayout.LayoutParams(dp(8), 1))
            addView(switchBtn)
        }
        root.addView(topBar, FrameLayout.LayoutParams(-1, -2, Gravity.TOP))

        val shutterBtn = View(context).apply {
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(Color.WHITE)
                setStroke(dp(5), 0x88CCCCCC.toInt())
            }
            contentDescription = "Take photo"
            setOnClickListener { onShutter() }
        }
        val captureBar = LinearLayout(context).apply {
            gravity = Gravity.CENTER
            setPadding(dp(24), dp(20), dp(24), dp(44))
            setBackgroundColor(0x66000000)
            addView(shutterBtn, LinearLayout.LayoutParams(dp(74), dp(74)))
        }
        root.addView(captureBar, FrameLayout.LayoutParams(-1, -2, Gravity.BOTTOM))

        val retakeBtn = pillButton(context, "Retake") { onRetake() }
        val usePhotoBtn = pillButton(context, "Use Photo", bg = 0xFF4F46E5.toInt()) { onUsePhoto() }
        val confirmBar = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
            visibility = View.GONE
            setPadding(dp(24), dp(20), dp(24), dp(44))
            setBackgroundColor(0xAA000000.toInt())
            addView(retakeBtn, LinearLayout.LayoutParams(0, dp(48), 1f))
            addView(View(context), LinearLayout.LayoutParams(dp(16), 1))
            addView(usePhotoBtn, LinearLayout.LayoutParams(0, dp(48), 1f))
        }
        root.addView(confirmBar, FrameLayout.LayoutParams(-1, -2, Gravity.BOTTOM))

        return CameraOverlayViews(
            root, previewView, capturedView, closeBtn, flashBtn, switchBtn,
            shutterBtn, captureBar, confirmBar, retakeBtn, usePhotoBtn
        )
    }

    private fun pillButton(
        context: Context,
        label: String,
        bg: Int = 0x99222222.toInt(),
        onClick: () -> Unit
    ): Button = Button(context).apply {
        val d = context.resources.displayMetrics.density
        text = label
        isAllCaps = false
        setTextColor(Color.WHITE)
        textSize = 14f
        typeface = Typeface.DEFAULT_BOLD
        setPadding((14 * d).toInt(), (8 * d).toInt(), (14 * d).toInt(), (8 * d).toInt())
        background = GradientDrawable().apply {
            cornerRadius = 24f * d
            setColor(bg)
        }
        setOnClickListener { onClick() }
    }
}
