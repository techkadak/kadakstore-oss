package com.techkadak.kadakstore

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.media.AudioManager
import android.media.ToneGenerator
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.service.voice.VoiceInteractionSession
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.view.Gravity
import android.view.View
import android.widget.Button
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import androidx.core.content.ContextCompat

class RiddhiVoiceInteractionSession(context: Context) : VoiceInteractionSession(context) {

    private val mainHandler = Handler(Looper.getMainLooper())
    private var speechRecognizer: SpeechRecognizer? = null
    private var floatingView: RiddhiFloatingCanvasView? = null
    private var statusLabel: TextView? = null
    private var transcriptLabel: TextView? = null
    private var cardContainer: LinearLayout? = null

    override fun onCreateContentView(): View {
        val prefs = context.getSharedPreferences("riddhi_overlay_prefs", Context.MODE_PRIVATE)
        val variant = prefs.getInt("variantIndex", 0)

        val root = FrameLayout(context).apply {
            setPadding(36, 36, 36, 48)
        }

        val card = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(40, 36, 40, 32)
            background = GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM,
                intArrayOf(Color.parseColor("#EE160F2E"), Color.parseColor("#F20C1022"))
            ).apply {
                cornerRadius = 64f
                setStroke(3, Color.parseColor("#88A77BFF"))
            }
            scaleX = 0.85f
            scaleY = 0.85f
            alpha = 0f
        }
        cardContainer = card

        val orb = RiddhiFloatingCanvasView(context).apply {
            variantIndex = variant
            stateName = "listening"
            glowIntensity = prefs.getFloat("glowIntensity", 0.9f)
            animSpeed = prefs.getFloat("animSpeed", 1.0f)
        }
        floatingView = orb
        card.addView(orb, LinearLayout.LayoutParams(220, 220))

        val title = TextView(context).apply {
            text = "Riddhi AI • Assistant"
            setTextColor(Color.parseColor("#B983FF"))
            textSize = 13f
            gravity = Gravity.CENTER
        }
        statusLabel = title
        card.addView(title, LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT,
            LinearLayout.LayoutParams.WRAP_CONTENT
        ).apply { topMargin = 8 })

        val transcript = TextView(context).apply {
            text = "Go ahead, I'm listening..."
            setTextColor(Color.WHITE)
            textSize = 17f
            gravity = Gravity.CENTER
            setPadding(8, 14, 8, 24)
        }
        transcriptLabel = transcript
        card.addView(transcript, LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT,
            LinearLayout.LayoutParams.WRAP_CONTENT
        ))

        val btnRow = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
        }

        val listenBtn = Button(context).apply {
            text = "Listen"
            setTextColor(Color.WHITE)
            background = GradientDrawable().apply {
                cornerRadius = 999f
                setColor(Color.parseColor("#6D4EFF"))
            }
            setOnClickListener { startSystemAssistListening() }
        }

        val openAppBtn = Button(context).apply {
            text = "Open Full UI"
            setTextColor(Color.WHITE)
            background = GradientDrawable().apply {
                cornerRadius = 999f
                setColor(Color.parseColor("#2A214A"))
            }
            setOnClickListener {
                forwardToRiddhiApp(prompt = null)
            }
        }

        val closeBtn = Button(context).apply {
            text = "Close"
            setTextColor(Color.parseColor("#CCCCCC"))
            setBackgroundColor(Color.TRANSPARENT)
            setOnClickListener { finish() }
        }

        val lp = LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.WRAP_CONTENT,
            LinearLayout.LayoutParams.WRAP_CONTENT
        ).apply { setMargins(10, 0, 10, 0) }
        btnRow.addView(listenBtn, lp)
        btnRow.addView(openAppBtn, lp)
        btnRow.addView(closeBtn, lp)
        card.addView(btnRow)

        val cardLp = FrameLayout.LayoutParams(
            FrameLayout.LayoutParams.MATCH_PARENT,
            FrameLayout.LayoutParams.WRAP_CONTENT,
            Gravity.BOTTOM or Gravity.CENTER_HORIZONTAL
        )
        root.addView(card, cardLp)
        return root
    }

    override fun onShow(args: Bundle?, showFlags: Int) {
        super.onShow(args, showFlags)
        // Sync current animation style cleanly
        val prefs = context.getSharedPreferences("riddhi_overlay_prefs", Context.MODE_PRIVATE)
        floatingView?.variantIndex = prefs.getInt("variantIndex", 0)
        floatingView?.glowIntensity = prefs.getFloat("glowIntensity", 0.9f)
        floatingView?.animSpeed = prefs.getFloat("animSpeed", 1.0f)

        // Smooth expansion entrance from bottom pill
        cardContainer?.animate()
            ?.scaleX(1f)
            ?.scaleY(1f)
            ?.alpha(1f)
            ?.setDuration(240L)
            ?.start()

        if (prefs.getBoolean("activationSound", true)) {
            playActivationChime()
        }
        startSystemAssistListening()
    }

    override fun onHide() {
        releaseRecognizer()
        super.onHide()
    }

    override fun onDestroy() {
        releaseRecognizer()
        super.onDestroy()
    }

    private fun startSystemAssistListening() {
        val micGranted = ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.RECORD_AUDIO
        ) == PackageManager.PERMISSION_GRANTED
        if (!micGranted) {
            floatingView?.stateName = "error"
            transcriptLabel?.text = "Microphone permission needed. Tap 'Open Full UI' to grant."
            return
        }
        if (!SpeechRecognizer.isRecognitionAvailable(context)) {
            floatingView?.stateName = "error"
            transcriptLabel?.text = "Speech recognizer unavailable on device. Opening Riddhi chat..."
            return
        }

        mainHandler.post {
            try {
                speechRecognizer?.cancel()
                speechRecognizer?.destroy()
                speechRecognizer = SpeechRecognizer.createSpeechRecognizer(context).apply {
                    setRecognitionListener(object : RecognitionListener {
                        override fun onReadyForSpeech(params: Bundle?) {
                            floatingView?.stateName = "listening"
                            statusLabel?.text = "Riddhi AI • Listening..."
                        }

                        override fun onBeginningOfSpeech() {}

                        override fun onRmsChanged(rmsdB: Float) {
                            floatingView?.audioLevel = ((rmsdB + 2f) / 12f).coerceIn(0f, 1f)
                        }

                        override fun onBufferReceived(buffer: ByteArray?) {}

                        override fun onEndOfSpeech() {
                            floatingView?.stateName = "thinking"
                            floatingView?.audioLevel = 0f
                            statusLabel?.text = "Riddhi AI • Understanding..."
                        }

                        override fun onError(error: Int) {
                            floatingView?.stateName = "idle"
                            floatingView?.audioLevel = 0f
                            statusLabel?.text = "Riddhi AI • Tap Listen"
                            transcriptLabel?.text = "Didn't catch that. Tap Listen or Open Full UI."
                        }

                        override fun onResults(results: Bundle?) {
                            val text = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)?.firstOrNull()?.trim() ?: ""
                            floatingView?.audioLevel = 0f
                            if (text.isNotEmpty()) {
                                transcriptLabel?.text = "\"$text\""
                                statusLabel?.text = "Riddhi AI • Handing to Assistant..."
                                forwardToRiddhiApp(prompt = text)
                            } else {
                                transcriptLabel?.text = "Tap Listen to speak."
                            }
                        }

                        override fun onPartialResults(partialResults: Bundle?) {
                            val partial = partialResults?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)?.firstOrNull()
                            if (!partial.isNullOrBlank()) {
                                transcriptLabel?.text = partial
                            }
                        }

                        override fun onEvent(eventType: Int, params: Bundle?) {}
                    })
                }
                val i = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                    putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                    putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
                    putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 2)
                }
                speechRecognizer?.startListening(i)
            } catch (_: Throwable) {
                transcriptLabel?.text = "Tap 'Open Full UI' to start voice session."
            }
        }
    }

    private fun forwardToRiddhiApp(prompt: String?) {
        releaseRecognizer()
        val uriBuilder = Uri.parse("kadakstore://riddhi").buildUpon()
            .appendQueryParameter("section", "voice")
        if (!prompt.isNullOrBlank()) {
            uriBuilder.appendQueryParameter("prompt", prompt)
        }
        val intent = Intent(Intent.ACTION_VIEW, uriBuilder.build()).apply {
            setPackage(context.packageName)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        context.startActivity(intent)
        finish()
    }

    private fun releaseRecognizer() {
        mainHandler.post {
            try {
                speechRecognizer?.cancel()
                speechRecognizer?.destroy()
            } catch (_: Throwable) {
            }
            speechRecognizer = null
        }
    }

    private fun playActivationChime() {
        try {
            val tg = ToneGenerator(AudioManager.STREAM_NOTIFICATION, 55)
            tg.startTone(ToneGenerator.TONE_PROP_BEEP, 90)
            mainHandler.postDelayed({
                try {
                    tg.release()
                } catch (_: Throwable) {
                }
            }, 180)
        } catch (_: Throwable) {
        }
    }
}
