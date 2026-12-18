package com.retroleicacam.android.sound

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.view.HapticFeedbackConstants
import android.view.View
import com.retroleicacam.android.core.CameraBrandTheme
import com.retroleicacam.android.core.FilmLook
import com.retroleicacam.android.core.ShutterSoundCatalog
import com.retroleicacam.android.core.ShutterSoundProfile
import com.retroleicacam.android.core.ShutterSoundSynthesizer
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * 메모리에서 합성한 16-bit PCM(44.1kHz 모노) 사운드를 AudioTrack으로 재생하는 기계식 사운드 엔진.
 * - 브랜드별 셔터음 (tchak / ka-chak / klunk / chik-whir / click)
 * - 다이얼/필터/줌/조리개 변경 시 짧은 클릭 틱 (40ms 스로틀) + 햅틱
 */
class ShutterSoundEngine(context: Context) {
    private val appContext = context.applicationContext
    private val cache = ConcurrentHashMap<String, ShortArray>()
    private val executor: ExecutorService = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())
    private var lastDialTickTime = 0L
    private val dialThrottleIntervalMs = 40L

    fun playShutter(theme: CameraBrandTheme, enabled: Boolean) {
        if (!enabled) return
        play(ShutterSoundCatalog.profile(theme), volume = 0.95f)
    }

    fun playShutter(look: FilmLook, enabled: Boolean) = playShutter(look.brandTheme, enabled)

    fun playShutterWithHaptic(view: View?, theme: CameraBrandTheme, enabled: Boolean) {
        if (!enabled) return
        view?.performHapticFeedback(
            if (theme == CameraBrandTheme.HASSELBLAD) HapticFeedbackConstants.LONG_PRESS
            else HapticFeedbackConstants.VIRTUAL_KEY
        )
        playShutter(theme, enabled)
    }

    fun playDialClick(enabled: Boolean) {
        if (!enabled) return
        val now = SystemClock.uptimeMillis()
        if (now - lastDialTickTime < dialThrottleIntervalMs) return
        lastDialTickTime = now
        play(ShutterSoundCatalog.dialClick, volume = 0.55f)
    }

    fun playDialClickWithHaptic(view: View?, enabled: Boolean) {
        if (!enabled) return
        view?.performHapticFeedback(HapticFeedbackConstants.KEYBOARD_TAP)
        playDialClick(enabled)
    }

    /** 사운드 ON 전환 직후 미리듣기용 클릭 (스로틀 무시) */
    fun playTogglePreview(enabled: Boolean) {
        if (!enabled) return
        lastDialTickTime = 0
        play(ShutterSoundCatalog.dialClick, volume = 0.65f)
    }

    private fun samplesFor(profile: ShutterSoundProfile): ShortArray {
        val key = "${profile.style.name}-${profile.displayName}"
        return cache.getOrPut(key) { ShutterSoundSynthesizer.int16Samples(profile) }
    }

    private fun play(profile: ShutterSoundProfile, volume: Float) {
        executor.execute {
            runCatching {
                val samples = samplesFor(profile)
                val minBuffer = AudioTrack.getMinBufferSize(
                    ShutterSoundSynthesizer.sampleRate,
                    AudioFormat.CHANNEL_OUT_MONO,
                    AudioFormat.ENCODING_PCM_16BIT
                )
                val bytes = samples.size * 2
                val bufferSize = maxOf(bytes, if (minBuffer > 0) minBuffer else bytes)
                val builder = AudioTrack.Builder()
                    .setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build()
                    )
                    .setAudioFormat(
                        AudioFormat.Builder()
                            .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                            .setSampleRate(ShutterSoundSynthesizer.sampleRate)
                            .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                            .build()
                    )
                    .setTransferMode(AudioTrack.MODE_STATIC)
                    .setBufferSizeInBytes(bufferSize)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    builder.setPerformanceMode(AudioTrack.PERFORMANCE_MODE_LOW_LATENCY)
                }
                val track = builder.build()
                track.write(samples, 0, samples.size)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) track.setVolume(volume)
                track.play()
                val durationMs = (profile.durationSeconds * 1000.0).toLong() + 250
                mainHandler.postDelayed({
                    runCatching {
                        if (track.playState == AudioTrack.PLAYSTATE_PLAYING) track.stop()
                        track.release()
                    }
                }, durationMs)
            }
        }
    }

    fun release() {
        executor.shutdownNow()
        cache.clear()
    }
}
