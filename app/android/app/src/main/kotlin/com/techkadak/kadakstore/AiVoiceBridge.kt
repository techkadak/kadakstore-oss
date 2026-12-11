package com.techkadak.kadakstore

import android.Manifest
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioRecord
import android.media.MediaPlayer
import android.media.MediaRecorder
import android.media.ToneGenerator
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
import java.io.File
import java.util.Locale
import java.util.UUID
import kotlin.concurrent.thread
import kotlin.math.sqrt

class AiVoiceBridge(private val context: Context) : EventChannel.StreamHandler, TextToSpeech.OnInitListener {

    private val mainHandler = Handler(Looper.getMainLooper())
    private var eventSink: EventChannel.EventSink? = null

    private var speechRecognizer: SpeechRecognizer? = null
    private var isListening = false

    private var tts: TextToSpeech? = null
    @Volatile
    private var ttsInitialized = false
    @Volatile
    private var ttsInitializing = false
    private var pendingSpeak: (() -> Unit)? = null
    private var receiverRegistered = false

    private var mediaPlayer: MediaPlayer? = null
    private var audioEnvelope: FloatArray? = null
    private var audioDurationMs: Int = 0
    private var pulseRunnable: Runnable? = null

    @Volatile
    private var isPcmCapturing = false
    private var audioRecord: AudioRecord? = null
    private var pcmThread: Thread? = null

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
        stopPcmCapture()
        stopAudioFile(interrupted = false)
        if (receiverRegistered) {
            receiverRegistered = false
            try {
                context.unregisterReceiver(fgStopReceiver)
            } catch (_: Throwable) {
            }
        }
        releaseSpeechRecognizer()
        try {
            tts?.stop()
            tts?.shutdown()
        } catch (_: Throwable) {
        }
        tts = null
        ttsInitialized = false
        ttsInitializing = false
    }

    private fun releaseSpeechRecognizer() {
        mainHandler.post {
            try {
                speechRecognizer?.cancel()
                speechRecognizer?.destroy()
            } catch (_: Throwable) {
            }
            speechRecognizer = null
            isListening = false
        }
    }

    private fun ensureTts() {
        if (ttsInitialized && tts != null) return
        if (ttsInitializing && tts != null) return
        mainHandler.post {
            try {
                tts?.shutdown()
            } catch (_: Throwable) {
            }
            ttsInitializing = true
            ttsInitialized = false
            tts = TextToSpeech(context.applicationContext, this)
        }
    }

    override fun onInit(status: Int) {
        ttsInitializing = false
        ttsInitialized = (status == TextToSpeech.SUCCESS)
        if (ttsInitialized) {
            try {
                tts?.setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ASSISTANT)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                        .build()
                )
            } catch (_: Throwable) {
            }
            attachTtsListener()
            val pending = pendingSpeak
            pendingSpeak = null
            pending?.invoke()
        } else {
            val hadPending = pendingSpeak != null
            pendingSpeak = null
            if (hadPending) {
                emitEvent(
                    mapOf(
                        "type" to "ttsState",
                        "state" to "error",
                        "message" to "Android Text-to-Speech engine failed to initialize (status $status). Install or enable Google Speech Services."
                    )
                )
            }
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
                emitEvent(
                    mapOf(
                        "type" to "ttsState",
                        "state" to "error",
                        "utteranceId" to (utteranceId ?: ""),
                        "message" to "TTS playback error occurred."
                    )
                )
            }

            override fun onError(utteranceId: String?, errorCode: Int) {
                emitEvent(
                    mapOf(
                        "type" to "ttsState",
                        "state" to "error",
                        "utteranceId" to (utteranceId ?: ""),
                        "errorCode" to errorCode,
                        "message" to "TTS playback failed (code $errorCode)."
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
                ?.filter { it.locale != null }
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
        // Release continuous wake-word AudioRecord and stop active TTS so Android SpeechRecognizer gets clean mic access.
        stopPcmCapture()
        stopAudioFile(interrupted = true)
        try {
            tts?.stop()
        } catch (_: Throwable) {
        }
        mainHandler.post {
            try {
                speechRecognizer?.cancel()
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
                            releaseSpeechRecognizer()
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
                            releaseSpeechRecognizer()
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
                    } else {
                        putExtra(RecognizerIntent.EXTRA_LANGUAGE, "en-IN")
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
        releaseSpeechRecognizer()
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

        // Release active mic session so OEM audio HAL routes TTS cleanly to media speaker
        releaseSpeechRecognizer()

        var resolvedOnce = false
        fun resolveSafe(ok: Boolean) {
            if (!resolvedOnce) {
                resolvedOnce = true
                try {
                    result.success(ok)
                } catch (_: Throwable) {
                }
            }
        }

        val performSpeak = {
            try {
                val engine = tts
                if (engine != null && ttsInitialized) {
                    val am = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
                    val vol = am?.getStreamVolume(AudioManager.STREAM_MUSIC) ?: 5
                    if (vol == 0) {
                        emitEvent(
                            mapOf(
                                "type" to "ttsState",
                                "state" to "error",
                                "message" to "Device media volume is muted (0). Turn up Media Volume to hear voice replies."
                            )
                        )
                    }
                    @Suppress("DEPRECATION")
                    am?.requestAudioFocus(null, AudioManager.STREAM_MUSIC, AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK)

                    val hasDevanagari = cleanText.any { it in '\u0900'..'\u097F' }
                    val candidateLocales = mutableListOf<Locale>()
                    if (hasDevanagari) {
                        candidateLocales.add(Locale.forLanguageTag("hi-IN"))
                    }
                    if (!localeTag.isNullOrBlank() && localeTag != "auto") {
                        candidateLocales.add(Locale.forLanguageTag(localeTag))
                    }
                    candidateLocales.add(Locale.forLanguageTag("en-IN"))
                    candidateLocales.add(Locale.US)
                    candidateLocales.add(Locale.getDefault())

                    for (loc in candidateLocales) {
                        val avail = engine.isLanguageAvailable(loc)
                        if (avail >= TextToSpeech.LANG_AVAILABLE) {
                            engine.language = loc
                            break
                        }
                    }

                    if (!voiceName.isNullOrBlank()) {
                        val match = engine.voices?.firstOrNull { it.name == voiceName }
                        if (match != null) engine.voice = match
                    }

                    engine.setSpeechRate(speechRate.toFloat().coerceIn(0.5f, 2.0f))
                    engine.setPitch(pitch.toFloat().coerceIn(0.6f, 1.5f))

                    // Split very long replies if > 3500 chars to avoid Android TTS buffer limit (4000 chars)
                    val safeSpeech = if (cleanText.length > 3500) cleanText.take(3500) else cleanText
                    val id = "kadak_tts_${UUID.randomUUID()}"
                    val status = engine.speak(safeSpeech, TextToSpeech.QUEUE_FLUSH, null, id)
                    resolveSafe(status == TextToSpeech.SUCCESS)
                } else {
                    resolveSafe(false)
                }
            } catch (_: Throwable) {
                resolveSafe(false)
            }
        }

        // Wait 180ms after releasing SpeechRecognizer before invoking TTS
        mainHandler.postDelayed({
            if (ttsInitialized && tts != null) {
                performSpeak()
            } else {
                pendingSpeak = performSpeak
                ensureTts()
                mainHandler.postDelayed({
                    if (pendingSpeak != null && !ttsInitialized) {
                        pendingSpeak = null
                        resolveSafe(false)
                    }
                }, 3200)
            }
        }, 180)
    }

    fun stopSpeaking(interrupted: Boolean = true) {
        pendingSpeak = null
        stopAudioFile(interrupted = interrupted)
        try {
            val wasSpeaking = tts?.isSpeaking == true
            tts?.stop()
            if (wasSpeaking && interrupted) {
                emitEvent(mapOf("type" to "ttsState", "state" to "interrupted"))
            }
        } catch (_: Throwable) {
        }
    }

    fun playAudioFile(path: String, speed: Double, result: MethodChannel.Result) {
        val file = File(path)
        if (!file.exists() || file.length() <= 44) {
            result.success(mapOf("ok" to false, "error" to "Generated audio file not found or empty."))
            return
        }
        releaseSpeechRecognizer()
        stopPcmCapture()
        stopAudioFile(interrupted = false)
        try {
            tts?.stop()
        } catch (_: Throwable) {
        }

        thread {
            val env = extractWavAmplitudeEnvelope(file)
            mainHandler.post {
                try {
                    val am = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
                    val vol = am?.getStreamVolume(AudioManager.STREAM_MUSIC) ?: 5
                    if (vol == 0) {
                        emitEvent(
                            mapOf(
                                "type" to "ttsState",
                                "state" to "error",
                                "message" to "Device media volume is muted (0). Turn up Media Volume to hear Riddhi."
                            )
                        )
                    }
                    @Suppress("DEPRECATION")
                    am?.requestAudioFocus(null, AudioManager.STREAM_MUSIC, AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK)

                    audioEnvelope = env
                    val mp = MediaPlayer().apply {
                        setAudioAttributes(
                            AudioAttributes.Builder()
                                .setUsage(AudioAttributes.USAGE_ASSISTANT)
                                .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                                .build()
                        )
                        setDataSource(file.absolutePath)
                        prepare()
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            try {
                                val s = speed.toFloat().coerceIn(0.65f, 1.85f)
                                if (kotlin.math.abs(s - 1.0f) > 0.04f) {
                                    playbackParams = playbackParams.setSpeed(s)
                                }
                            } catch (_: Throwable) {
                            }
                        }
                        audioDurationMs = duration.coerceAtLeast(1)
                        setOnCompletionListener {
                            stopPulseTicker()
                            releaseMediaPlayerOnly()
                            emitEvent(mapOf("type" to "ttsState", "state" to "done", "engine" to "file"))
                        }
                        setOnErrorListener { _, what, extra ->
                            stopPulseTicker()
                            releaseMediaPlayerOnly()
                            emitEvent(
                                mapOf(
                                    "type" to "ttsState",
                                    "state" to "error",
                                    "message" to "Neural audio playback error ($what/$extra)."
                                )
                            )
                            true
                        }
                        start()
                    }
                    mediaPlayer = mp
                    emitEvent(mapOf("type" to "ttsState", "state" to "speaking", "engine" to "file"))
                    startPulseTicker()
                    result.success(mapOf("ok" to true, "durationMs" to audioDurationMs))
                } catch (t: Throwable) {
                    releaseMediaPlayerOnly()
                    result.success(mapOf("ok" to false, "error" to (t.message ?: "MediaPlayer failed")))
                }
            }
        }
    }

    fun stopAudioFile(interrupted: Boolean = true) {
        stopPulseTicker()
        val wasPlaying = try {
            mediaPlayer?.isPlaying == true
        } catch (_: Throwable) {
            false
        }
        releaseMediaPlayerOnly()
        if (wasPlaying && interrupted) {
            emitEvent(mapOf("type" to "ttsState", "state" to "interrupted", "engine" to "file"))
        }
    }

    private fun releaseMediaPlayerOnly() {
        try {
            mediaPlayer?.stop()
        } catch (_: Throwable) {
        }
        try {
            mediaPlayer?.release()
        } catch (_: Throwable) {
        }
        mediaPlayer = null
        audioEnvelope = null
        audioDurationMs = 0
    }

    private fun startPulseTicker() {
        stopPulseTicker()
        val r = object : Runnable {
            override fun run() {
                val mp = mediaPlayer ?: return
                val playing = try {
                    mp.isPlaying
                } catch (_: Throwable) {
                    false
                }
                if (!playing) return
                val posMs = try {
                    mp.currentPosition
                } catch (_: Throwable) {
                    0
                }
                val env = audioEnvelope
                val amp = if (env != null && env.isNotEmpty() && audioDurationMs > 0) {
                    val idx = ((posMs.toDouble() / audioDurationMs.toDouble()) * (env.size - 1))
                        .toInt()
                        .coerceIn(0, env.size - 1)
                    env[idx].toDouble()
                } else {
                    0.55 + 0.3 * kotlin.math.sin(posMs / 95.0)
                }
                emitEvent(mapOf("type" to "ttsPulse", "amplitude" to amp.coerceIn(0.05, 1.0), "posMs" to posMs))
                mainHandler.postDelayed(this, 65)
            }
        }
        pulseRunnable = r
        mainHandler.post(r)
    }

    private fun stopPulseTicker() {
        pulseRunnable?.let { mainHandler.removeCallbacks(it) }
        pulseRunnable = null
    }

    private fun extractWavAmplitudeEnvelope(file: File): FloatArray? {
        return try {
            if (!file.name.endsWith(".wav", ignoreCase = true)) return null
            val bytes = file.readBytes()
            if (bytes.size <= 44) return null
            val pcmLen = bytes.size - 44
            val sampleCount = pcmLen / 2
            if (sampleCount <= 0) return null
            val buckets = 180.coerceAtMost(sampleCount)
            val perBucket = (sampleCount / buckets).coerceAtLeast(1)
            val env = FloatArray(buckets)
            var offset = 44
            for (b in 0 until buckets) {
                var sumSq = 0.0
                var count = 0
                for (i in 0 until perBucket) {
                    if (offset + 1 >= bytes.size) break
                    val lo = bytes[offset].toInt() and 0xFF
                    val hi = bytes[offset + 1].toInt()
                    val sample = (hi shl 8) or lo
                    val norm = sample / 32768.0
                    sumSq += norm * norm
                    count++
                    offset += 2
                }
                val rms = if (count > 0) sqrt(sumSq / count) else 0.0
                env[b] = (rms * 3.4).toFloat().coerceIn(0.08f, 1.0f)
            }
            env
        } catch (_: Throwable) {
            null
        }
    }

    fun playActivationChime(): Boolean {
        return try {
            thread {
                try {
                    val tg = ToneGenerator(AudioManager.STREAM_NOTIFICATION, 55)
                    tg.startTone(ToneGenerator.TONE_PROP_BEEP2, 130)
                    Thread.sleep(160)
                    tg.release()
                } catch (_: Throwable) {
                }
            }
            true
        } catch (_: Throwable) {
            false
        }
    }

    fun startPcmCapture(result: MethodChannel.Result) {
        if (ContextCompat.checkSelfPermission(context, Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
            result.success(mapOf("ok" to false, "error" to "Microphone permission is required for Hey Riddhi wake word."))
            return
        }
        if (isPcmCapturing) {
            result.success(mapOf("ok" to true, "alreadyRunning" to true))
            return
        }
        releaseSpeechRecognizer()
        val sampleRate = 16000
        val minBuf = AudioRecord.getMinBufferSize(
            sampleRate,
            AudioFormat.CHANNEL_IN_MONO,
            AudioFormat.ENCODING_PCM_16BIT
        ).coerceAtLeast(3200)
        try {
            val rec = AudioRecord(
                MediaRecorder.AudioSource.VOICE_RECOGNITION,
                sampleRate,
                AudioFormat.CHANNEL_IN_MONO,
                AudioFormat.ENCODING_PCM_16BIT,
                minBuf * 2
            )
            if (rec.state != AudioRecord.STATE_INITIALIZED) {
                rec.release()
                result.success(mapOf("ok" to false, "error" to "AudioRecord could not initialize microphone (may be busy)."))
                return
            }
            audioRecord = rec
            isPcmCapturing = true
            rec.startRecording()
            pcmThread = thread(name = "RiddhiWakePcm") {
                val frame = ByteArray(1280) // 40ms @ 16kHz 16-bit mono
                while (isPcmCapturing) {
                    val read = try {
                        rec.read(frame, 0, frame.size)
                    } catch (_: Throwable) {
                        -1
                    }
                    if (read > 0) {
                        val copy = frame.copyOf(read)
                        emitEvent(mapOf("type" to "pcmChunk", "pcm" to copy, "sampleRate" to sampleRate))
                    } else if (read < 0) {
                        break
                    }
                }
            }
            result.success(mapOf("ok" to true))
        } catch (t: Throwable) {
            isPcmCapturing = false
            result.success(mapOf("ok" to false, "error" to (t.message ?: "Failed to start microphone stream.")))
        }
    }

    fun stopPcmCapture() {
        isPcmCapturing = false
        try {
            audioRecord?.stop()
        } catch (_: Throwable) {
        }
        try {
            audioRecord?.release()
        } catch (_: Throwable) {
        }
        audioRecord = null
        pcmThread = null
    }

    fun emitExternalEvent(payload: Map<String, Any?>) {
        emitEvent(payload)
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
        SpeechRecognizer.ERROR_CLIENT -> "Speech recognition cancelled."
        SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> "Microphone permission is required."
        SpeechRecognizer.ERROR_NETWORK -> "Network error during speech recognition."
        SpeechRecognizer.ERROR_NETWORK_TIMEOUT -> "Speech recognition network timeout."
        SpeechRecognizer.ERROR_NO_MATCH -> "No speech recognized. Speak clearly closer to mic."
        SpeechRecognizer.ERROR_RECOGNIZER_BUSY -> "Speech recognizer busy; please tap mic again."
        SpeechRecognizer.ERROR_SERVER -> "Speech recognition server error."
        SpeechRecognizer.ERROR_SPEECH_TIMEOUT -> "No speech detected."
        SpeechRecognizer.ERROR_LANGUAGE_NOT_SUPPORTED -> "Selected speech language is not installed."
        SpeechRecognizer.ERROR_LANGUAGE_UNAVAILABLE -> "Selected speech language pack unavailable."
        else -> "Speech recognition error ($error)."
    }
}
