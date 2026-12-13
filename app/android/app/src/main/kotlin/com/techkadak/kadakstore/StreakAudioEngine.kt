package com.techkadak.kadakstore

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.SoundPool
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import androidx.media3.common.AudioAttributes as Media3AudioAttributes
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.PlaybackException
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import java.util.concurrent.ConcurrentHashMap

/**
 * Low-latency native Android audio engine for Tech Kadak Streaks:
 * - SoundPool (preloaded, zero-delay SFX & mascot voices)
 * - Media3 ExoPlayer (subtle seamless looping BGM with automatic AudioFocus)
 * - Ringer / silent mode & phone-call awareness
 * - Lifecycle-safe pause, resume & full resource release
 */
class StreakAudioEngine(private val context: Context) {

    private val mainHandler = Handler(Looper.getMainLooper())
    private val audioManager = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager

    private val soundIds = ConcurrentHashMap<String, Int>()
    private val loadedIds = ConcurrentHashMap.newKeySet<Int>()
    private val idToKey = ConcurrentHashMap<Int, String>()
    private val activeStreams = ConcurrentHashMap<String, Int>()

    private var soundPool: SoundPool? = createSoundPool()
    private var exoPlayer: ExoPlayer? = null
    private var currentBgmPath: String? = null
    private var currentBgmVolume: Float = 0.30f
    private var bgmWanted: Boolean = false
    private var released: Boolean = false

    private fun createSoundPool(): SoundPool {
        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_GAME)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        return SoundPool.Builder()
            .setMaxStreams(10)
            .setAudioAttributes(attrs)
            .build()
            .apply {
                setOnLoadCompleteListener { _, sampleId, status ->
                    if (status == 0) {
                        loadedIds.add(sampleId)
                    }
                }
            }
    }

    fun preloadSounds(assetMap: Map<String, String>) {
        if (released) return
        val pool = soundPool ?: createSoundPool().also { soundPool = it }
        Thread {
            for ((key, relAssetPath) in assetMap) {
                if (released || soundIds.containsKey(key)) continue
                try {
                    val fullPath = if (relAssetPath.startsWith("flutter_assets/")) {
                        relAssetPath
                    } else {
                        "flutter_assets/$relAssetPath"
                    }
                    context.assets.openFd(fullPath).use { afd ->
                        val sid = pool.load(afd, 1)
                        if (sid > 0) {
                            soundIds[key] = sid
                            idToKey[sid] = key
                        }
                    }
                } catch (_: Exception) {
                    // Gracefully skip missing or unreadable audio asset
                }
            }
        }.start()
    }

    private fun shouldSuppressPlayback(respectSilentMode: Boolean): Boolean {
        if (released) return true
        if (respectSilentMode && audioManager.ringerMode == AudioManager.RINGER_MODE_SILENT) {
            return true
        }
        val mode = audioManager.mode
        if (mode == AudioManager.MODE_IN_CALL ||
            mode == AudioManager.MODE_IN_COMMUNICATION ||
            mode == AudioManager.MODE_RINGTONE
        ) {
            return true
        }
        return false
    }

    fun playSfx(key: String, volume: Float, respectSilentMode: Boolean): Boolean {
        if (shouldSuppressPlayback(respectSilentMode)) return false
        val pool = soundPool ?: return false
        val sid = soundIds[key] ?: return false
        if (!loadedIds.contains(sid)) return false

        val v = volume.coerceIn(0f, 1f)
        if (v <= 0.001f) return false

        // Stop any duplicate stream of the exact same sound ID so rapid triggers stay clean
        activeStreams[key]?.let { prevStream ->
            try {
                pool.stop(prevStream)
            } catch (_: Exception) {}
        }

        val streamId = pool.play(sid, v, v, 1, 0, 1.0f)
        if (streamId != 0) {
            activeStreams[key] = streamId
            return true
        }
        return false
    }

    fun stopAllSfx() {
        val pool = soundPool ?: return
        for (streamId in activeStreams.values) {
            try {
                pool.stop(streamId)
            } catch (_: Exception) {}
        }
        activeStreams.clear()
    }

    private fun ensureExoPlayer(): ExoPlayer {
        val existing = exoPlayer
        if (existing != null) return existing
        val attrs = Media3AudioAttributes.Builder()
            .setUsage(C.USAGE_GAME)
            .setContentType(C.CONTENT_TYPE_MUSIC)
            .build()
        return ExoPlayer.Builder(context).build().apply {
            setAudioAttributes(attrs, true) // handleAudioFocus = true
            repeatMode = Player.REPEAT_MODE_ONE
            addListener(object : Player.Listener {
                override fun onPlayerError(error: PlaybackException) {
                    // Fail safely if asset missing or codec unavailable
                    currentBgmPath = null
                    bgmWanted = false
                }
            })
            exoPlayer = this
        }
    }

    fun playBgm(relAssetPath: String, volume: Float, respectSilentMode: Boolean) {
        if (shouldSuppressPlayback(respectSilentMode)) return
        val fullPath = if (relAssetPath.startsWith("flutter_assets/")) {
            relAssetPath
        } else {
            "flutter_assets/$relAssetPath"
        }
        val v = volume.coerceIn(0f, 1f)
        currentBgmVolume = v
        bgmWanted = true

        mainHandler.post {
            if (released) return@post
            try {
                // Verify asset exists before passing URI to ExoPlayer
                context.assets.open(fullPath).close()
                val player = ensureExoPlayer()
                if (currentBgmPath == fullPath && player.isPlaying) {
                    player.volume = v
                    return@post
                }
                currentBgmPath = fullPath
                player.setMediaItem(MediaItem.fromUri("asset:///$fullPath"))
                player.volume = v
                player.prepare()
                player.playWhenReady = true
            } catch (_: Exception) {
                currentBgmPath = null
                bgmWanted = false
            }
        }
    }

    fun setBgmVolume(volume: Float) {
        val v = volume.coerceIn(0f, 1f)
        currentBgmVolume = v
        mainHandler.post {
            exoPlayer?.volume = v
        }
    }

    fun stopBgm() {
        bgmWanted = false
        currentBgmPath = null
        mainHandler.post {
            try {
                exoPlayer?.stop()
                exoPlayer?.clearMediaItems()
            } catch (_: Exception) {}
        }
    }

    fun vibrate(durationMs: Int, respectSilentMode: Boolean) {
        if (released) return
        if (respectSilentMode && audioManager.ringerMode == AudioManager.RINGER_MODE_SILENT) {
            return
        }
        val ms = durationMs.coerceIn(8, 250).toLong()
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val vm = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
                vm.defaultVibrator.vibrate(
                    VibrationEffect.createOneShot(ms, VibrationEffect.DEFAULT_AMPLITUDE)
                )
            } else {
                @Suppress("DEPRECATION")
                val vib = context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    vib.vibrate(VibrationEffect.createOneShot(ms, VibrationEffect.DEFAULT_AMPLITUDE))
                } else {
                    @Suppress("DEPRECATION")
                    vib.vibrate(ms)
                }
            }
        } catch (_: Exception) {}
    }

    fun onPause() {
        try {
            soundPool?.autoPause()
        } catch (_: Exception) {}
        mainHandler.post {
            try {
                exoPlayer?.pause()
            } catch (_: Exception) {}
        }
    }

    fun onResume() {
        if (released) return
        try {
            soundPool?.autoResume()
        } catch (_: Exception) {}
        if (bgmWanted && currentBgmPath != null) {
            mainHandler.post {
                try {
                    exoPlayer?.volume = currentBgmVolume
                    exoPlayer?.play()
                } catch (_: Exception) {}
            }
        }
    }

    fun release() {
        released = true
        bgmWanted = false
        currentBgmPath = null
        stopAllSfx()
        try {
            soundPool?.release()
        } catch (_: Exception) {}
        soundPool = null
        soundIds.clear()
        loadedIds.clear()
        idToKey.clear()
        mainHandler.post {
            try {
                exoPlayer?.release()
            } catch (_: Exception) {}
            exoPlayer = null
        }
    }
}
