package com.retroleicacam.android.core

import java.io.ByteArrayOutputStream
import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.roundToInt
import kotlin.math.sin
import kotlin.math.sqrt

// MARK: - Mechanical Shutter & Dial Sounds (16-bit PCM WAV 합성)

enum class ShutterSoundStyle {
    CLOTH_SHUTTER, METAL_SLR, MEDIUM_FORMAT_LEAF, INSTANT_MOTOR, COMPACT_DIGITAL, DIAL_CLICK;

    val koreanDescription: String
        get() = when (this) {
            CLOTH_SHUTTER -> "천막 셔터 (tchak)"
            METAL_SLR -> "금속 SLR 미러 셔터 (ka-chak)"
            MEDIUM_FORMAT_LEAF -> "중형 리프 셔터 + 미러 덤프 (klunk)"
            INSTANT_MOTOR -> "즉석 필름 배출 모터 (chik-whir)"
            COMPACT_DIGITAL -> "콤팩트 디지털 셔터 (click)"
            DIAL_CLICK -> "다이얼 클릭 틱"
        }
}

data class ShutterSoundProfile(
    val style: ShutterSoundStyle,
    val displayName: String,
    val durationSeconds: Double,
    val impactOffsets: List<Double>,
    val impactDecay: Double,
    val bodyHz: Double,
    val clickHz: Double,
    val noiseMix: Double,
    val motorHz: Double? = null,
    val motorStartSeconds: Double? = null,
    val motorDurationSeconds: Double? = null,
    val motorAmplitude: Double = 0.0
) {
    val impactCount: Int get() = impactOffsets.size
    val hasMotor: Boolean get() = motorHz != null && (motorDurationSeconds ?: 0.0) > 0.0
}

object ShutterSoundCatalog {
    val clothShutter = ShutterSoundProfile(
        style = ShutterSoundStyle.CLOTH_SHUTTER,
        displayName = "tchak",
        durationSeconds = 0.12,
        impactOffsets = listOf(0.0, 0.042),
        impactDecay = 0.030,
        bodyHz = 190.0,
        clickHz = 2500.0,
        noiseMix = 0.55
    )

    val metalSLR = ShutterSoundProfile(
        style = ShutterSoundStyle.METAL_SLR,
        displayName = "ka-chak",
        durationSeconds = 0.16,
        impactOffsets = listOf(0.0, 0.072),
        impactDecay = 0.026,
        bodyHz = 150.0,
        clickHz = 3400.0,
        noiseMix = 0.35
    )

    val mediumFormatLeaf = ShutterSoundProfile(
        style = ShutterSoundStyle.MEDIUM_FORMAT_LEAF,
        displayName = "klunk",
        durationSeconds = 0.32,
        impactOffsets = listOf(0.0, 0.048, 0.165),
        impactDecay = 0.075,
        bodyHz = 72.0,
        clickHz = 1450.0,
        noiseMix = 0.45
    )

    val instantMotor = ShutterSoundProfile(
        style = ShutterSoundStyle.INSTANT_MOTOR,
        displayName = "chik-whir",
        durationSeconds = 0.60,
        impactOffsets = listOf(0.0, 0.014),
        impactDecay = 0.022,
        bodyHz = 130.0,
        clickHz = 2800.0,
        noiseMix = 0.40,
        motorHz = 155.0,
        motorStartSeconds = 0.07,
        motorDurationSeconds = 0.42,
        motorAmplitude = 0.32
    )

    val compactDigital = ShutterSoundProfile(
        style = ShutterSoundStyle.COMPACT_DIGITAL,
        displayName = "click",
        durationSeconds = 0.08,
        impactOffsets = listOf(0.0),
        impactDecay = 0.018,
        bodyHz = 520.0,
        clickHz = 4200.0,
        noiseMix = 0.20
    )

    val dialClick = ShutterSoundProfile(
        style = ShutterSoundStyle.DIAL_CLICK,
        displayName = "tick",
        durationSeconds = 0.035,
        impactOffsets = listOf(0.0),
        impactDecay = 0.008,
        bodyHz = 900.0,
        clickHz = 3800.0,
        noiseMix = 0.16
    )

    val shutterProfiles: List<ShutterSoundProfile> = listOf(clothShutter, metalSLR, mediumFormatLeaf, instantMotor, compactDigital)

    fun profile(style: ShutterSoundStyle): ShutterSoundProfile = when (style) {
        ShutterSoundStyle.CLOTH_SHUTTER -> clothShutter
        ShutterSoundStyle.METAL_SLR -> metalSLR
        ShutterSoundStyle.MEDIUM_FORMAT_LEAF -> mediumFormatLeaf
        ShutterSoundStyle.INSTANT_MOTOR -> instantMotor
        ShutterSoundStyle.COMPACT_DIGITAL -> compactDigital
        ShutterSoundStyle.DIAL_CLICK -> dialClick
    }

    /** 브랜드 UI 테마별 셔터 사운드 매핑. */
    fun profile(theme: CameraBrandTheme): ShutterSoundProfile = when (theme) {
        CameraBrandTheme.LEICA -> clothShutter
        CameraBrandTheme.CANON, CameraBrandTheme.NIKON, CameraBrandTheme.FUJI, CameraBrandTheme.FUJI_X100,
        CameraBrandTheme.CONTAX, CameraBrandTheme.KODAK -> metalSLR
        CameraBrandTheme.HASSELBLAD -> mediumFormatLeaf
        CameraBrandTheme.POLAROID -> instantMotor
        CameraBrandTheme.RETRO_CCD -> compactDigital
    }

    fun profile(look: FilmLook): ShutterSoundProfile = profile(look.brandTheme)
}

data class WAVHeaderInfo(
    val audioFormat: Int,
    val channels: Int,
    val sampleRate: Int,
    val byteRate: Int,
    val blockAlign: Int,
    val bitsPerSample: Int,
    val dataByteCount: Int,
    val sampleCount: Int
) {
    val durationSeconds: Double get() = if (sampleRate > 0) sampleCount.toDouble() / sampleRate else 0.0
}

/** 외부 음원 없이 메모리에서 16-bit PCM 모노 WAV를 합성한다. */
object ShutterSoundSynthesizer {
    const val sampleRate = 44100
    const val bitsPerSample = 16
    const val channelCount = 1
    const val headerByteCount = 44

    // MARK: WAV Encoding

    fun encodeWAV(samples: ShortArray, sampleRate: Int = ShutterSoundSynthesizer.sampleRate): ByteArray {
        val channels = channelCount
        val bits = bitsPerSample
        val blockAlign = channels * bits / 8
        val byteRate = sampleRate * blockAlign
        val dataSize = samples.size * 2
        val out = ByteArrayOutputStream(headerByteCount + dataSize)

        fun writeASCII(text: String) { out.write(text.toByteArray(Charsets.US_ASCII)) }
        fun writeUInt32LE(value: Int) {
            out.write(value and 0xFF)
            out.write((value ushr 8) and 0xFF)
            out.write((value ushr 16) and 0xFF)
            out.write((value ushr 24) and 0xFF)
        }
        fun writeUInt16LE(value: Int) {
            out.write(value and 0xFF)
            out.write((value ushr 8) and 0xFF)
        }

        writeASCII("RIFF")
        writeUInt32LE(36 + dataSize)
        writeASCII("WAVE")
        writeASCII("fmt ")
        writeUInt32LE(16)
        writeUInt16LE(1)
        writeUInt16LE(channels)
        writeUInt32LE(sampleRate)
        writeUInt32LE(byteRate)
        writeUInt16LE(blockAlign)
        writeUInt16LE(bits)
        writeASCII("data")
        writeUInt32LE(dataSize)
        for (sample in samples) {
            val v = sample.toInt()
            out.write(v and 0xFF)
            out.write((v ushr 8) and 0xFF)
        }
        return out.toByteArray()
    }

    /** WAV 헤더를 검사한다. RIFF/WAVE/fmt/data가 아니면 null. */
    fun inspect(data: ByteArray): WAVHeaderInfo? {
        if (data.size < headerByteCount) return null
        fun ascii(start: Int, end: Int) = String(data, start, end - start, Charsets.US_ASCII)
        if (ascii(0, 4) != "RIFF" || ascii(8, 12) != "WAVE" || ascii(12, 16) != "fmt " || ascii(36, 40) != "data") return null
        fun uint32(offset: Int): Int =
            (data[offset].toInt() and 0xFF) or
                ((data[offset + 1].toInt() and 0xFF) shl 8) or
                ((data[offset + 2].toInt() and 0xFF) shl 16) or
                ((data[offset + 3].toInt() and 0xFF) shl 24)
        fun uint16(offset: Int): Int = (data[offset].toInt() and 0xFF) or ((data[offset + 1].toInt() and 0xFF) shl 8)

        val audioFormat = uint16(20)
        val channels = uint16(22)
        val sr = uint32(24)
        val byteRateValue = uint32(28)
        val blockAlign = uint16(32)
        val bps = uint16(34)
        val dataSize = uint32(40)
        if (audioFormat != 1 || channels <= 0 || sr <= 0 || bps != 16 || blockAlign != channels * 2) return null
        if (data.size < headerByteCount + dataSize) return null
        return WAVHeaderInfo(audioFormat, channels, sr, byteRateValue, blockAlign, bps, dataSize, dataSize / 2)
    }

    fun samples(fromWAV: ByteArray): ShortArray {
        val info = inspect(fromWAV) ?: return ShortArray(0)
        val result = ShortArray(info.sampleCount)
        var index = headerByteCount
        var i = 0
        while (index + 1 < headerByteCount + info.dataByteCount && i < result.size) {
            val low = fromWAV[index].toInt() and 0xFF
            val high = (fromWAV[index + 1].toInt() and 0xFF) shl 8
            result[i] = (low or high).toShort()
            index += 2
            i++
        }
        return result
    }

    fun peakAmplitude(inWAV: ByteArray): Int =
        samples(inWAV).maxOfOrNull { abs(it.toInt()) } ?: 0

    fun rmsAmplitude(inWAV: ByteArray): Double {
        val values = samples(inWAV)
        if (values.isEmpty()) return 0.0
        var sum = 0.0
        for (v in values) sum += v.toDouble() * v.toDouble()
        return sqrt(sum / values.size)
    }

    // MARK: Synthesis

    fun wavData(profile: ShutterSoundProfile): ByteArray = encodeWAV(int16Samples(profile))

    fun int16Samples(profile: ShutterSoundProfile): ShortArray {
        val duration = max(0.01, profile.durationSeconds)
        val count = max(1, (duration * sampleRate).roundToInt())
        val mix = DoubleArray(count)

        // 1) 기계식 임팩트: 묵직한 바디 성분 + 금속 클릭 + 노이즈 버스트
        profile.impactOffsets.forEachIndexed { impactIndex, offset ->
            val startSample = max(0, (offset * sampleRate).roundToInt())
            val amplitudeScale = if (impactIndex == 0) 1.0 else 0.78
            var n = startSample
            while (n < count) {
                val t = (n - startSample).toDouble() / sampleRate
                val decay = exp(-t / max(0.004, profile.impactDecay))
                if (decay < 0.0005 && t > profile.impactDecay * 4.0) break
                val body = sin(2.0 * Math.PI * profile.bodyHz * t)
                val click = sin(2.0 * Math.PI * profile.clickHz * t)
                val clickDecay = exp(-t / max(0.002, profile.impactDecay * 0.35))
                val secondRing = sin(2.0 * Math.PI * profile.clickHz * 1.52 * t) * 0.35 * clickDecay
                val noise = pseudoNoise(n, ((impactIndex + 1) * 7919).toLong()) * profile.noiseMix *
                    exp(-t / max(0.003, profile.impactDecay * 0.55))
                val sample = (body * 0.58 * decay + click * 0.42 * clickDecay + secondRing * 0.25 + noise * 0.34) * amplitudeScale
                mix[n] += sample
                n++
            }
        }

        // 2) 즉석 필름 배출 모터 (Polaroid SX-70): 저역 험 + 2배음 + 4행정 맥동
        val motorHz = profile.motorHz
        val motorStart = profile.motorStartSeconds
        val motorDuration = profile.motorDurationSeconds
        if (motorHz != null && motorStart != null && motorDuration != null && motorDuration > 0) {
            val startSample = max(0, (motorStart * sampleRate).roundToInt())
            val motorSamples = (motorDuration * sampleRate).roundToInt()
            val endSample = min(count, startSample + motorSamples)
            if (startSample < endSample) {
                var n = startSample
                while (n < endSample) {
                    val t = (n - startSample).toDouble() / sampleRate
                    val progress = t / motorDuration
                    val attack = min(1.0, t / 0.02)
                    val release = min(1.0, (motorDuration - t) / 0.06)
                    val wobble = 0.68 + 0.32 * sin(2.0 * Math.PI * 28.0 * t)
                    val hum = sin(2.0 * Math.PI * motorHz * t) +
                        0.42 * sin(2.0 * Math.PI * motorHz * 2.03 * t) +
                        0.18 * sin(2.0 * Math.PI * motorHz * 3.1 * t)
                    val hiss = pseudoNoise(n, 991L) * 0.10
                    mix[n] += (hum * 0.55 + hiss) * wobble * attack * release * profile.motorAmplitude * (1.0 - progress * 0.15)
                    n++
                }
            }
        }

        // 3) 페이드 아웃(클릭 방지) + 피크 정규화
        val fadeSamples = min(count / 4, (0.006 * sampleRate).toInt())
        if (fadeSamples > 0) {
            for (i in 0 until fadeSamples) {
                val gain = i.toDouble() / fadeSamples
                mix[count - 1 - i] *= gain
            }
        }
        val peak = mix.maxOfOrNull { abs(it) } ?: 0.0
        val gain = if (peak > 0.92) 0.92 / peak else 1.0
        return ShortArray(count) { i ->
            val value = max(-1.0, min(1.0, mix[i] * gain))
            (value * 32767.0).roundToInt().toShort()
        }
    }

    /** 결정적 의사 난수 (-1...1) — 같은 인덱스/시드면 항상 같은 값을 돌려준다. */
    private fun pseudoNoise(index: Int, seed: Long): Double {
        var x: Int = (index + (seed.toInt() * 2654435761L).toInt())
        x = x xor (x shl 13)
        x = x xor (x ushr 17)
        x = x xor (x shl 5)
        val normalized = (x and 0xFFFF).toDouble() / 32767.5 - 1.0
        return normalized
    }
}
