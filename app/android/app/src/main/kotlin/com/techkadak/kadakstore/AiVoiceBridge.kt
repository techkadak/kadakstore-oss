package com.techkadak.kadakstore

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.util.Locale
import java.util.UUID

class AiVoiceBridge(private val context: Context) : EventChannel.StreamHandler, TextToSpeech.OnInitListener {

    private val mainHandler = Handler(Looper.getMainLooper())
    private var eventSink: EventChannel.EventSink? = null

    private var speechRecognizer: SpeechRecognizer? = null
    private var isListening = false

    private var tts: TextToSpeech? = null
    private var ttsInitialized = false
    private var pendingSpeak: (() -> Unit)? = null
    private var receiverRegistered = false

    private val fgStopReceiver = object : BroadcastReceiver() {
        override fun onReceive(ctx: Context?, intent: Intent?) {
            if (intent?.action == AiVoiceForegroundService.BROADCAST_SESSION_STOPPED) {
                cancelListening()
                stopSpeaking(interrupted = true)
                emitEvent(mapOf("type" to "foregroundStopped", "running" to false))
            }
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    fun attach() {
        if (!receiverRegistered) {
            receiverRegistered = true
            ContextCompat.registerReceiver(
                context,
                fgStopReceiver,
                IntentFilter(AiVoiceForegroundService.BROADCAST_SESSION_STOPPED),
                ContextCompat.RECEIVER_NOT_EXPORTED
            )
        }
        ensureTts()
    }

    fun detach() {
        if (receiverRegistered) {
            receiverRegistered = false
            try {
                context.unregisterReceiver(fgStopReceiver)
            } catch (_: Throwable) {
            }
        }
        mainHandler.post {
            try {
                speechRecognizer?.destroy()
            } catch (_: Throwable) {
            }
            speechRecognizer = null
        }
        try {
            tts?.stop()
            tts?.shutdown()
        } catch (_: Throwable) {
        }
        tts = null
        ttsInitialized = false
    }

    private fun ensureTts() {
        if (tts == null) {
            tts = TextToSpeech(context.applicationContext, this)
        }
    }

    override fun onInit(status: Int) {
        ttsInitialized = (status == TextToSpeech.SUCCESS)
        if (ttsInitialized) {
            attachTtsListener()
            pendingSpeak?.invoke()
            pendingSpeak = null
        }
    }

    private fun attachTtsListener() {
        tts?.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
            override fun onStart(utteranceId: String?) {
                emitEvent(mapOf("type" to "ttsState", "state" to "speaking", "utteranceId" to (utteranceId ?: "")))
            }

            override fun onDone(utteranceId: String?) {
                emitEvent(mapOf("type" to "ttsState", "state" to "done", "utteranceId" to (utteranceId ?: "")))
            }

            @Suppress("OVERRIDE_DEPRECATION")
            override fun onError(utteranceId: String?) {
                emitEvent(mapOf("type" to "ttsState", "state" to "error", "utteranceId" to (utteranceId ?: "")))
            }

            override fun onError(utteranceId: String?, errorCode: Int) {
                emitEvent(
                    mapOf(
                        "type" to "ttsState",
                        "state" to "error",
                        "utteranceId" to (utteranceId ?: ""),
                        "errorCode" to errorCode
                    )
                )
            }

            override fun onStop(utteranceId: String?, interrupted: Boolean) {
                emitEvent(
                    mapOf(
                        "type" to "ttsState",
                        "state" to if (interrupted) "interrupted" else "done",
                        "utteranceId" to (utteranceId ?: "")
                    )
                )
            }

            override fun onRangeStart(utteranceId: String?, start: Int, end: Int, frame: Int) {
                emitEvent(
                    mapOf(
                        "type" to "ttsPulse",
                        "start" to start,
                        "end" to end,
                        "frame" to frame
                    )
                )
            }
        })
    }

    fun isSpeechRecognitionAvailable(): Boolean {
        return SpeechRecognizer.isRecognitionAvailable(context)
    }

    fun getAvailableVoices(result: MethodChannel.Result) {
        ensureTts()
        if (!ttsInitialized) {
            result.success(emptyList<Map<String, Any?>>())
            return
        }
        val voices = try {
            tts?.voices
                ?.filter { !it.isNetworkConnectionRequired || it.locale != null }
                ?.sortedWith(compareBy({ it.locale.language }, { it.name }))
                ?.take(80)
                ?.map { v ->
                    mapOf(
                        "name" to v.name,
                        "locale" to v.locale.toLanguageTag(),
                        "language" to v.locale.displayLanguage,
                        "requiresNetwork" to v.isNetworkConnectionRequired,
                        "quality" to v.quality
                    )
                }
                ?: emptyList()
        } catch (_: Throwable) {
            emptyList()
        }
        result.success(voices)
    }

    fun startListening(localeTag: String?, result: MethodChannel.Result) {
        if (!SpeechRecognizer.isRecognitionAvailable(context)) {
            result.success(mapOf("ok" to false, "error" to "Android Speech Recognition service is not available on this device."))
            return
        }
        mainHandler.post {
            try {
                speechRecognizer?.destroy()
                speechRecognizer = SpeechRecognizer.createSpeechRecognizer(context).apply {
                    setRecognitionListener(object : RecognitionListener {
                        override fun onReadyForSpeech(params: Bundle?) {
                            isListening = true
                            emitEvent(mapOf("type" to "sttState", "state" to "listening"))
                        }

                        override fun onBeginningOfSpeech() {
                            emitEvent(mapOf("type" to "sttState", "state" to "recognizing"))
                        }

                        override fun onRmsChanged(rmsdB: Float) {
                            val normalized = ((rmsdB + 2f) / 12f).coerceIn(0f, 1f).toDouble()
                            emitEvent(mapOf("type" to "rms", "level" to normalized, "rmsDb" to rmsdB.toDouble()))
                        }

                        override fun onBufferReceived(buffer: ByteArray?) {}

                        override fun onEndOfSpeech() {
                            isListening = false
                            emitEvent(mapOf("type" to "sttState", "state" to "processing"))
                        }

                        override fun onError(error: Int) {
                            isListening = false
                            emitEvent(
                                mapOf(
                                    "type" to "sttError",
                                    "errorCode" to error,
                                    "message" to speechErrorText(error)
                                )
                            )
                        }

                        override fun onResults(results: Bundle?) {
                            isListening = false
                            val matches = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                            val best = matches?.firstOrNull() ?: ""
                            emitEvent(mapOf("type" to "sttFinal", "text" to best))
                        }

                        override fun onPartialResults(partialResults: Bundle?) {
                            val matches = partialResults?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                            val partial = matches?.firstOrNull() ?: ""
                            if (partial.isNotEmpty()) {
                                emitEvent(mapOf("type" to "sttPartial", "text" to partial))
                            }
                        }

                        override fun onEvent(eventType: Int, params: Bundle?) {}
                    })
                }

                val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                    putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                    putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
                    putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 3)
                    putExtra(RecognizerIntent.EXTRA_CALLING_PACKAGE, context.packageName)
                    if (!localeTag.isNullOrBlank() && localeTag != "auto") {
                        putExtra(RecognizerIntent.EXTRA_LANGUAGE, localeTag)
                        putExtra(RecognizerIntent.EXTRA_LANGUAGE_PREFERENCE, localeTag)
                    }
                }
                speechRecognizer?.startListening(intent)
                result.success(mapOf("ok" to true))
            } catch (t: Throwable) {
                isListening = false
                result.success(mapOf("ok" to false, "error" to (t.message ?: "Failed to start SpeechRecognizer")))
            }
        }
    }

    fun stopListening() {
        mainHandler.post {
            try {
                isListening = false
                speechRecognizer?.stopListening()
            } catch (_: Throwable) {
            }
        }
    }

    fun cancelListening() {
        mainHandler.post {
            try {
                isListening = false
                speechRecognizer?.cancel()
            } catch (_: Throwable) {
            }
        }
    }

    fun speak(
        text: String,
        localeTag: String?,
        voiceName: String?,
        speechRate: Double,
        pitch: Double,
        result: MethodChannel.Result
    ) {
        val cleanText = text.trim()
        if (cleanText.isEmpty()) {
            result.success(false)
            return
        }
        ensureTts()
        val action = {
            try {
                val engine = tts
                if (engine != null && ttsInitialized) {
                    if (!localeTag.isNullOrBlank() && localeTag != "auto") {
                        engine.language = Locale.forLanguageTag(localeTag)
                    }
                    if (!voiceName.isNullOrBlank()) {
                        val match = engine.voices?.firstOrNull { it.name == voiceName }
                        if (match != null) engine.voice = match
                    }
                    engine.setSpeechRate(speechRate.toFloat().coerceIn(0.5f, 2.0f))
                    engine.setPitch(pitch.toFloat().coerceIn(0.6f, 1.5f))
                    val id = "kadak_tts_${UUID.randomUUID()}"
                    val status = engine.speak(cleanText, TextToSpeech.QUEUE_FLUSH, null, id)
                    result.success(status == TextToSpeech.SUCCESS)
                } else {
                    result.success(false)
                }
            } catch (_: Throwable) {
                result.success(false)
            }
        }

        if (ttsInitialized) {
            action()
        } else {
            pendingSpeak = action
            mainHandler.postDelayed({
                if (pendingSpeak != null && !ttsInitialized) {
                    pendingSpeak = null
                    try {
                        result.success(false)
                    } catch (_: Throwable) {
                    }
                }
            }, 2500)
        }
    }

    fun stopSpeaking(interrupted: Boolean = true) {
        try {
            val wasSpeaking = tts?.isSpeaking == true
            tts?.stop()
            if (wasSpeaking && interrupted) {
                emitEvent(mapOf("type" to "ttsState", "state" to "interrupted"))
            }
        } catch (_: Throwable) {
        }
    }

    fun setBackgroundVoiceSession(enabled: Boolean, statusText: String?): Boolean {
        return try {
            val intent = Intent(context, AiVoiceForegroundService::class.java).apply {
                action = if (enabled) AiVoiceForegroundService.ACTION_START else AiVoiceForegroundService.ACTION_STOP
                if (statusText != null) putExtra("status", statusText)
            }
            if (enabled) {
                ContextCompat.startForegroundService(context, intent)
            } else {
                context.startService(intent)
            }
            true
        } catch (_: Throwable) {
            false
        }
    }

    private fun emitEvent(payload: Map<String, Any?>) {
        mainHandler.post {
            eventSink?.success(payload)
        }
    }

    private fun speechErrorText(error: Int): String = when (error) {
        SpeechRecognizer.ERROR_AUDIO -> "Microphone audio recording error."
        SpeechRecognizer.ERROR_CLIENT -> "Speech recognition cancelled or client error."
        SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> "Microphone permission is required."
        SpeechRecognizer.ERROR_NETWORK -> "Network error during speech recognition."
        SpeechRecognizer.ERROR_NETWORK_TIMEOUT -> "Speech recognition network timeout."
        SpeechRecognizer.ERROR_NO_MATCH -> "No speech matched. Try speaking clearly."
        SpeechRecognizer.ERROR_RECOGNIZER_BUSY -> "Speech recognizer is busy; retrying."
        SpeechRecognizer.ERROR_SERVER -> "Speech recognition server error."
        SpeechRecognizer.ERROR_SPEECH_TIMEOUT -> "No speech detected before timeout."
        SpeechRecognizer.ERROR_LANGUAGE_NOT_SUPPORTED -> "Selected speech language is not installed on device."
        SpeechRecognizer.ERROR_LANGUAGE_UNAVAILABLE -> "Selected speech language pack is currently unavailable."
        else -> "Speech recognition error ($error)."
    }
}
