package com.techkadak.kadakstore

import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RadialGradient
import android.graphics.RectF
import android.graphics.Shader
import android.view.View
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.sin

class RiddhiFloatingCanvasView(context: Context) : View(context) {

    var variantIndex: Int = 0
        set(value) {
            field = value.coerceIn(0, 9)
            invalidate()
        }

    var stateName: String = "idle"
        set(value) {
            field = value
            invalidate()
        }

    var audioLevel: Float = 0f
        set(value) {
            field = value.coerceIn(0f, 1f)
        }

    var glowIntensity: Float = 0.85f
    var animSpeed: Float = 1.0f

    private var phase: Float = 0f
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val strokePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeCap = Paint.Cap.ROUND
    }

    private val ticker = object : Runnable {
        override fun run() {
            if (!isAttachedToWindow) return
            val activeBoost = if (stateName == "listening" || stateName == "speaking") 1.5f else 0.7f
            phase = (phase + 0.024f * animSpeed * activeBoost) % 1f
            invalidate()
            postDelayed(this, if (stateName == "idle") 34L else 20L)
        }
    }

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        removeCallbacks(ticker)
        post(ticker)
    }

    override fun onDetachedFromWindow() {
        removeCallbacks(ticker)
        super.onDetachedFromWindow()
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        val cx = width * 0.5f
        val cy = height * 0.5f
        val r = min(width, height) * 0.36f
        if (r <= 1f) return

        val tau = phase * 2f * PI.toFloat()
        val energy = (0.18f + audioLevel * 0.82f).coerceIn(0.18f, 1f)

        val (primaryCol, secondaryCol) = when (variantIndex) {
            0 -> Pair(Color.parseColor("#00E5FF"), Color.parseColor("#2979FF")) // Floating Neon Orb
            1 -> Pair(Color.parseColor("#00F5D4"), Color.parseColor("#5C9DFF")) // JARVIS Holographic Circle
            2 -> Pair(Color.parseColor("#7D5FFF"), Color.parseColor("#EC59B8")) // Liquid Glass Pill
            3 -> Pair(Color.parseColor("#A77BFF"), Color.parseColor("#42E8FF")) // 3D Robotic Face
            4 -> Pair(Color.parseColor("#FF7A45"), Color.parseColor("#28B5F4")) // Animated AI Wave
            5 -> Pair(Color.parseColor("#9D4EDD"), Color.parseColor("#3EE5FF")) // Purple Galaxy Orb
            6 -> Pair(Color.parseColor("#C8F904"), Color.parseColor("#00E5FF")) // Minimal Floating Bar
            7 -> Pair(Color.parseColor("#00F5D4"), Color.parseColor("#FF2E93")) // Futuristic Radar
            8 -> Pair(Color.parseColor("#64C8FF"), Color.parseColor("#C850FF")) // Holographic AI Ring
            else -> Pair(Color.parseColor("#42E8FF"), Color.parseColor("#FF59B2")) // Expressive Robot Head
        }

        // Outer ambient halo
        val haloAlpha = (95 * glowIntensity * energy).toInt().coerceIn(20, 210)
        paint.shader = RadialGradient(
            cx,
            cy,
            r * (1.35f + audioLevel * 0.25f),
            intArrayOf(
                Color.argb(haloAlpha, Color.red(primaryCol), Color.green(primaryCol), Color.blue(primaryCol)),
                Color.TRANSPARENT
            ),
            null,
            Shader.TileMode.CLAMP
        )
        canvas.drawCircle(cx, cy, r * (1.35f + audioLevel * 0.25f), paint)
        paint.shader = null

        when (variantIndex) {
            1, 7, 8 -> {
                // JARVIS Holographic Circle / Radar / Ring
                for (ring in 0..2) {
                    strokePaint.color = if (ring % 2 == 0) primaryCol else secondaryCol
                    strokePaint.strokeWidth = (3.4f - ring * 0.7f)
                    strokePaint.alpha = (210 - ring * 45)
                    val rr = r * (0.62f + ring * 0.22f + audioLevel * 0.08f)
                    val startAngle = (phase * 360f * (if (ring % 2 == 0) 1f else -1.4f)) + ring * 40f
                    canvas.drawArc(
                        RectF(cx - rr, cy - rr, cx + rr, cy + rr),
                        startAngle,
                        245f,
                        false,
                        strokePaint
                    )
                }
                if (variantIndex == 7) {
                    val sweep = tau
                    strokePaint.color = primaryCol
                    strokePaint.strokeWidth = 3f
                    canvas.drawLine(cx, cy, cx + cos(sweep) * r * 0.95f, cy + sin(sweep) * r * 0.95f, strokePaint)
                }
                paint.color = secondaryCol
                canvas.drawCircle(cx, cy, r * (0.28f + audioLevel * 0.10f), paint)
            }
            3, 9 -> {
                // 3D Robotic Face / Expressive Robot Head
                paint.shader = LinearGradient(
                    cx - r,
                    cy - r,
                    cx + r,
                    cy + r,
                    primaryCol,
                    secondaryCol,
                    Shader.TileMode.CLAMP
                )
                canvas.drawRoundRect(
                    RectF(cx - r * 0.95f, cy - r * 0.85f, cx + r * 0.95f, cy + r * 0.85f),
                    r * 0.44f,
                    r * 0.44f,
                    paint
                )
                paint.shader = null
                paint.color = Color.parseColor("#130C26")
                canvas.drawRoundRect(
                    RectF(cx - r * 0.72f, cy - r * 0.56f, cx + r * 0.72f, cy + r * 0.54f),
                    r * 0.30f,
                    r * 0.30f,
                    paint
                )
                paint.color = Color.WHITE
                val blink = if (phase > 0.92f) 0.2f else 1f
                val eyeH = r * 0.22f * blink
                canvas.drawRoundRect(
                    RectF(cx - r * 0.36f, cy - r * 0.14f - eyeH * 0.5f, cx - r * 0.16f, cy - r * 0.14f + eyeH * 0.5f),
                    r * 0.1f,
                    r * 0.1f,
                    paint
                )
                canvas.drawRoundRect(
                    RectF(cx + r * 0.16f, cy - r * 0.14f - eyeH * 0.5f, cx + r * 0.36f, cy - r * 0.14f + eyeH * 0.5f),
                    r * 0.1f,
                    r * 0.1f,
                    paint
                )
                val mouthH = r * (0.06f + audioLevel * 0.16f)
                canvas.drawRoundRect(
                    RectF(cx - r * 0.22f, cy + r * 0.18f - mouthH * 0.5f, cx + r * 0.22f, cy + r * 0.18f + mouthH * 0.5f),
                    r * 0.08f,
                    r * 0.08f,
                    paint
                )
            }
            4, 6 -> {
                // Animated AI Wave / Minimal Floating Bar
                paint.color = Color.parseColor("#17132D")
                canvas.drawRoundRect(
                    RectF(cx - r * 1.1f, cy - r * 0.58f, cx + r * 1.1f, cy + r * 0.58f),
                    r * 0.58f,
                    r * 0.58f,
                    paint
                )
                strokePaint.color = primaryCol
                strokePaint.strokeWidth = 3f
                canvas.drawRoundRect(
                    RectF(cx - r * 1.1f, cy - r * 0.58f, cx + r * 1.1f, cy + r * 0.58f),
                    r * 0.58f,
                    r * 0.58f,
                    strokePaint
                )
                for (b in -3..3) {
                    val bx = cx + b * r * 0.22f
                    val bh = r * (0.14f + 0.26f * energy * kotlin.math.abs(sin(tau * 2 + b * 0.8f)))
                    strokePaint.color = if (b % 2 == 0) primaryCol else secondaryCol
                    strokePaint.strokeWidth = r * 0.11f
                    canvas.drawLine(bx, cy - bh, bx, cy + bh, strokePaint)
                }
            }
            else -> {
                // Neon / Liquid Glass / Purple Galaxy Orb
                val path = Path()
                for (i in 0..48) {
                    val a = (i / 48f) * 2f * PI.toFloat()
                    val wave = sin(a * 4f + tau * 2f) * r * 0.07f * energy
                    val rad = r * 0.88f + wave
                    val px = cx + cos(a) * rad
                    val py = cy + sin(a) * rad
                    if (i == 0) path.moveTo(px, py) else path.lineTo(px, py)
                }
                path.close()
                paint.shader = RadialGradient(
                    cx - r * 0.25f,
                    cy - r * 0.25f,
                    r * 1.15f,
                    intArrayOf(Color.WHITE, primaryCol, secondaryCol),
                    floatArrayOf(0f, 0.55f, 1f),
                    Shader.TileMode.CLAMP
                )
                canvas.drawPath(path, paint)
                paint.shader = null
            }
        }
    }
}
