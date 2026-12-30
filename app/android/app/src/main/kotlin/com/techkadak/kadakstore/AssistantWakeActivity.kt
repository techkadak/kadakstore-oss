package com.techkadak.kadakstore

import android.app.Activity
import android.content.Intent
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.hardware.camera2.CameraManager
import android.media.AudioManager
import android.os.BatteryManager
import android.os.Bundle
import android.provider.AlarmClock
import android.view.Gravity
import android.view.ViewGroup
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import java.util.Calendar

/**
 * Transparent wake screen — peeche wali app dikhti hai, neeche glass
 * panel bouncy aata hai, khud sunna shuru karta hai. Fix commands
 * yahin chalte hain; catalog/API wale sawal app ke Assistant section
 * mein jaate hain ("Assistant kholo" button).
 */
class AssistantWakeActivity : Activity() {
    private lateinit var voice: AssistantVoiceEngine
    private lateinit var status: TextView
    private lateinit var panel: LinearLayout

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        voice = AssistantVoiceEngine(applicationContext)
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.BOTTOM
            setBackgroundColor(Color.TRANSPARENT)
            setOnClickListener { finish() }
        }
        panel = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            val pad = dp(20)
            setPadding(pad, pad, pad, pad)
            background = GradientDrawable().apply {
                cornerRadius = dp(28).toFloat()
                setColor(Color.argb(215, 16, 22, 44))
                setStroke(dp(1), Color.argb(120, 125, 211, 252))
            }
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT
            ).apply { setMargins(dp(14), 0, dp(14), dp(18)) }
            setOnClickListener { }
        }
        val face = MeekuFaceView(this).apply {
            layoutParams = LinearLayout.LayoutParams(dp(150), dp(150))
        }
        status = TextView(this).apply {
            text = "Sun rahi hoon... bolo Aaku"
            setTextColor(Color.WHITE)
            textSize = 17f
            gravity = Gravity.CENTER
        }
        val row = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
        }
        val micBtn = Button(this).apply {
            text = "🎙️ Phir bolo"
            setOnClickListener { listen() }
        }
        val openBtn = Button(this).apply {
            text = "Assistant kholo"
            setOnClickListener {
                startActivity(
                    Intent(this@AssistantWakeActivity, MainActivity::class.java)
                        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                )
                finish()
            }
        }
        val closeBtn = Button(this).apply {
            text = "Band karo"
            setOnClickListener { finish() }
        }
        row.addView(micBtn); row.addView(openBtn); row.addView(closeBtn)
        panel.addView(face); panel.addView(status); panel.addView(row)
        root.addView(panel)
        setContentView(root)

        // Bouncy entry — neeche se overshoot ke saath.
        panel.translationY = dp(320).toFloat()
        panel.animate().translationY(0f).setDuration(550)
            .setInterpolator(android.view.animation.OvershootInterpolator(1.4f))
            .start()

        voice.listener = object : AssistantVoiceEngine.Listener {
            override fun onListeningStarted() { runOnUiThread { status.text = "Sun rahi hoon... bolo Aaku" } }
            override fun onPartial(text: String) { runOnUiThread { status.text = text } }
            override fun onResult(text: String) { runOnUiThread { handle(text) } }
            override fun onError(message: String) { runOnUiThread { status.text = message } }
            override fun onSpeakingStarted() {}
            override fun onSpeakingDone() {}
        }
        listen()
    }

    private fun dp(v: Int) = (v * resources.displayMetrics.density).toInt()

    private fun listen() = voice.startListening()

    private fun say(text: String) {
        status.text = text
        voice.speak(text)
    }

    private fun handle(raw: String) {
        val t = raw.lowercase()
        when {
            t.contains("upi") || t.contains("payment") ->
                say("Payment main khud kabhi nahi karungi Aaku, ye suraksha ka rule hai.")
            t.contains("torch") || t.contains("flashlight") -> {
                val on = !(t.contains("band") || t.contains("off"))
                say(if (setTorch(on)) {
                    if (on) "Torch jala di Aaku!" else "Torch band kar di Aaku."
                } else "Torch nahi jali Aaku, camera permission check karo.")
            }
            t.contains("alarm") -> {
                val hour = Regex("""(\d{1,2})\s*baje""").find(t)?.groupValues?.get(1)?.toIntOrNull()
                if (hour == null) say("Kitne baje ka alarm lagau Aaku?")
                else {
                    startActivity(Intent(AlarmClock.ACTION_SET_ALARM).apply {
                        putExtra(AlarmClock.EXTRA_HOUR, hour % 24)
                        putExtra(AlarmClock.EXTRA_MINUTES, 0)
                        putExtra(AlarmClock.EXTRA_MESSAGE, "MEEKU alarm")
                    })
                    say("$hour baje ka alarm laga rahi hoon Aaku.")
                }
            }
            t.contains("battery") -> {
                val bm = getSystemService(BatteryManager::class.java)
                val level = bm.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)
                say(if (level in 0..100) "Battery $level percent hai Aaku." else "Battery pata nahi chali Aaku.")
            }
            t.contains("volume") || t.contains("awaaz") -> {
                val up = t.contains("badhao") || t.contains("up")
                val am = getSystemService(AudioManager::class.java)
                am.adjustStreamVolume(
                    AudioManager.STREAM_MUSIC,
                    if (up) AudioManager.ADJUST_RAISE else AudioManager.ADJUST_LOWER,
                    AudioManager.FLAG_SHOW_UI
                )
                say(if (up) "Awaaz badha di Aaku." else "Awaaz kam kar di Aaku.")
            }
            t.contains("back") || t.contains("peeche") -> {
                val ok = AssistantAccessibilityService.instance?.goBack() == true
                say(if (ok) "Peeche chali gayi Aaku." else "Phone control ON nahi hai Aaku, Assistant section mein Accessibility ON karo.")
                if (ok) finish()
            }
            t.contains("home") -> {
                val ok = AssistantAccessibilityService.instance?.goHome() == true
                say(if (ok) "Home par aa gaye Aaku." else "Phone control ON nahi hai Aaku.")
                if (ok) finish()
            }
            t.contains("time") || t.contains("kitne baje") -> {
                val c = Calendar.getInstance()
                say("Abhi ${c.get(Calendar.HOUR)}:${"%02d".format(c.get(Calendar.MINUTE))} baje hain Aaku.")
            }
            else -> say("Ye wala kaam app ke Assistant section mein hoga Aaku — neeche Assistant kholo dabao, wahan catalog se app bhi download kar dungi.")
        }
    }

    private fun setTorch(on: Boolean): Boolean = try {
        val cm = getSystemService(CameraManager::class.java)
        val id = cm.cameraIdList.firstOrNull() ?: return false
        cm.setTorchMode(id, on); true
    } catch (_: Exception) { false }

    override fun onDestroy() {
        voice.destroy()
        super.onDestroy()
    }
}
