package com.techkadak.kadakstore

import android.animation.ValueAnimator
import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.view.View
import android.view.animation.AccelerateDecelerateInterpolator
import kotlin.math.sin

/** Cute robot face — safed helmet, neeli LED screen, chamakti aankhein.
 *  Floating bubble aur wake screen dono mein yahi chehra dikhta hai. */
class MeekuFaceView(context: Context) : View(context) {
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private var bounce = 0f
    private var blink = 1f
    private val animator = ValueAnimator.ofFloat(0f, 1f).apply {
        duration = 2400
        repeatCount = ValueAnimator.INFINITE
        interpolator = AccelerateDecelerateInterpolator()
        addUpdateListener {
            val t = it.animatedValue as Float
            bounce = sin(t * Math.PI * 2).toFloat()
            // Har cycle ke aakhir mein palak jhapke.
            blink = if (t > 0.92f) 0.12f else 1f
            invalidate()
        }
    }

    override fun onAttachedToWindow() { super.onAttachedToWindow(); animator.start() }
    override fun onDetachedFromWindow() { animator.cancel(); super.onDetachedFromWindow() }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        val w = width.toFloat(); val h = height.toFloat()
        val cx = w / 2f
        val cy = h / 2f + bounce * h * 0.03f
        val r = minOf(w, h) * 0.46f
        // Glow
        paint.style = Paint.Style.FILL
        paint.color = Color.argb(70, 64, 196, 255)
        canvas.drawCircle(cx, cy, r * 1.08f, paint)
        // Helmet (safed gol shell)
        paint.color = Color.rgb(245, 248, 255)
        canvas.drawCircle(cx, cy, r, paint)
        // Ear pods
        paint.color = Color.rgb(45, 212, 191)
        canvas.drawCircle(cx - r * 0.98f, cy, r * 0.20f, paint)
        canvas.drawCircle(cx + r * 0.98f, cy, r * 0.20f, paint)
        // LED screen (gehri neeli)
        paint.color = Color.rgb(10, 18, 48)
        val screen = RectF(cx - r * 0.72f, cy - r * 0.58f, cx + r * 0.72f, cy + r * 0.58f)
        canvas.drawRoundRect(screen, r * 0.42f, r * 0.42f, paint)
        // Aankhein — chamakti neeli, palak ke saath
        paint.color = Color.rgb(125, 211, 252)
        val eyeW = r * 0.20f
        val eyeH = r * 0.30f * blink
        val eyeY = cy - r * 0.08f
        canvas.drawRoundRect(
            RectF(cx - r * 0.42f - eyeW / 2, eyeY - eyeH / 2, cx - r * 0.42f + eyeW / 2, eyeY + eyeH / 2),
            eyeW / 2, eyeW / 2, paint
        )
        canvas.drawRoundRect(
            RectF(cx + r * 0.42f - eyeW / 2, eyeY - eyeH / 2, cx + r * 0.42f + eyeW / 2, eyeY + eyeH / 2),
            eyeW / 2, eyeW / 2, paint
        )
        // Munh — chhoti si muskurahat
        paint.style = Paint.Style.STROKE
        paint.strokeWidth = r * 0.07f
        paint.strokeCap = Paint.Cap.ROUND
        canvas.drawArc(
            RectF(cx - r * 0.22f, cy + r * 0.05f, cx + r * 0.22f, cy + r * 0.42f),
            20f, 140f, false, paint
        )
        // Upar teal nishaan
        paint.style = Paint.Style.FILL
        paint.color = Color.rgb(45, 212, 191)
        canvas.drawCircle(cx, cy - r * 0.82f, r * 0.09f, paint)
    }
}
