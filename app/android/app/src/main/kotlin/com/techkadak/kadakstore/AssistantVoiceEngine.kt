package com.techkadak.kadakstore

import android.content.Context
import android.content.Intent
import android.media.MediaPlayer
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.speech.tts.TextToSpeech
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.Response
import okhttp3.WebSocket
import okhttp3.WebSocketListener
import okio.ByteString
import java.io.File
import java.io.FileOutputStream
import java.security.MessageDigest
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import java.util.UUID
import java.util.concurrent.TimeUnit

/**
 * Kaan aur munh:
 * - Sunna: Android SpeechRecognizer, Hindi/Hinglish (hi-IN, na mile to en-IN).
 * - Bolna: Edge TTS natural Hindi ladki voice (internet se, free) — robotic nahi.
 *   Internet na ho ya Edge fail ho to phone ki apni TTS female voice fallback.
 */
class AssistantVoiceEngine(private val ctx: Context) {

    /** Edge TTS natural ladki voice. Default Neerja Expressive —
     *  Hinglish (Roman Hindi) sabse natural padhti hai. Swara pure
     *  Hindi ke liye picker mein hai. */
    fun edgeVoice(): String =
        ctx.getSharedPreferences("assistant", Context.MODE_PRIVATE)
            .getString("edge_voice", "en-IN-NeerjaExpressiveNeural")
            ?: "en-IN-NeerjaExpressiveNeural"

    fun setEdgeVoice(voice: String) {
        ctx.getSharedPreferences("assistant", Context.MODE_PRIVATE)
            .edit().putString("edge_voice", voice).apply()
    }

    /** Aakhri baar kaun si voice boli: "edge" ya "phone" — sach dikhane ke liye. */
    @Volatile var lastEngine: String = ""


    interface Listener {
        fun onListeningStarted()
        fun onPartial(text: String)
        fun onResult(text: String)
        fun onError(message: String)
        fun onSpeakingStarted()
        fun onSpeakingDone()
    }

    var listener: Listener? = null
    private val main = Handler(Looper.getMainLooper())
    private var recognizer: SpeechRecognizer? = null
    private var tts: TextToSpeech? = null
    private var ttsReady = false
    private var player: MediaPlayer? = null
    @Volatile private var speaking = false

    init {
        tts = TextToSpeech(ctx.applicationContext) { status ->
            if (status == TextToSpeech.SUCCESS) {
                ttsReady = true
                pickFemaleVoice()
            }
        }
    }

    private fun pickFemaleVoice() {
        val t = tts ?: return
        t.language = Locale("hi", "IN")
        val female = t.voices?.firstOrNull { v ->
            (v.locale.language == "hi" || v.locale.language == "en") &&
                v.name.contains("female", true)
        } ?: t.voices?.firstOrNull { it.locale.language == "hi" }
        if (female != null) t.voice = female
        t.setPitch(1.12f)
        t.setSpeechRate(0.98f)
    }

    // ---------------- Sunna ----------------

    fun startListening() {
        stopSpeaking()
        main.post {
            if (!SpeechRecognizer.isRecognitionAvailable(ctx)) {
                listener?.onError("Is phone mein voice sunne wala system nahi mila")
                return@post
            }
            recognizer?.destroy()
            recognizer = SpeechRecognizer.createSpeechRecognizer(ctx).apply {
                setRecognitionListener(object : RecognitionListener {
                    override fun onReadyForSpeech(params: Bundle?) = listener?.onListeningStarted() ?: Unit
                    override fun onBeginningOfSpeech() {}
                    override fun onRmsChanged(rmsdB: Float) {}
                    override fun onBufferReceived(buffer: ByteArray?) {}
                    override fun onEndOfSpeech() {}
                    override fun onError(error: Int) {
                        val msg = when (error) {
                            SpeechRecognizer.ERROR_NO_MATCH -> "Samajh nahi aaya, phir se bolo na"
                            SpeechRecognizer.ERROR_SPEECH_TIMEOUT -> "Kuch suna hi nahi, phir bolo"
                            SpeechRecognizer.ERROR_AUDIO -> "Mic mein dikkat hai, permission check karo"
                            SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> "Mic ki permission chahiye"
                            SpeechRecognizer.ERROR_NETWORK, SpeechRecognizer.ERROR_NETWORK_TIMEOUT ->
                                "Internet nahi hai, sunne ke liye internet chahiye"
                            else -> "Sunne mein gadbad ho gayi"
                        }
                        listener?.onError(msg)
                    }
                    override fun onResults(results: Bundle?) {
                        val list = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                        val text = list?.firstOrNull().orEmpty()
                        if (text.isBlank()) listener?.onError("Samajh nahi aaya, phir se bolo na")
                        else listener?.onResult(text)
                    }
                    override fun onPartialResults(partialResults: Bundle?) {
                        val list = partialResults?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                        list?.firstOrNull()?.let { listener?.onPartial(it) }
                    }
                    override fun onEvent(eventType: Int, params: Bundle?) {}
                })
            }
            val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                putExtra(RecognizerIntent.EXTRA_LANGUAGE, "hi-IN")
                putExtra(RecognizerIntent.EXTRA_LANGUAGE_PREFERENCE, "hi-IN")
                putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
                putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 3)
            }
            try {
                recognizer?.startListening(intent)
            } catch (e: Exception) {
                listener?.onError("Mic shuru nahi hua")
            }
        }
    }

    fun stopListening() {
        main.post { try { recognizer?.stopListening() } catch (_: Exception) {} }
    }

    // ---------------- Bolna ----------------

    fun speak(text: String) {
        if (text.isBlank()) return
        stopSpeaking()
        speaking = true
        listener?.onSpeakingStarted()
        Thread {
            var ok = false
            // Do koshish — pehle wale version mein purani Edge version
            // string ki wajah se natural voice fail hokar phone ki
            // robotic voice bol padti thi, wahi gadbad theek ki hai.
            for (attempt in 1..2) {
                if (!speaking) break
                ok = try {
                    edgeTtsToFile(text)?.let { playFile(it); true } ?: false
                } catch (e: Exception) {
                    false
                }
                if (ok) break
            }
            if (ok) {
                lastEngine = "edge"
            } else if (speaking) {
                lastEngine = "phone"
                main.post { speakWithPhoneTts(text) }
            }
        }.start()
    }

    private fun speakWithPhoneTts(text: String) {
        val t = tts
        if (t == null || !ttsReady) {
            speaking = false
            listener?.onSpeakingDone()
            return
        }
        t.setOnUtteranceProgressListener(object : android.speech.tts.UtteranceProgressListener() {
            override fun onStart(utteranceId: String?) {}
            override fun onDone(utteranceId: String?) {
                speaking = false
                main.post { listener?.onSpeakingDone() }
            }
            @Deprecated("deprecated")
            override fun onError(utteranceId: String?) {
                speaking = false
                main.post { listener?.onSpeakingDone() }
            }
        })
        t.speak(text, TextToSpeech.QUEUE_FLUSH, null, "meeku-${System.currentTimeMillis()}")
    }

    private fun playFile(file: File) {
        main.post {
            try {
                player?.release()
                player = MediaPlayer().apply {
                    setDataSource(file.absolutePath)
                    setOnCompletionListener {
                        speaking = false
                        listener?.onSpeakingDone()
                    }
                    setOnErrorListener { _, _, _ ->
                        speaking = false
                        listener?.onSpeakingDone()
                        true
                    }
                    prepare()
                    start()
                }
            } catch (e: Exception) {
                speaking = false
                listener?.onSpeakingDone()
            }
        }
    }

    fun stopSpeaking() {
        speaking = false
        main.post {
            try { player?.stop() } catch (_: Exception) {}
            try { player?.release() } catch (_: Exception) {}
            player = null
            try { tts?.stop() } catch (_: Exception) {}
        }
    }

    fun destroy() {
        stopSpeaking()
        main.post {
            try { recognizer?.destroy() } catch (_: Exception) {}
            try { tts?.shutdown() } catch (_: Exception) {}
        }
    }

    // ---------------- Edge TTS (natural voice, free, internet) ----------------

    private fun secMsGec(): String {
        // Edge read-aloud wala token — samay ko 5 minute par gol karke hash.
        val unixSeconds = System.currentTimeMillis() / 1000
        var ticks = (unixSeconds + 11644473600L) * 10_000_000L
        ticks -= ticks % 3_000_000_000L
        val str = "$ticks$EDGE_TOKEN"
        val hash = MessageDigest.getInstance("SHA-256").digest(str.toByteArray(Charsets.US_ASCII))
        return hash.joinToString("") { "%02X".format(it) }
    }

    private fun edgeTtsToFile(text: String): File? {
        val connectionId = UUID.randomUUID().toString().replace("-", "")
        val url = "wss://speech.platform.bing.com/consumer/speech/synthesize/readaloud/edge/v1" +
            "?TrustedClientToken=$EDGE_TOKEN" +
            "&Sec-MS-GEC=${secMsGec()}" +
            "&Sec-MS-GEC-Version=2-143.0.3650.75" +
            "&ConnectionId=$connectionId"
        val client = OkHttpClient.Builder()
            .connectTimeout(10, TimeUnit.SECONDS)
            .readTimeout(20, TimeUnit.SECONDS)
            .build()
        val request = Request.Builder()
            .url(url)
            .header("Origin", "chrome-extension://jdiccldimpdaibmpdkjnbmckianbfold")
            .header("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36 Edg/143.0.0.0")
            .header("Cookie", "muid=${UUID.randomUUID().toString().replace("-", "").uppercase()};")
            .build()

        val audio = java.io.ByteArrayOutputStream()
        val latch = java.util.concurrent.CountDownLatch(1)
        val failed = java.util.concurrent.atomic.AtomicBoolean(false)

        val ws = client.newWebSocket(request, object : WebSocketListener() {
            override fun onOpen(webSocket: WebSocket, response: Response) {
                val ts = SimpleDateFormat("EEE MMM dd yyyy HH:mm:ss 'GMT'Z (zzzz)", Locale.US)
                    .apply { timeZone = TimeZone.getTimeZone("UTC") }.format(Date())
                webSocket.send(
                    "X-Timestamp:$ts\r\nContent-Type:application/json; charset=utf-8\r\nPath:speech.config\r\n\r\n" +
                        "{\"context\":{\"synthesis\":{\"audio\":{\"metadataoptions\":{\"sentenceBoundaryEnabled\":\"false\",\"wordBoundaryEnabled\":\"false\"},\"outputFormat\":\"audio-24khz-48kbitrate-mono-mp3\"}}}}"
                )
                val ssml = "<speak version='1.0' xmlns='http://www.w3.org/2001/10/synthesis' xml:lang='hi-IN'>" +
                    "<voice name='${edgeVoice()}'><prosody pitch='+4Hz' rate='+2%'>" +
                    escapeXml(text) + "</prosody></voice></speak>"
                webSocket.send(
                    "X-RequestId:$connectionId\r\nContent-Type:application/ssml+xml\r\nX-Timestamp:${ts}Z\r\nPath:ssml\r\n\r\n$ssml"
                )
            }

            override fun onMessage(webSocket: WebSocket, bytes: ByteString) {
                // Pehle 2 byte header ki lambai batate hain, uske baad audio hai.
                val data = bytes.toByteArray()
                if (data.size > 2) {
                    val headerLen = ((data[0].toInt() and 0xFF) shl 8) or (data[1].toInt() and 0xFF)
                    val start = 2 + headerLen
                    if (start < data.size) {
                        synchronized(audio) { audio.write(data, start, data.size - start) }
                    }
                }
            }

            override fun onMessage(webSocket: WebSocket, text: String) {
                if (text.contains("Path:turn.end")) {
                    webSocket.close(1000, null)
                    latch.countDown()
                }
            }

            override fun onFailure(webSocket: WebSocket, t: Throwable, response: Response?) {
                failed.set(true)
                latch.countDown()
            }

            override fun onClosed(webSocket: WebSocket, code: Int, reason: String) {
                latch.countDown()
            }
        })

        val finished = latch.await(25, TimeUnit.SECONDS)
        try { ws.close(1000, null) } catch (_: Exception) {}
        if (!finished || failed.get()) return null
        val bytes = synchronized(audio) { audio.toByteArray() }
        if (bytes.size < 1000) return null
        val file = File(ctx.cacheDir, "meeku-voice-${System.currentTimeMillis()}.mp3")
        FileOutputStream(file).use { it.write(bytes) }
        return file
    }

    private fun escapeXml(s: String): String = s
        .replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
        .replace("\"", "&quot;").replace("'", "&apos;")

    companion object {
        private const val EDGE_TOKEN = "6A5AA1D4EAFF4E9FB37E23D68491D6F4"
    }
}
