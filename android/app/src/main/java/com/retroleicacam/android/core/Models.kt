package com.retroleicacam.android.core

import kotlinx.serialization.Serializable
import kotlinx.serialization.decodeFromString
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json
import java.util.Calendar
import java.util.Date
import java.util.TimeZone
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.roundToInt
import kotlin.math.sqrt

// MARK: - Body Mode

/** 두 가지 바디 모드: 라이카 M/Q 계열 레인지파인더 감성과 2000년대 CCD 디카 감성. */
@Serializable
enum class BodyMode(val raw: String) {
    LEICA("leica"),
    CCD("ccd"),
    CANON("canon"),
    NIKON("nikon"),
    FUJI("fuji"),
    KODAK("kodak"),
    HASSELBLAD("hasselblad"),
    CONTAX("contax"),
    POLAROID("polaroid");

    val displayTitle: String
        get() = when (this) {
            LEICA -> "LEICA M"
            CCD -> "CCD 2004"
            CANON -> "CANON EOS"
            NIKON -> "NIKON FM"
            FUJI -> "FUJIFILM"
            KODAK -> "KODAK"
            HASSELBLAD -> "HASSELBLAD 500C/M"
            CONTAX -> "CONTAX T2"
            POLAROID -> "POLAROID SX-70"
        }

    val shortTitle: String
        get() = when (this) {
            LEICA -> "LEICA"
            CCD -> "CCD"
            CANON -> "CANON"
            NIKON -> "NIKON"
            FUJI -> "FUJI"
            KODAK -> "KODAK"
            HASSELBLAD -> "500C/M"
            CONTAX -> "CONTAX"
            POLAROID -> "SX-70"
        }

    /** 브랜드 모델 다이얼에 새기는 대표 카메라 모델명 (LEICA M6 · CANON AE-1 · NIKON FM2 …). */
    val dialTitle: String
        get() = when (this) {
            LEICA -> "LEICA M6"
            CCD -> "CCD 2004"
            CANON -> "CANON AE-1"
            NIKON -> "NIKON FM2"
            FUJI -> "FUJI X100"
            KODAK -> "KODAK GOLD"
            HASSELBLAD -> "HB 500C/M"
            CONTAX -> "CONTAX T2"
            POLAROID -> "SX-70"
        }

    val tagline: String
        get() = when (this) {
            LEICA -> "RANGEFINDER · BRIGHT FRAME LINES"
            CCD -> "DIGITAL COMPACT · 4:3"
            CANON -> "PORTRAIT WARM · IXY COMPACT"
            NIKON -> "CLASSIC COOL · VIVID SHARP"
            FUJI -> "CLASSIC CHROME · X100 EMERALD"
            KODAK -> "GOLD 200 · WARM GOLD FILM"
            HASSELBLAD -> "6×6 MEDIUM FORMAT · WAIST-LEVEL"
            CONTAX -> "CARL ZEISS T* · TITANIUM GOLD"
            POLAROID -> "INSTANT FILM · WHITE FRAME"
        }

    val defaultAspectRatio: AspectRatio
        get() = when (this) {
            LEICA -> AspectRatio.R3X2
            CCD -> AspectRatio.R4X3
            CANON -> AspectRatio.R4X3
            NIKON -> AspectRatio.R3X2
            FUJI -> AspectRatio.R3X2
            KODAK -> AspectRatio.R3X2
            HASSELBLAD -> AspectRatio.R1X1
            CONTAX -> AspectRatio.R3X2
            POLAROID -> AspectRatio.R1X1
        }

    val brandTheme: CameraBrandTheme
        get() = when (this) {
            LEICA -> CameraBrandTheme.LEICA
            CCD -> CameraBrandTheme.RETRO_CCD
            CANON -> CameraBrandTheme.CANON
            NIKON -> CameraBrandTheme.NIKON
            FUJI -> CameraBrandTheme.FUJI
            KODAK -> CameraBrandTheme.KODAK
            HASSELBLAD -> CameraBrandTheme.HASSELBLAD
            CONTAX -> CameraBrandTheme.CONTAX
            POLAROID -> CameraBrandTheme.POLAROID
        }
}

// MARK: - Presets

@Serializable
enum class LeicaPreset(val raw: String) {
    STD("STD"), VIV("VIV"), CHR("CHR"), MONO("MONO");

    val fullName: String
        get() = when (this) {
            STD -> "Natural Standard"
            VIV -> "Vivid Color"
            CHR -> "Classic Film"
            MONO -> "Leica Monochrom"
        }

    val shortKorean: String
        get() = when (this) {
            STD -> "자연 표준"
            VIV -> "선명 컬러"
            CHR -> "클래식 필름"
            MONO -> "모노크롬"
        }
}

@Serializable
enum class CCDPreset(val raw: String) {
    CCD2004("ccd2004"), SOFT_GLOW("softGlow"), COOL("cool");

    val displayTitle: String
        get() = when (this) {
            CCD2004 -> "CCD 2004"
            SOFT_GLOW -> "SOFT GLOW"
            COOL -> "COOL"
        }

    val wheelTitle: String
        get() = when (this) {
            CCD2004 -> "CCD '04"
            SOFT_GLOW -> "GLOW"
            COOL -> "COOL"
        }

    val shortKorean: String
        get() = when (this) {
            CCD2004 -> "바랜 시안·그린"
            SOFT_GLOW -> "은은한 블룸"
            COOL -> "싸이월드 쿨톤"
        }
}

@Serializable
enum class CanonPreset(val raw: String) {
    PORTRAIT("portrait"), IXY("ixy");

    val displayTitle: String
        get() = if (this == PORTRAIT) "캐논 웜" else "캐논 IXY"
    val wheelTitle: String
        get() = if (this == PORTRAIT) "WARM" else "IXY"
    val shortKorean: String
        get() = if (this == PORTRAIT) "화사한 피부톤" else "2000년대 캐논 디카"
    val filmLook: FilmLook
        get() = if (this == PORTRAIT) FilmLook.CANON_PORTRAIT else FilmLook.CANON_IXY
    val next: CanonPreset
        get() = entries[(ordinal + 1) % entries.size]
}

@Serializable
enum class NikonPreset(val raw: String) {
    CLASSIC("classic"), VIVID("vivid");

    val displayTitle: String
        get() = if (this == CLASSIC) "니콘 클래식" else "니콘 비비드"
    val wheelTitle: String
        get() = if (this == CLASSIC) "CLASSIC" else "VIVID"
    val shortKorean: String
        get() = if (this == CLASSIC) "깊은 하늘·묵직한 색" else "선명한 그린·샤프"
    val filmLook: FilmLook
        get() = if (this == CLASSIC) FilmLook.NIKON_CLASSIC else FilmLook.NIKON_VIVID
    val next: NikonPreset
        get() = entries[(ordinal + 1) % entries.size]
}

@Serializable
enum class FujiPreset(val raw: String) {
    CLASSIC_CHROME("classicChrome"), X100("x100");

    val displayTitle: String
        get() = if (this == CLASSIC_CHROME) "클래식 크롬" else "후지 X100"
    val wheelTitle: String
        get() = if (this == CLASSIC_CHROME) "CHROME" else "X100"
    val shortKorean: String
        get() = if (this == CLASSIC_CHROME) "에메랄드·실버 톤" else "청량한 시안·에메랄드"
    val filmLook: FilmLook
        get() = if (this == CLASSIC_CHROME) FilmLook.FUJI_CLASSIC_CHROME else FilmLook.FUJI_X100
    val next: FujiPreset
        get() = entries[(ordinal + 1) % entries.size]
}

@Serializable
enum class HasselbladPreset(val raw: String) {
    MEDIUM_FORMAT("mediumFormat");

    val displayTitle: String get() = "500C/M"
    val wheelTitle: String get() = "500C/M"
    val shortKorean: String get() = "6×6 중형 필름"
    val filmLook: FilmLook get() = FilmLook.HASSELBLAD_500
    val next: HasselbladPreset get() = MEDIUM_FORMAT
}

@Serializable
enum class ContaxPreset(val raw: String) {
    T_STAR("tStar");

    val displayTitle: String get() = "T2 · T*"
    val wheelTitle: String get() = "T*"
    val shortKorean: String get() = "칼자이스 T* · 90s 글로우"
    val filmLook: FilmLook get() = FilmLook.CONTAX_T2
    val next: ContaxPreset get() = T_STAR
}

@Serializable
enum class PolaroidPreset(val raw: String) {
    SX70("sx70");

    val displayTitle: String get() = "SX-70"
    val wheelTitle: String get() = "SX-70"
    val shortKorean: String get() = "빈티지 즉석필름"
    val filmLook: FilmLook get() = FilmLook.POLAROID_SX70
    val next: PolaroidPreset get() = SX70
}

@Serializable
enum class KodakPreset(val raw: String) {
    GOLD200("gold200");

    val displayTitle: String get() = "골드 200"
    val wheelTitle: String get() = "GOLD"
    val shortKorean: String get() = "골드 옐로우 필름"
    val filmLook: FilmLook get() = FilmLook.KODAK_GOLD200
    val next: KodakPreset get() = GOLD200
}

// MARK: - Aspect Ratio & Crop

@Serializable
enum class AspectRatio(val raw: String) {
    R4X3("4:3"), R3X2("3:2"), R1X1("1:1"), R16X9("16:9");

    val landscapeWidthToHeight: Double
        get() = when (this) {
            R4X3 -> 4.0 / 3.0
            R3X2 -> 3.0 / 2.0
            R1X1 -> 1.0
            R16X9 -> 16.0 / 9.0
        }

    val portraitWidthToHeight: Double get() = 1.0 / landscapeWidthToHeight

    fun displayAspect(isLandscape: Boolean): Double =
        if (isLandscape) landscapeWidthToHeight else portraitWidthToHeight

    fun effectiveWidthToHeight(imageWidth: Int, imageHeight: Int): Double =
        if (imageWidth >= imageHeight) landscapeWidthToHeight else 1.0 / landscapeWidthToHeight

    val next: AspectRatio get() = entries[(ordinal + 1) % entries.size]
}

data class PixelRect(val x: Int, val y: Int, val width: Int, val height: Int) {
    val maxX: Int get() = x + width
    val maxY: Int get() = y + height
    val area: Int get() = max(0, width) * max(0, height)
    fun contains(px: Int, py: Int): Boolean = px >= x && px < maxX && py >= y && py < maxY
}

object CropCalculator {
    /** 이미지 중앙에서 목표 비율에 맞춰 잘라낼 픽셀 영역을 계산한다. */
    fun centeredCropRect(imageWidth: Int, imageHeight: Int, aspect: AspectRatio): PixelRect {
        if (imageWidth <= 0 || imageHeight <= 0) {
            return PixelRect(0, 0, max(0, imageWidth), max(0, imageHeight))
        }
        val target = aspect.effectiveWidthToHeight(imageWidth, imageHeight)
        val current = imageWidth.toDouble() / imageHeight.toDouble()
        if (abs(current - target) < 0.0001) {
            return PixelRect(0, 0, imageWidth, imageHeight)
        }
        return if (current > target) {
            // 이미지가 목표보다 가로로 김 → 좌우를 크롭
            val newWidth = max(1, (imageHeight.toDouble() * target).roundToInt())
            val clamped = min(imageWidth, newWidth)
            val x = (imageWidth - clamped) / 2
            PixelRect(x, 0, clamped, imageHeight)
        } else {
            // 이미지가 목표보다 세로로 김 → 위아래를 크롭
            val newHeight = max(1, (imageWidth.toDouble() / target).roundToInt())
            val clamped = min(imageHeight, newHeight)
            val y = (imageHeight - clamped) / 2
            PixelRect(0, y, imageWidth, clamped)
        }
    }
}

// MARK: - Leica Focal Length

@Serializable
enum class LeicaFocalLength(val mm: Int) {
    MM28(28), MM35(35), MM50(50);

    val label: String get() = "${mm}mm"
    val aperture: String
        get() = when (this) {
            MM28 -> "f/2.0"
            MM35 -> "f/1.4"
            MM50 -> "f/2.0"
        }
    val apertureLCDText: String get() = aperture.replace("f/", "F")
    val lensName: String
        get() = when (this) {
            MM28 -> "SUMMICRON 28 f/2 ASPH."
            MM35 -> "SUMMILUX 35 f/1.4 ASPH."
            MM50 -> "APO-SUMMICRON 50 f/2 ASPH."
        }
    val frameLineInsetFraction: Double
        get() = when (this) {
            MM28 -> 0.055
            MM35 -> 0.115
            MM50 -> 0.185
        }
    val next: LeicaFocalLength get() = entries[(ordinal + 1) % entries.size]
}

// MARK: - Flash / Timer / Camera / Date Style

@Serializable
enum class FlashMode(val raw: String) {
    AUTO("auto"), ON("on"), OFF("off");

    val displayTitle: String
        get() = when (this) {
            AUTO -> "자동"
            ON -> "켜기"
            OFF -> "끄기"
        }
    val lcdText: String
        get() = when (this) {
            AUTO -> "AUTO"
            ON -> "ON"
            OFF -> "OFF"
        }
    val next: FlashMode get() = entries[(ordinal + 1) % entries.size]
}

/** 지속광 라이트(토치) ON/OFF — 후면 카메라에서만 동작한다. */
@Serializable
enum class TorchSetting(val raw: String) {
    OFF("off"), ON("on");

    val isOn: Boolean get() = this == ON
    val displayTitle: String get() = if (this == ON) "켜기" else "끄기"
    val lcdText: String get() = if (this == ON) "ON" else "OFF"
    val next: TorchSetting get() = if (this == ON) OFF else ON
}

@Serializable
enum class ShutterTimer(val raw: String) {
    OFF("off"), THREE("three"), TEN("ten");

    val seconds: Int
        get() = when (this) {
            OFF -> 0
            THREE -> 3
            TEN -> 10
        }
    val displayTitle: String
        get() = when (this) {
            OFF -> "끔"
            THREE -> "3초"
            TEN -> "10초"
        }
    val lcdText: String
        get() = when (this) {
            OFF -> "OFF"
            THREE -> "3s"
            TEN -> "10s"
        }
    val next: ShutterTimer get() = entries[(ordinal + 1) % entries.size]
}

@Serializable
enum class CameraPosition(val raw: String) { BACK("back"), FRONT("front") }

// MARK: - Physical Variable Aperture

@Serializable
enum class PhysicalAperture(val raw: String) {
    AUTO("AUTO"), F148("1.48"), F180("1.8"), F280("2.8"), F400("4.0");

    val fNumber: Double?
        get() = when (this) {
            AUTO -> null
            F148 -> 1.48
            F180 -> 1.8
            F280 -> 2.8
            F400 -> 4.0
        }
    val isAuto: Boolean get() = this == AUTO
    val lcdText: String
        get() = when (this) {
            AUTO -> "AUTO"
            F148 -> "f/1.48"
            F180 -> "f/1.8"
            F280 -> "f/2.8"
            F400 -> "f/4.0"
        }
    val shortTitle: String get() = lcdText
    val apertureLabel: String get() = lcdText
    val displayTitle: String
        get() = when (this) {
            AUTO -> "AUTO (자동 조리개)"
            F148 -> "f/1.48 (18 Pro 최대 개방)"
            F180 -> "f/1.8"
            F280 -> "f/2.8"
            F400 -> "f/4.0"
        }
    val suggestedBokehFallback: ApertureBlur
        get() = when (this) {
            AUTO -> ApertureBlur.OFF
            F148 -> ApertureBlur.F14
            F180 -> ApertureBlur.F20
            F280 -> ApertureBlur.F28
            F400 -> ApertureBlur.F40
        }
    val next: PhysicalAperture get() = entries[(ordinal + 1) % entries.size]

    companion object {
        val iPhone18ProStops: List<PhysicalAperture> get() = listOf(F148, F180, F280, F400)
        fun matching(fNumbers: List<Double>, tolerance: Double = 0.03): List<PhysicalAperture> =
            iPhone18ProStops.filter { stop ->
                val f = stop.fNumber ?: return@filter false
                fNumbers.any { abs(it - f) <= tolerance }
            }
    }
}

// MARK: - Optical Zoom (0.5x ~ 8x)

@Serializable
enum class OpticalZoomLevel(val raw: String) {
    X05("0.5x"), X1("1x"), X2("2x"), X4("4x"), X8("8x");

    val zoomFactor: Double
        get() = when (this) {
            X05 -> 0.5
            X1 -> 1.0
            X2 -> 2.0
            X4 -> 4.0
            X8 -> 8.0
        }
    val focalLengthMM: Int
        get() = when (this) {
            X05 -> 13
            X1 -> 24
            X2 -> 48
            X4 -> 100
            X8 -> 200
        }
    val focalLabel: String get() = "${focalLengthMM}mm"
    val lensName: String
        get() = when (this) {
            X05 -> "ULTRA WIDE 13 f/2.2"
            X1 -> "FUSION MAIN 24 f/1.48"
            X2 -> "FUSION MAIN 48 f/1.48"
            X4 -> "TELEPHOTO 100 f/2.8"
            X8 -> "TELEPHOTO 200 f/2.8"
        }
    val defaultApertureLabel: String
        get() = when (this) {
            X05 -> "f/2.2"
            X1, X2 -> "f/1.48"
            X4, X8 -> "f/2.8"
        }
    val usesUltraWide: Boolean get() = this == X05
    val usesTelephoto: Boolean get() = this == X4 || this == X8
    val supportsPhysicalVariableAperture: Boolean get() = this == X1
    val next: OpticalZoomLevel get() = entries[(ordinal + 1) % entries.size]

    companion object {
        fun nearest(zoomFactor: Double): OpticalZoomLevel =
            entries.minByOrNull { abs(it.zoomFactor - zoomFactor) } ?: X1
        fun availableLevels(minZoom: Double, maxZoom: Double): List<OpticalZoomLevel> =
            entries.filter { it.zoomFactor >= minZoom - 0.001 && it.zoomFactor <= maxZoom + 0.001 }
    }
}

object OpticalZoomMapping {
    fun resolvedZoomFactor(
        level: OpticalZoomLevel,
        switchOverFactors: List<Double>,
        minZoom: Double,
        maxZoom: Double
    ): Double {
        val clamped = min(maxZoom, max(minZoom, level.zoomFactor))
        if (clamped <= 1.0 || switchOverFactors.isEmpty()) return clamped
        val nearest = switchOverFactors.minByOrNull { abs(it - clamped) } ?: clamped
        return if (abs(nearest - clamped) <= clamped * 0.12) min(maxZoom, max(minZoom, nearest)) else clamped
    }
}

// MARK: - Manual Exposure

@Serializable
enum class ExposureControlMode(val raw: String) {
    AUTO("AUTO"), MANUAL("M");

    val displayTitle: String get() = if (this == AUTO) "AUTO" else "MANUAL"
    val lcdText: String get() = raw
    val next: ExposureControlMode get() = if (this == AUTO) MANUAL else AUTO
}

object ManualExposure {
    const val minimumShutterSeconds: Double = 1.0 / 4000.0
    const val maximumShutterSeconds: Double = 1.0 / 2.0
    const val minimumISO: Double = 50.0
    const val maximumISO: Double = 3200.0

    val shutterStops: List<Double> = listOf(
        1.0 / 4000.0, 1.0 / 2000.0, 1.0 / 1000.0, 1.0 / 500.0, 1.0 / 250.0, 1.0 / 125.0,
        1.0 / 60.0, 1.0 / 30.0, 1.0 / 15.0, 1.0 / 8.0, 1.0 / 4.0, 1.0 / 2.0
    )

    val isoStops: List<Double> = listOf(
        50.0, 64.0, 80.0, 100.0, 125.0, 160.0, 200.0, 250.0, 320.0, 400.0, 500.0, 640.0,
        800.0, 1000.0, 1250.0, 1600.0, 2000.0, 2500.0, 3200.0
    )

    fun clampedShutter(seconds: Double): Double {
        if (!seconds.isFinite() || seconds <= 0) return 1.0 / 125.0
        return min(maximumShutterSeconds, max(minimumShutterSeconds, seconds))
    }

    fun clampedISO(iso: Double): Double {
        if (!iso.isFinite() || iso <= 0) return 200.0
        return min(maximumISO, max(minimumISO, iso))
    }

    fun snappedShutter(seconds: Double): Double {
        val clamped = clampedShutter(seconds)
        return shutterStops.minByOrNull { abs(it - clamped) } ?: clamped
    }

    fun snappedISO(iso: Double): Double {
        val clamped = clampedISO(iso)
        return isoStops.minByOrNull { abs(it - clamped) } ?: clamped
    }

    fun steppedShutter(seconds: Double, direction: Int): Double {
        val current = snappedShutter(seconds)
        val index = shutterStops.indexOfFirst { abs(it - current) < 0.0001 }
        if (index < 0) return current
        return shutterStops[min(shutterStops.size - 1, max(0, index + direction))]
    }

    fun steppedISO(iso: Double, direction: Int): Double {
        val current = snappedISO(iso)
        val index = isoStops.indexOfFirst { abs(it - current) < 0.05 }
        if (index < 0) return current
        return isoStops[min(isoStops.size - 1, max(0, index + direction))]
    }

    fun stopLabel(seconds: Double): String {
        val denominator = (1.0 / max(seconds, 0.0000001)).roundToInt()
        if (denominator == 1) return "1s"
        return "1/${max(1, denominator)}s"
    }

    fun shutterLabel(seconds: Double): String {
        val clamped = clampedShutter(seconds)
        val nearest = shutterStops.minByOrNull { abs(it - clamped) }
        if (nearest != null && abs(nearest - clamped) <= nearest * 0.12) {
            return stopLabel(nearest)
        }
        if (clamped >= 0.5) return String.format("%.1fs", clamped)
        val denominator = max(1, (1.0 / clamped).roundToInt())
        return "1/${denominator}s"
    }

    fun isoLabel(iso: Double): String = "ISO ${clampedISO(iso).roundToInt()}"
}

data class LiveExposureReading(val iso: Double, val shutterSeconds: Double, val isManual: Boolean = false) {
    val isoText: String get() = ManualExposure.isoLabel(iso)
    val shutterText: String get() = ManualExposure.shutterLabel(shutterSeconds)
}

// MARK: - High Resolution Capture

@Serializable
enum class PhotoResolution(val raw: String) {
    MP12("12MP"), MP24("24MP"), MP48("48MP");

    val shortTitle: String get() = raw
    val megapixels: Double
        get() = when (this) {
            MP12 -> 12.0
            MP24 -> 24.0
            MP48 -> 48.0
        }
    val next: PhotoResolution get() = entries[(ordinal + 1) % entries.size]

    fun nextClamped(maxMegapixels: Double): PhotoResolution {
        val options = entries.filter { it.megapixels <= max(1.0, maxMegapixels) + 0.5 }
        if (options.isEmpty()) return MP12
        val currentIndex = options.indexOf(this)
        if (currentIndex < 0) return options.last()
        return options[(currentIndex + 1) % options.size]
    }
}

data class PhotoDimensions(val width: Int, val height: Int) {
    val pixelCount: Int get() = max(0, width) * max(0, height)
    val megapixels: Double get() = pixelCount / 1_000_000.0
}

object PhotoResolutionPolicy {
    fun clamped(desired: PhotoResolution, maxSupportedMegapixels: Double): PhotoResolution {
        val maxMP = max(1.0, maxSupportedMegapixels)
        if (desired.megapixels <= maxMP + 0.5) return desired
        return PhotoResolution.entries.lastOrNull { it.megapixels <= maxMP + 0.5 } ?: PhotoResolution.MP12
    }

    fun selectDimensions(desired: PhotoResolution, from: List<PhotoDimensions>): PhotoDimensions? {
        val candidates = from.filter { it.width > 0 && it.height > 0 }
        if (candidates.isEmpty()) return null
        val target = desired.megapixels
        return candidates.minWithOrNull(compareBy<PhotoDimensions> { abs(it.megapixels - target) }.thenBy { it.pixelCount })
    }
}

// MARK: - Real-time Luminance Histogram (32 bins)

class LuminanceHistogram(bins: List<Double>, val sampleCount: Int) {
    val bins: List<Double>

    init {
        this.bins = when {
            bins.size < BIN_COUNT -> bins + List(BIN_COUNT - bins.size) { 0.0 }
            bins.size > BIN_COUNT -> bins.take(BIN_COUNT)
            else -> bins
        }
    }

    val peak: Double get() = bins.maxOrNull() ?: 0.0
    val displayHeights: List<Double>
        get() {
            val p = peak
            if (p <= 1e-9) return List(BIN_COUNT) { 0.0 }
            return bins.map { min(1.0, it / p) }
        }
    val peakBinIndex: Int?
        get() {
            val p = peak
            if (p <= 1e-9) return null
            return bins.indexOfFirst { abs(it - p) < 1e-12 }.takeIf { it >= 0 }
        }

    override fun equals(other: Any?): Boolean =
        other is LuminanceHistogram && bins == other.bins && sampleCount == other.sampleCount

    override fun hashCode(): Int = 31 * bins.hashCode() + sampleCount

    override fun toString(): String = "LuminanceHistogram(sampleCount=$sampleCount, peak=$peak)"

    companion object {
        const val BIN_COUNT = 32
        val EMPTY = LuminanceHistogram(List(BIN_COUNT) { 0.0 }, 0)
    }
}

object HistogramCalculator {
    const val binCount: Int = LuminanceHistogram.BIN_COUNT

    fun binIndex(luminance: Double, count: Int = binCount): Int {
        if (count <= 0) return 0
        val clamped = min(1.0, max(0.0, luminance))
        return min(count - 1, (clamped * count).toInt())
    }

    /** Rec.709 휘도 Y' = 0.2126R + 0.7152G + 0.0722B */
    fun luminance(r: Double, g: Double, b: Double): Double =
        min(1.0, max(0.0, 0.2126 * r + 0.7152 * g + 0.0722 * b))

    fun computeFromLuminances(luminances: List<Double>): LuminanceHistogram {
        if (luminances.isEmpty()) return LuminanceHistogram.EMPTY
        val bins = DoubleArray(binCount)
        for (luma in luminances) bins[binIndex(luma)] += 1.0
        val total = luminances.size.toDouble()
        return LuminanceHistogram(bins.map { it / total }, luminances.size)
    }

    /** BGRA 바이트에서 stride 샘플링으로 32빈 휘도 히스토그램을 계산한다. */
    fun computeFromBGRA(
        bytes: ByteArray,
        width: Int,
        height: Int,
        bytesPerRow: Int,
        sampleStride: Int = 8
    ): LuminanceHistogram {
        if (width <= 0 || height <= 0 || bytesPerRow < width * 4) return LuminanceHistogram.EMPTY
        val stride = max(1, sampleStride)
        val bins = DoubleArray(binCount)
        var samples = 0
        var y = 0
        while (y < height) {
            val rowOffset = y * bytesPerRow
            var x = 0
            while (x < width) {
                val p = rowOffset + x * 4
                val b = (bytes[p].toInt() and 0xFF) / 255.0
                val g = (bytes[p + 1].toInt() and 0xFF) / 255.0
                val r = (bytes[p + 2].toInt() and 0xFF) / 255.0
                bins[binIndex(luminance(r, g, b))] += 1.0
                samples++
                x += stride
            }
            y += stride
        }
        if (samples == 0) return LuminanceHistogram.EMPTY
        val total = samples.toDouble()
        return LuminanceHistogram(bins.map { it / total }, samples)
    }

    /** YUV_420_888 플레인(Y)에서 stride 샘플링으로 32빈 휘도 히스토그램을 계산한다. */
    fun computeFromLumaPlane(
        yBytes: ByteArray,
        width: Int,
        height: Int,
        rowStride: Int,
        pixelStride: Int = 1,
        sampleStride: Int = 16
    ): LuminanceHistogram {
        if (width <= 0 || height <= 0) return LuminanceHistogram.EMPTY
        val stride = max(1, sampleStride)
        val bins = DoubleArray(binCount)
        var samples = 0
        var y = 0
        while (y < height) {
            val rowOffset = y * rowStride
            var x = 0
            while (x < width) {
                val idx = rowOffset + x * pixelStride
                if (idx < yBytes.size) {
                    val luma = (yBytes[idx].toInt() and 0xFF) / 255.0
                    bins[binIndex(luma)] += 1.0
                    samples++
                }
                x += stride
            }
            y += stride
        }
        if (samples == 0) return LuminanceHistogram.EMPTY
        val total = samples.toDouble()
        return LuminanceHistogram(bins.map { it / total }, samples)
    }
}

// MARK: - Interface Orientation & Focus Mapping

enum class InterfaceOrientation(val raw: String) {
    PORTRAIT("portrait"), LANDSCAPE_LEFT("landscapeLeft"), LANDSCAPE_RIGHT("landscapeRight");

    val isLandscape: Boolean get() = this != PORTRAIT
    val videoRotationAngle: Double
        get() = when (this) {
            PORTRAIT -> 90.0
            LANDSCAPE_LEFT -> 0.0
            LANDSCAPE_RIGHT -> 180.0
        }
}

data class NormalizedPoint(val x: Double, val y: Double) {
    val clamped: NormalizedPoint
        get() = NormalizedPoint(min(1.0, max(0.0, x)), min(1.0, max(0.0, y)))
}

object FocusPointMapper {
    fun devicePoint(fromViewPoint: NormalizedPoint, orientation: InterfaceOrientation, position: CameraPosition): NormalizedPoint {
        val viewX = min(1.0, max(0.0, fromViewPoint.x))
        val viewY = min(1.0, max(0.0, fromViewPoint.y))
        val sensorX = if (position == CameraPosition.FRONT) 1.0 - viewX else viewX
        val sensorY = viewY
        val mapped = when (orientation) {
            InterfaceOrientation.PORTRAIT -> NormalizedPoint(sensorY, 1.0 - sensorX)
            InterfaceOrientation.LANDSCAPE_LEFT -> NormalizedPoint(sensorX, sensorY)
            InterfaceOrientation.LANDSCAPE_RIGHT -> NormalizedPoint(1.0 - sensorX, 1.0 - sensorY)
        }
        return mapped.clamped
    }
}

@Serializable
enum class DateStampYearStyle(val raw: String) {
    CURRENT("current"), RETRO_2004("retro2004");

    val displayTitle: String get() = if (this == CURRENT) "올해" else "2004"
    val next: DateStampYearStyle get() = if (this == CURRENT) RETRO_2004 else CURRENT
}

// MARK: - Exposure Dial (-2.0 ... +2.0, 1/3 stop)

object ExposureDial {
    const val minimumEV: Double = -2.0
    const val maximumEV: Double = 2.0
    const val thirdStop: Double = 1.0 / 3.0

    val stops: List<Double> = (-6..6).map { step ->
        val raw = step / 3.0
        (raw * 100.0).roundToInt() / 100.0
    }

    fun clamped(ev: Double): Double = min(maximumEV, max(minimumEV, ev))

    fun snapped(ev: Double): Double {
        val clampedValue = clamped(ev)
        return stops.minByOrNull { abs(it - clampedValue) } ?: 0.0
    }

    fun gain(ev: Double): Double = 2.0.pow(clamped(ev))

    fun label(ev: Double): String {
        val value = clamped(ev)
        if (abs(value) < 0.005) return "EV 0.0"
        val sign = if (value > 0) "+" else "-"
        return String.format("EV %s%.1f", sign, abs(value))
    }

    fun step(ev: Double, direction: Int): Double {
        val current = snapped(ev)
        val index = stops.indexOfFirst { abs(it - current) < 0.0001 }
        if (index < 0) return current
        return stops[min(stops.size - 1, max(0, index + direction))]
    }

    fun normalizedPosition(ev: Double): Double = (clamped(ev) - minimumEV) / (maximumEV - minimumEV)

    fun evForNormalizedPosition(position: Double): Double {
        val clampedPosition = min(1.0, max(0.0, position))
        val raw = minimumEV + clampedPosition * (maximumEV - minimumEV)
        return snapped(raw)
    }
}

// MARK: - Simulated Aperture Out-of-Focus

@Serializable
enum class ApertureBlur(val raw: String) {
    OFF("off"), F14("f14"), F20("f20"), F28("f28"), F40("f40"), F80("f80");

    val fNumber: Double?
        get() = when (this) {
            OFF -> null
            F14 -> 1.4
            F20 -> 2.0
            F28 -> 2.8
            F40 -> 4.0
            F80 -> 8.0
        }
    val lcdText: String
        get() = when (this) {
            OFF -> "F--"
            F14 -> "F1.4"
            F20 -> "F2.0"
            F28 -> "F2.8"
            F40 -> "F4.0"
            F80 -> "F8.0"
        }
    val shortTitle: String get() = if (this == OFF) "OFF" else lcdText
    val apertureLabel: String get() = fNumber?.let { String.format("f/%.1f", it) } ?: "OFF"
    val displayTitle: String
        get() = when (this) {
            OFF -> "OFF (원본)"
            F14 -> "F1.4 (강한 아웃포커싱)"
            F20 -> "F2.0 (인물)"
            F28 -> "F2.8 (스냅)"
            F40 -> "F4.0 (선명)"
            F80 -> "F8.0 (전체 또렷)"
        }
    val blurStrength: Double
        get() {
            val f = fNumber ?: return 0.0
            if (f >= 8.0 || f <= 0.0) return 0.0
            val reference = 1.0 / 1.4 - 1.0 / 8.0
            val raw = (1.0 / f - 1.0 / 8.0) / reference
            return min(1.0, max(0.0, raw))
        }
    val blurRadiusFraction: Double get() = blurStrength * MAX_BLUR_RADIUS_FRACTION
    fun blurRadius(minSide: Float): Float = max(0f, minSide) * blurRadiusFraction.toFloat()
    val next: ApertureBlur get() = entries[(ordinal + 1) % entries.size]

    companion object {
        const val MAX_BLUR_RADIUS_FRACTION: Double = 0.024
    }
}

// MARK: - Simulated DSLR Exposure Readout

data class DslrExposureReadout(
    val bodyBadgeText: String,
    val shutterText: String,
    val apertureText: String,
    val isoText: String,
    val evText: String,
    val ratioText: String,
    val filterText: String,
    val focalText: String = ""
)

object FakeExposureMeter {
    val shutterStops: List<String> = listOf(
        "1/2000s", "1/1000s", "1/500s", "1/250s", "1/125s",
        "1/60s", "1/30s", "1/15s", "1/8s", "1/4s", "1/2s", "1s"
    )
    const val baseShutterIndex = 4

    fun shutterTextForEV(ev: Double): String {
        val offset = (ExposureDial.clamped(ev) * 2.0).roundToInt()
        val index = min(shutterStops.size - 1, max(0, baseShutterIndex + offset))
        return shutterStops[index]
    }

    fun apertureText(settings: RetroSettings, physicalApertureSupported: Boolean = true): String {
        if (settings.physicalAperture != PhysicalAperture.AUTO) {
            val effectiveSupport = physicalApertureSupported && settings.zoomLevel.supportsPhysicalVariableAperture
            if (effectiveSupport) return "PHYS ${settings.physicalAperture.lcdText}"
            if (settings.apertureBlur != ApertureBlur.OFF) return "SIM ${settings.apertureBlur.lcdText}"
            return "SIM ${settings.physicalAperture.suggestedBokehFallback.lcdText}"
        }
        if (settings.apertureBlur != ApertureBlur.OFF) return "SIM ${settings.apertureBlur.lcdText}"
        return when (settings.bodyMode) {
            BodyMode.LEICA -> settings.focalLength.apertureLCDText
            BodyMode.CCD -> "F2.8"
            BodyMode.CANON -> "F2.8"
            BodyMode.NIKON -> "F2.0"
            BodyMode.FUJI -> if (settings.fujiPreset == FujiPreset.X100) "F2.0" else "F2.8"
            BodyMode.KODAK -> "F2.8"
            BodyMode.HASSELBLAD -> "F2.8"
            BodyMode.CONTAX -> "F2.8"
            BodyMode.POLAROID -> "F8.0"
        }
    }

    fun isoText(settings: RetroSettings): String = when (settings.bodyMode) {
        BodyMode.LEICA -> if (settings.focalLength == LeicaFocalLength.MM35 && settings.exposureEV >= 1.0) "ISO 100" else "ISO 200"
        BodyMode.CCD -> "ISO 100"
        BodyMode.CANON -> "ISO 100"
        BodyMode.NIKON -> "ISO 200"
        BodyMode.FUJI -> if (settings.fujiPreset == FujiPreset.X100) "ISO 400" else "ISO 200"
        BodyMode.KODAK -> "ISO 200"
        BodyMode.HASSELBLAD -> "ISO 100"
        BodyMode.CONTAX -> "ISO 200"
        BodyMode.POLAROID -> "ISO 100"
    }

    fun readout(
        settings: RetroSettings,
        liveExposure: LiveExposureReading? = null,
        physicalApertureSupported: Boolean = true
    ): DslrExposureReadout {
        val shutter: String
        val iso: String
        if (liveExposure != null) {
            shutter = ManualExposure.shutterLabel(liveExposure.shutterSeconds)
            iso = ManualExposure.isoLabel(liveExposure.iso)
        } else if (settings.exposureMode == ExposureControlMode.MANUAL) {
            shutter = ManualExposure.shutterLabel(settings.manualShutterSeconds)
            iso = ManualExposure.isoLabel(settings.manualISO)
        } else {
            shutter = shutterTextForEV(settings.exposureEV)
            iso = isoText(settings)
        }
        return DslrExposureReadout(
            bodyBadgeText = settings.bodyMode.displayTitle,
            shutterText = shutter,
            apertureText = apertureText(settings, physicalApertureSupported),
            isoText = iso,
            evText = ExposureDial.label(settings.exposureEV),
            ratioText = settings.aspectRatio.raw,
            filterText = settings.activePresetTitle,
            focalText = settings.zoomLevel.focalLabel
        )
    }
}

// MARK: - Color Math

data class RGBTriple(val r: Double, val g: Double, val b: Double) {
    companion object {
        val ZERO = RGBTriple(0.0, 0.0, 0.0)
    }
}

data class ColorMatrix3x4(
    val red: RGBTriple,
    val green: RGBTriple,
    val blue: RGBTriple,
    val offset: RGBTriple = RGBTriple.ZERO
) {
    fun apply(r: Double, g: Double, b: Double): RGBTriple = RGBTriple(
        red.r * r + red.g * g + red.b * b + offset.r,
        green.r * r + green.g * g + green.b * b + offset.g,
        blue.r * r + blue.g * g + blue.b * b + offset.b
    )

    val isGrayscale: Boolean
        get() {
            val eps = 1e-9
            return abs(red.r - green.r) < eps && abs(red.r - blue.r) < eps &&
                abs(red.g - green.g) < eps && abs(red.g - blue.g) < eps &&
                abs(red.b - green.b) < eps && abs(red.b - blue.b) < eps &&
                abs(offset.r - offset.g) < eps && abs(offset.r - offset.b) < eps
        }

    fun scaled(scalar: Double): ColorMatrix3x4 = ColorMatrix3x4(
        red = RGBTriple(red.r * scalar, red.g * scalar, red.b * scalar),
        green = RGBTriple(green.r * scalar, green.g * scalar, green.b * scalar),
        blue = RGBTriple(blue.r * scalar, blue.g * scalar, blue.b * scalar),
        offset = RGBTriple(offset.r * scalar, offset.g * scalar, offset.b * scalar)
    )

    companion object {
        val IDENTITY = ColorMatrix3x4(
            red = RGBTriple(1.0, 0.0, 0.0),
            green = RGBTriple(0.0, 1.0, 0.0),
            blue = RGBTriple(0.0, 0.0, 1.0)
        )
    }
}

// MARK: - Filter Parameters

data class FilterParameters(
    val id: String,
    val displayName: String,
    val matrix: ColorMatrix3x4,
    val saturation: Double = 1.0,
    val contrast: Double = 1.0,
    val brightnessOffset: Double = 0.0,
    val shadowTint: RGBTriple = RGBTriple.ZERO,
    val shadowTintStrength: Double = 0.0,
    val highlightTint: RGBTriple = RGBTriple.ZERO,
    val highlightTintStrength: Double = 0.0,
    val bloomIntensity: Double = 0.0,
    val bloomRadiusPercent: Double = 0.0,
    val halationIntensity: Double = 0.0,
    val vignetteIntensity: Double = 0.0,
    val grainStrength: Double = 0.0,
    val exposureEV: Double = 0.0,
    val isMonochrome: Boolean = false
) {
    /** 픽셀 하나(0...1 sRGB 값)에 필터 파이프라인 전체를 적용한다. */
    fun applyPixel(r: Double, g: Double, b: Double): RGBTriple {
        val gain = ExposureDial.gain(exposureEV)
        var color = clampRGB(matrix.apply(r * gain, g * gain, b * gain))

        if (abs(saturation - 1.0) > 1e-9) {
            val y = luma(color.r, color.g, color.b)
            color = clampRGB(
                RGBTriple(
                    y + (color.r - y) * saturation,
                    y + (color.g - y) * saturation,
                    y + (color.b - y) * saturation
                )
            )
        }

        if (abs(contrast - 1.0) > 1e-9 || abs(brightnessOffset) > 1e-9) {
            color = clampRGB(
                RGBTriple(
                    (color.r - 0.5) * contrast + 0.5 + brightnessOffset,
                    (color.g - 0.5) * contrast + 0.5 + brightnessOffset,
                    (color.b - 0.5) * contrast + 0.5 + brightnessOffset
                )
            )
        }

        if (shadowTintStrength > 1e-9 || highlightTintStrength > 1e-9) {
            val y = luma(color.r, color.g, color.b)
            val shadowWeight = (1.0 - y) * (1.0 - y) * shadowTintStrength
            val highlightWeight = y * y * highlightTintStrength
            color = RGBTriple(
                color.r + shadowTint.r * shadowWeight + highlightTint.r * highlightWeight,
                color.g + shadowTint.g * shadowWeight + highlightTint.g * highlightWeight,
                color.b + shadowTint.b * shadowWeight + highlightTint.b * highlightWeight
            )
        }

        return clampRGB(color)
    }

    fun applyPixel(r: Double, g: Double, b: Double, intensity: Double): RGBTriple {
        val filtered = applyPixel(r, g, b)
        return FilterIntensity.blend(RGBTriple(r, g, b), filtered, intensity)
    }

    companion object {
        fun luma(r: Double, g: Double, b: Double): Double = 0.299 * r + 0.587 * g + 0.114 * b
        private fun clamp01(v: Double): Double = min(1.0, max(0.0, v))
        private fun clampRGB(c: RGBTriple): RGBTriple = RGBTriple(clamp01(c.r), clamp01(c.g), clamp01(c.b))
    }
}

// MARK: - Filter Intensity Blending (0~100%)

object FilterIntensity {
    fun clamped(value: Double): Double {
        if (!value.isFinite()) return 1.0
        return min(1.0, max(0.0, value))
    }

    fun blend(original: RGBTriple, filtered: RGBTriple, intensity: Double): RGBTriple {
        val t = clamped(intensity)
        val inv = 1.0 - t
        return RGBTriple(
            min(1.0, max(0.0, original.r * inv + filtered.r * t)),
            min(1.0, max(0.0, original.g * inv + filtered.g * t)),
            min(1.0, max(0.0, original.b * inv + filtered.b * t))
        )
    }
}

// MARK: - Camera Brand UI Themes

/** 브랜드별 바디 질감(스킨) — 매트 블랙 가죽 · 실버 크롬 · 샴페인 티타늄 · 브라운 가죽 등. */
enum class BodySkin(val raw: String, val koreanName: String) {
    BLACK_LEATHER("blackLeather", "매트 블랙 가죽"),
    SILVER_CHROME("silverChrome", "실버 크롬"),
    GUNMETAL_TITANIUM("gunmetalTitanium", "건메탈 티타늄"),
    EMERALD_LEATHER("emeraldLeather", "에메랄드 가죽"),
    GOLD_LEATHER("goldLeather", "골드 가죽"),
    CCD_SILVER("ccdSilver", "실버 CCD"),
    CHROME_MEDIUM("chromeMedium", "크롬 미디엄포맷"),
    CHAMPAGNE_TITANIUM("champagneTitanium", "샴페인 티타늄"),
    BROWN_LEATHER("brownLeather", "브라운 가죽");

    val usesLeatherTexture: Boolean
        get() = this == BLACK_LEATHER || this == EMERALD_LEATHER || this == GOLD_LEATHER || this == BROWN_LEATHER

    val usesBrushedMetal: Boolean
        get() = this == SILVER_CHROME || this == GUNMETAL_TITANIUM || this == CHAMPAGNE_TITANIUM || this == CCD_SILVER || this == CHROME_MEDIUM
}

/** 브랜드 시그니처 스트라이프 (라이카 레드 라인 · 캐논 레드 · 니콘 옐로우 · 폴라로이드 레인보우 …). */
enum class BrandStripe(val raw: String) {
    LEICA_RED_LINE("leicaRedLine"),
    CANON_RED("canonRed"),
    NIKON_YELLOW("nikonYellow"),
    FUJI_EMERALD("fujiEmerald"),
    KODAK_GOLD("kodakGold"),
    CCD_BLUE("ccdBlue"),
    HASSELBLAD_SILVER("hasselbladSilver"),
    CONTAX_GOLD("contaxGold"),
    POLAROID_RAINBOW("polaroidRainbow")
}

/** 브랜드별 셔터 버튼 디자인. */
enum class ShutterStyle(val raw: String) {
    LEICA_RED_DOT("leicaRedDot"),
    CANON_RED_RING("canonRedRing"),
    NIKON_BLACK_DOME("nikonBlackDome"),
    FUJI_EMERALD("fujiEmerald"),
    KODAK_GOLD("kodakGold"),
    CCD_BLUE("ccdBlue"),
    HASSELBLAD_CHROME("hasselbladChrome"),
    CONTAX_GOLD("contaxGold"),
    POLAROID_RED("polaroidRed")
}

/** 브랜드별 뷰파인더 프레임 가이드. */
enum class FinderGuide(val raw: String) {
    LEICA_RANGEFINDER("leicaRangefinder"),
    CANON_AE_SCALE("canonAeScale"),
    NIKON_SPLIT_METER("nikonSplitMeter"),
    FUJI_X100_FRAME("fujiX100Frame"),
    KODAK_FRAME("kodakFrame"),
    CCD_FRAME("ccdFrame"),
    HASSELBLAD_WAIST_LEVEL("hasselbladWaistLevel"),
    CONTAX_FRAME("contaxFrame"),
    POLAROID_SQUARE("polaroidSquare")
}

enum class CameraBrandTheme(val raw: String) {
    LEICA("leica"), CANON("canon"), NIKON("nikon"), FUJI("fuji"), FUJI_X100("fujiX100"),
    KODAK("kodak"), RETRO_CCD("retroCCD"), HASSELBLAD("hasselblad"), CONTAX("contax"), POLAROID("polaroid");

    val brandName: String
        get() = when (this) {
            LEICA -> "LEICA M"
            CANON -> "CANON EOS / IXY"
            NIKON -> "NIKON FM / Z"
            FUJI -> "FUJIFILM"
            FUJI_X100 -> "FUJIFILM X100"
            KODAK -> "KODAK"
            RETRO_CCD -> "CCD 2004"
            HASSELBLAD -> "HASSELBLAD 500C/M"
            CONTAX -> "CONTAX T2"
            POLAROID -> "POLAROID SX-70"
        }

    val shortBadge: String
        get() = when (this) {
            LEICA -> "LEICA M"
            CANON -> "CANON"
            NIKON -> "NIKON"
            FUJI -> "FUJIFILM"
            FUJI_X100 -> "X100"
            KODAK -> "KODAK"
            RETRO_CCD -> "CCD 2004"
            HASSELBLAD -> "500C/M"
            CONTAX -> "CONTAX T2"
            POLAROID -> "SX-70"
        }

    val bodyHex: Int
        get() = when (this) {
            LEICA -> 0x0B0B0C; CANON -> 0x14151A; NIKON -> 0x101112; FUJI -> 0x0E1211
            FUJI_X100 -> 0x101312; KODAK -> 0x14110B; RETRO_CCD -> 0x11141A
            HASSELBLAD -> 0x101211; CONTAX -> 0x1A1710; POLAROID -> 0x241A12
        }

    val panelHex: Int
        get() = when (this) {
            LEICA -> 0x2A2B2E; CANON -> 0x2B2C30; NIKON -> 0x24262A; FUJI -> 0x22302B
            FUJI_X100 -> 0x26302C; KODAK -> 0x332A16; RETRO_CCD -> 0x1E2836
            HASSELBLAD -> 0x29302C; CONTAX -> 0x322C1E; POLAROID -> 0x3B2A1C
        }

    val deckTopHex: Int
        get() = when (this) {
            LEICA -> 0x1D1E21; CANON -> 0x25262B; NIKON -> 0x1F2023; FUJI -> 0x232C29
            FUJI_X100 -> 0x353B39; KODAK -> 0x2D2614; RETRO_CCD -> 0x2A303C
            HASSELBLAD -> 0x3A3F3C; CONTAX -> 0x3B3423; POLAROID -> 0x4A3423
        }

    val deckBottomHex: Int
        get() = when (this) {
            LEICA -> 0x101113; CANON -> 0x121317; NIKON -> 0x0E0F10; FUJI -> 0x101615
            FUJI_X100 -> 0x141817; KODAK -> 0x15120A; RETRO_CCD -> 0x121720
            HASSELBLAD -> 0x161A18; CONTAX -> 0x16130C; POLAROID -> 0x1C130C
        }

    val deckBorderHex: Int
        get() = when (this) {
            LEICA -> 0x33353A; CANON -> 0x4A4C52; NIKON -> 0x2E3034; FUJI -> 0x3A5048
            FUJI_X100 -> 0x5B6561; KODAK -> 0x55481F; RETRO_CCD -> 0x4A5A72
            HASSELBLAD -> 0x6A736E; CONTAX -> 0x6C6248; POLAROID -> 0x6F5236
        }

    val lcdTopHex: Int
        get() = when (this) {
            LEICA -> 0x15180F; CANON -> 0xF4F4EF; NIKON -> 0x07150F; FUJI -> 0x0B1A15
            FUJI_X100 -> 0x0A1714; KODAK -> 0x1C1608; RETRO_CCD -> 0x0A1220
            HASSELBLAD -> 0x0C1512; CONTAX -> 0x10141C; POLAROID -> 0x14100C
        }

    val lcdBottomHex: Int
        get() = when (this) {
            LEICA -> 0x0B0D09; CANON -> 0xD6D8D6; NIKON -> 0x030D09; FUJI -> 0x07110E
            FUJI_X100 -> 0x060F0D; KODAK -> 0x110D05; RETRO_CCD -> 0x060C16
            HASSELBLAD -> 0x070E0C; CONTAX -> 0x080B12; POLAROID -> 0x0B0806
        }

    val lcdBorderHex: Int
        get() = when (this) {
            LEICA -> 0x3B3F33; CANON -> 0x9FA2A6; NIKON -> 0x1F3A2E; FUJI -> 0x2C4A3E
            FUJI_X100 -> 0x24473B; KODAK -> 0x5A4A18; RETRO_CCD -> 0x2C3E58
            HASSELBLAD -> 0x345044; CONTAX -> 0x2C3A56; POLAROID -> 0x4A3A2A
        }

    val lcdPrimaryHex: Int
        get() = when (this) {
            LEICA -> 0xFFF4DC; CANON -> 0x1B1C1E; NIKON -> 0xA8FFD7; FUJI -> 0xE8F5EE
            FUJI_X100 -> 0xE6FFF4; KODAK -> 0xFFE9A8; RETRO_CCD -> 0xCFE8FF
            HASSELBLAD -> 0xEDE9D8; CONTAX -> 0xE6F0FF; POLAROID -> 0xFFF2DC
        }

    val lcdAccentHex: Int
        get() = when (this) {
            LEICA -> 0xFF8A1E; CANON -> 0xE0281E; NIKON -> 0xFFD400; FUJI -> 0x2FBF8F
            FUJI_X100 -> 0x27D18F; KODAK -> 0xFFC928; RETRO_CCD -> 0x5BC8FF
            HASSELBLAD -> 0x4FBF8F; CONTAX -> 0x3F7BFF; POLAROID -> 0xE8A25A
        }

    val lcdDimHex: Int
        get() = when (this) {
            LEICA -> 0x8C7B62; CANON -> 0x666A70; NIKON -> 0x4F8F74; FUJI -> 0x6F9C88
            FUJI_X100 -> 0x5B9C82; KODAK -> 0xA88B3C; RETRO_CCD -> 0x6E8CA8
            HASSELBLAD -> 0x7E9488; CONTAX -> 0x7385A6; POLAROID -> 0x9C8064
        }

    val accentHex: Int
        get() = when (this) {
            LEICA -> 0xFF8A1E; CANON -> 0xE0281E; NIKON -> 0xFFD400; FUJI -> 0x2FBF8F
            FUJI_X100 -> 0x27D18F; KODAK -> 0xFFC928; RETRO_CCD -> 0x5BC8FF
            HASSELBLAD -> 0x4FBF8F; CONTAX -> 0x3F7BFF; POLAROID -> 0xE8A25A
        }

    val pointHex: Int
        get() = when (this) {
            LEICA -> 0xD92B2B; CANON -> 0xE0281E; NIKON -> 0xFFD400; FUJI -> 0x2FBF8F
            FUJI_X100 -> 0x27D18F; KODAK -> 0xE5392E; RETRO_CCD -> 0x9FD8FF
            HASSELBLAD -> 0xD8DDD6; CONTAX -> 0x3F7BFF; POLAROID -> 0xD93B2B
        }

    val textPrimaryHex: Int
        get() = when (this) {
            LEICA -> 0xF4F1EA; CANON -> 0xFFFFFF; NIKON -> 0xF2F2EC; FUJI -> 0xF2F7F4
            FUJI_X100 -> 0xF4F7F5; KODAK -> 0xFFF6E0; RETRO_CCD -> 0xF0F5FF
            HASSELBLAD -> 0xF4F3EA; CONTAX -> 0xF7F2E4; POLAROID -> 0xFFF7EC
        }

    val textDimHex: Int
        get() = when (this) {
            LEICA -> 0x9A9C9F; CANON -> 0xA7AAB0; NIKON -> 0x8F9A94; FUJI -> 0x94A8A0
            FUJI_X100 -> 0x9BA8A3; KODAK -> 0xB3A583; RETRO_CCD -> 0x93A3B8
            HASSELBLAD -> 0xA2A8A3; CONTAX -> 0xAEA58F; POLAROID -> 0xB9A897
        }

    val isLightLCDPanel: Boolean get() = this == CANON
    val usesRedRingAccent: Boolean get() = this == CANON
    val usesYellowStripe: Boolean get() = this == NIKON
    val usesEmeraldFilmWindow: Boolean get() = this == FUJI_X100
    val usesChromeBezel: Boolean
        get() = this == FUJI_X100 || this == HASSELBLAD || this == CONTAX || this == POLAROID || this == RETRO_CCD
    val usesWaistLevelSquareFinder: Boolean get() = this == HASSELBLAD
    val usesInstantWhiteFrame: Boolean get() = this == POLAROID

    // MARK: Brand skin tokens (v2 DSLR brand skin)

    /** 상단 LCD 옆 / 컨트롤 데크에 새기는 대표 카메라 모델 배지. */
    val modelBadge: String
        get() = when (this) {
            LEICA -> "LEICA M6"
            CANON -> "CANON AE-1"
            NIKON -> "NIKON FM2"
            FUJI -> "FUJIFILM X100"
            FUJI_X100 -> "FUJI X100"
            KODAK -> "KODAK GOLD 200"
            RETRO_CCD -> "CCD 2004"
            HASSELBLAD -> "HASSELBLAD 500C/M"
            CONTAX -> "CONTAX T2"
            POLAROID -> "POLAROID SX-70"
        }

    /** LCD/상판 모델 태그에 들어가는 짧은 각인 (M6 · AE-1 · FM2 …). */
    val shortModel: String
        get() = when (this) {
            LEICA -> "M6"
            CANON -> "AE-1"
            NIKON -> "FM2"
            FUJI -> "X100"
            FUJI_X100 -> "X100"
            KODAK -> "GOLD 200"
            RETRO_CCD -> "CCD 04"
            HASSELBLAD -> "500C/M"
            CONTAX -> "T2"
            POLAROID -> "SX-70"
        }

    /** 상판 모델명 아래 각인되는 서브 타이틀. */
    val plateSubtitle: String
        get() = when (this) {
            LEICA -> "RANGEFINDER"
            CANON -> "PROGRAM"
            NIKON -> "MECHANICAL FILM"
            FUJI -> "CLASSIC CHROME"
            FUJI_X100 -> "HYBRID VIEWFINDER"
            KODAK -> "COLOR NEGATIVE"
            RETRO_CCD -> "DIGITAL COMPACT"
            HASSELBLAD -> "MEDIUM FORMAT"
            CONTAX -> "TITANIUM"
            POLAROID -> "INSTANT FILM"
        }

    /** 바디 질감 스킨. */
    val bodySkin: BodySkin
        get() = when (this) {
            LEICA -> BodySkin.BLACK_LEATHER
            CANON -> BodySkin.SILVER_CHROME
            NIKON -> BodySkin.GUNMETAL_TITANIUM
            FUJI -> BodySkin.EMERALD_LEATHER
            FUJI_X100 -> BodySkin.CHROME_MEDIUM
            KODAK -> BodySkin.GOLD_LEATHER
            RETRO_CCD -> BodySkin.CCD_SILVER
            HASSELBLAD -> BodySkin.CHROME_MEDIUM
            CONTAX -> BodySkin.CHAMPAGNE_TITANIUM
            POLAROID -> BodySkin.BROWN_LEATHER
        }

    /** 브랜드 시그니처 스트라이프. */
    val stripeStyle: BrandStripe
        get() = when (this) {
            LEICA -> BrandStripe.LEICA_RED_LINE
            CANON -> BrandStripe.CANON_RED
            NIKON -> BrandStripe.NIKON_YELLOW
            FUJI -> BrandStripe.FUJI_EMERALD
            FUJI_X100 -> BrandStripe.FUJI_EMERALD
            KODAK -> BrandStripe.KODAK_GOLD
            RETRO_CCD -> BrandStripe.CCD_BLUE
            HASSELBLAD -> BrandStripe.HASSELBLAD_SILVER
            CONTAX -> BrandStripe.CONTAX_GOLD
            POLAROID -> BrandStripe.POLAROID_RAINBOW
        }

    /** 브랜드별 셔터 버튼 디자인. */
    val shutterStyle: ShutterStyle
        get() = when (this) {
            LEICA -> ShutterStyle.LEICA_RED_DOT
            CANON -> ShutterStyle.CANON_RED_RING
            NIKON -> ShutterStyle.NIKON_BLACK_DOME
            FUJI -> ShutterStyle.FUJI_EMERALD
            FUJI_X100 -> ShutterStyle.FUJI_EMERALD
            KODAK -> ShutterStyle.KODAK_GOLD
            RETRO_CCD -> ShutterStyle.CCD_BLUE
            HASSELBLAD -> ShutterStyle.HASSELBLAD_CHROME
            CONTAX -> ShutterStyle.CONTAX_GOLD
            POLAROID -> ShutterStyle.POLAROID_RED
        }

    /** 브랜드별 뷰파인더 프레임 가이드. */
    val finderGuide: FinderGuide
        get() = when (this) {
            LEICA -> FinderGuide.LEICA_RANGEFINDER
            CANON -> FinderGuide.CANON_AE_SCALE
            NIKON -> FinderGuide.NIKON_SPLIT_METER
            FUJI, FUJI_X100 -> FinderGuide.FUJI_X100_FRAME
            KODAK -> FinderGuide.KODAK_FRAME
            RETRO_CCD -> FinderGuide.CCD_FRAME
            HASSELBLAD -> FinderGuide.HASSELBLAD_WAIST_LEVEL
            CONTAX -> FinderGuide.CONTAX_FRAME
            POLAROID -> FinderGuide.POLAROID_SQUARE
        }

    /** 상판 메탈 그라데이션(위 → 아래). */
    val plateTopHex: Int
        get() = when (this) {
            LEICA -> 0x35373B; CANON -> 0xE9EAE6; NIKON -> 0x4A4C4B; FUJI -> 0x344039
            FUJI_X100 -> 0xD6D9D4; KODAK -> 0x4C3D16; RETRO_CCD -> 0xCFDAE7
            HASSELBLAD -> 0xDDE0DA; CONTAX -> 0xE2D2A6; POLAROID -> 0xEAE5D8
        }

    val plateBottomHex: Int
        get() = when (this) {
            LEICA -> 0x141517; CANON -> 0x8E9290; NIKON -> 0x171817; FUJI -> 0x0F1A16
            FUJI_X100 -> 0x7C827D; KODAK -> 0x1B1506; RETRO_CCD -> 0x66788C
            HASSELBLAD -> 0x7C827D; CONTAX -> 0x8A7A4E; POLAROID -> 0xA69A84
        }

    val plateTextHex: Int
        get() = when (this) {
            LEICA -> 0xF4F1EA; CANON -> 0x1B1C1E; NIKON -> 0xF2F2EC; FUJI -> 0xF2F7F4
            FUJI_X100 -> 0x1B1C1E; KODAK -> 0xFFE9A8; RETRO_CCD -> 0x10161F
            HASSELBLAD -> 0x161816; CONTAX -> 0x221C0E; POLAROID -> 0x2B2620
        }

    /** 상판이 밝은 메탈(실버 크롬·샴페인 티타늄·크림)인지 — 위에 얹는 글자를 어둡게 그릴 때 사용. */
    val isLightPlate: Boolean
        get() = this == CANON || this == FUJI_X100 || this == RETRO_CCD || this == HASSELBLAD || this == CONTAX || this == POLAROID
}

// MARK: - Unified Film Look (17종)

enum class FilmLook(val raw: String) {
    LEICA_STD("LEICA-STD"),
    LEICA_VIV("LEICA-VIV"),
    LEICA_CHR("LEICA-CHR"),
    LEICA_MONO("LEICA-MONO"),
    CCD2004("CCD-ccd2004"),
    CCD_SOFT_GLOW("CCD-softGlow"),
    CCD_COOL("CCD-cool"),
    CANON_PORTRAIT("CANON-portrait"),
    CANON_IXY("CANON-ixy"),
    NIKON_CLASSIC("NIKON-classic"),
    NIKON_VIVID("NIKON-vivid"),
    FUJI_CLASSIC_CHROME("FUJI-classicChrome"),
    FUJI_X100("FUJI-X100"),
    KODAK_GOLD200("KODAK-gold200"),
    HASSELBLAD_500("HASSELBLAD-500CM"),
    CONTAX_T2("CONTAX-T2"),
    POLAROID_SX70("POLAROID-SX70");

    val displayName: String
        get() = when (this) {
            LEICA_STD -> "STD"; LEICA_VIV -> "VIV"; LEICA_CHR -> "CHR"; LEICA_MONO -> "MONO"
            CCD2004 -> "CCD 2004"; CCD_SOFT_GLOW -> "SOFT GLOW"; CCD_COOL -> "COOL"
            CANON_PORTRAIT -> "캐논 웜"; CANON_IXY -> "캐논 IXY"
            NIKON_CLASSIC -> "니콘 클래식"; NIKON_VIVID -> "니콘 비비드"
            FUJI_CLASSIC_CHROME -> "후지 클래식 크롬"; FUJI_X100 -> "후지 X100"
            KODAK_GOLD200 -> "코닥 골드 200"
            HASSELBLAD_500 -> "하셀블라드 500C/M"
            CONTAX_T2 -> "콘탁스 T2"
            POLAROID_SX70 -> "폴라로이드 SX-70"
        }

    val englishName: String
        get() = when (this) {
            LEICA_STD -> "LEICA NATURAL STD"; LEICA_VIV -> "LEICA VIVID"
            LEICA_CHR -> "LEICA CLASSIC CHR"; LEICA_MONO -> "LEICA MONOCHROM"
            CCD2004 -> "CCD 2004"; CCD_SOFT_GLOW -> "CCD SOFT GLOW"; CCD_COOL -> "CCD COOL"
            CANON_PORTRAIT -> "CANON PORTRAIT"; CANON_IXY -> "CANON IXY"
            NIKON_CLASSIC -> "NIKON CLASSIC"; NIKON_VIVID -> "NIKON VIVID"
            FUJI_CLASSIC_CHROME -> "FUJIFILM CLASSIC CHROME"; FUJI_X100 -> "FUJIFILM X100"
            KODAK_GOLD200 -> "KODAK GOLD 200"; HASSELBLAD_500 -> "HASSELBLAD 500C/M"
            CONTAX_T2 -> "CONTAX T2"
            POLAROID_SX70 -> "POLAROID SX-70"
        }

    val captionText: String
        get() = when (this) {
            LEICA_STD -> "자연 표준"; LEICA_VIV -> "선명 컬러"; LEICA_CHR -> "클래식 필름"; LEICA_MONO -> "모노크롬"
            CCD2004 -> "바랜 시안·그린"; CCD_SOFT_GLOW -> "은은한 블룸"; CCD_COOL -> "싸이월드 쿨톤"
            CANON_PORTRAIT -> "화사한 피부톤·부드러운 하이라이트"; CANON_IXY -> "2000년대 캐논 디카 톤"
            NIKON_CLASSIC -> "깊은 하늘 블루·묵직한 색"; NIKON_VIVID -> "선명한 그린·샤프한 콘트라스트"
            FUJI_CLASSIC_CHROME -> "에메랄드·실버 톤"; FUJI_X100 -> "청량한 시안·에메랄드 스냅"
            KODAK_GOLD200 -> "골드 옐로우·따뜻한 필름"
            HASSELBLAD_500 -> "6×6 중형 묵직한 계조"
            CONTAX_T2 -> "칼자이스 T*·90s 글로우"
            POLAROID_SX70 -> "빈티지 즉석필름"
        }

    val brandLabel: String
        get() = when (this) {
            LEICA_STD, LEICA_VIV, LEICA_CHR, LEICA_MONO -> "LEICA"
            CCD2004, CCD_SOFT_GLOW, CCD_COOL -> "CCD"
            CANON_PORTRAIT, CANON_IXY -> "CANON"
            NIKON_CLASSIC, NIKON_VIVID -> "NIKON"
            FUJI_CLASSIC_CHROME, FUJI_X100 -> "FUJIFILM"
            KODAK_GOLD200 -> "KODAK"
            HASSELBLAD_500 -> "HASSELBLAD"
            CONTAX_T2 -> "CONTAX"
            POLAROID_SX70 -> "POLAROID"
        }

    val bodyMode: BodyMode
        get() = when (this) {
            LEICA_STD, LEICA_VIV, LEICA_CHR, LEICA_MONO -> BodyMode.LEICA
            CCD2004, CCD_SOFT_GLOW, CCD_COOL -> BodyMode.CCD
            CANON_PORTRAIT, CANON_IXY -> BodyMode.CANON
            NIKON_CLASSIC, NIKON_VIVID -> BodyMode.NIKON
            FUJI_CLASSIC_CHROME, FUJI_X100 -> BodyMode.FUJI
            KODAK_GOLD200 -> BodyMode.KODAK
            HASSELBLAD_500 -> BodyMode.HASSELBLAD
            CONTAX_T2 -> BodyMode.CONTAX
            POLAROID_SX70 -> BodyMode.POLAROID
        }

    val brandTheme: CameraBrandTheme
        get() = when (this) {
            LEICA_STD, LEICA_VIV, LEICA_CHR, LEICA_MONO -> CameraBrandTheme.LEICA
            CCD2004, CCD_SOFT_GLOW, CCD_COOL -> CameraBrandTheme.RETRO_CCD
            CANON_PORTRAIT, CANON_IXY -> CameraBrandTheme.CANON
            NIKON_CLASSIC, NIKON_VIVID -> CameraBrandTheme.NIKON
            FUJI_CLASSIC_CHROME -> CameraBrandTheme.FUJI
            FUJI_X100 -> CameraBrandTheme.FUJI_X100
            KODAK_GOLD200 -> CameraBrandTheme.KODAK
            HASSELBLAD_500 -> CameraBrandTheme.HASSELBLAD
            CONTAX_T2 -> CameraBrandTheme.CONTAX
            POLAROID_SX70 -> CameraBrandTheme.POLAROID
        }

    val isMonochrome: Boolean get() = this == LEICA_MONO
    val isInstantFilm: Boolean get() = this == POLAROID_SX70

    fun filterParameters(
        grainStrength: Double = 0.55,
        vignetteStrength: Double = 0.45,
        exposureEV: Double = 0.0
    ): FilterParameters = when (this) {
        LEICA_STD -> RetroPresets.leica(LeicaPreset.STD, exposureEV)
        LEICA_VIV -> RetroPresets.leica(LeicaPreset.VIV, exposureEV)
        LEICA_CHR -> RetroPresets.leica(LeicaPreset.CHR, exposureEV)
        LEICA_MONO -> RetroPresets.leica(LeicaPreset.MONO, exposureEV)
        CCD2004 -> RetroPresets.ccd(CCDPreset.CCD2004, grainStrength, vignetteStrength, exposureEV)
        CCD_SOFT_GLOW -> RetroPresets.ccd(CCDPreset.SOFT_GLOW, grainStrength, vignetteStrength, exposureEV)
        CCD_COOL -> RetroPresets.ccd(CCDPreset.COOL, grainStrength, vignetteStrength, exposureEV)
        CANON_PORTRAIT -> RetroPresets.canon(CanonPreset.PORTRAIT, grainStrength, vignetteStrength, exposureEV)
        CANON_IXY -> RetroPresets.canon(CanonPreset.IXY, grainStrength, vignetteStrength, exposureEV)
        NIKON_CLASSIC -> RetroPresets.nikon(NikonPreset.CLASSIC, grainStrength, vignetteStrength, exposureEV)
        NIKON_VIVID -> RetroPresets.nikon(NikonPreset.VIVID, grainStrength, vignetteStrength, exposureEV)
        FUJI_CLASSIC_CHROME -> RetroPresets.fuji(FujiPreset.CLASSIC_CHROME, grainStrength, vignetteStrength, exposureEV)
        FUJI_X100 -> RetroPresets.fuji(FujiPreset.X100, grainStrength, vignetteStrength, exposureEV)
        KODAK_GOLD200 -> RetroPresets.kodak(KodakPreset.GOLD200, grainStrength, vignetteStrength, exposureEV)
        HASSELBLAD_500 -> RetroPresets.hasselblad(HasselbladPreset.MEDIUM_FORMAT, grainStrength, vignetteStrength, exposureEV)
        CONTAX_T2 -> RetroPresets.contax(ContaxPreset.T_STAR, grainStrength, vignetteStrength, exposureEV)
        POLAROID_SX70 -> RetroPresets.polaroid(PolaroidPreset.SX70, grainStrength, vignetteStrength, exposureEV)
    }

    companion object {
        val leicaLooks: List<FilmLook> = listOf(LEICA_STD, LEICA_VIV, LEICA_CHR, LEICA_MONO)
        val ccdLooks: List<FilmLook> = listOf(CCD2004, CCD_SOFT_GLOW, CCD_COOL)
        val canonLooks: List<FilmLook> = listOf(CANON_PORTRAIT, CANON_IXY)
        val nikonLooks: List<FilmLook> = listOf(NIKON_CLASSIC, NIKON_VIVID)
        val fujiLooks: List<FilmLook> = listOf(FUJI_CLASSIC_CHROME, FUJI_X100)
        val kodakLooks: List<FilmLook> = listOf(KODAK_GOLD200)
        val specialtyLooks: List<FilmLook> = listOf(HASSELBLAD_500, CONTAX_T2, POLAROID_SX70)
        val groupedLooks: List<List<FilmLook>> = listOf(leicaLooks, ccdLooks, canonLooks, nikonLooks, fujiLooks, kodakLooks, specialtyLooks)
    }
}

// MARK: - Capture Mode

@Serializable
enum class CaptureMode(val raw: String) {
    PHOTO("photo"), VIDEO("video");

    val displayTitle: String get() = raw.uppercase()
    val koreanTitle: String get() = if (this == PHOTO) "사진" else "동영상"
    val next: CaptureMode get() = if (this == PHOTO) VIDEO else PHOTO
}

// MARK: - Camera Settings (single source of truth)

@Serializable
data class RetroSettings(
    var bodyMode: BodyMode = BodyMode.LEICA,
    var leicaPreset: LeicaPreset = LeicaPreset.STD,
    var ccdPreset: CCDPreset = CCDPreset.CCD2004,
    var focalLength: LeicaFocalLength = LeicaFocalLength.MM35,
    var aspectRatio: AspectRatio = AspectRatio.R3X2,
    var exposureEV: Double = 0.0,
    var flashMode: FlashMode = FlashMode.AUTO,
    var timer: ShutterTimer = ShutterTimer.OFF,
    var cameraPosition: CameraPosition = CameraPosition.BACK,
    var leicaWatermarkEnabled: Boolean = true,
    var leicaFrameLinesEnabled: Boolean = true,
    var leicaGridEnabled: Boolean = false,
    var leicaHorizonEnabled: Boolean = true,
    var ccdDateStampEnabled: Boolean = true,
    var ccdDateStampYearStyle: DateStampYearStyle = DateStampYearStyle.CURRENT,
    var ccdGrainStrength: Double = 0.55,
    var ccdVignetteStrength: Double = 0.45,
    var apertureBlur: ApertureBlur = ApertureBlur.OFF,
    var torch: TorchSetting = TorchSetting.OFF,
    var physicalAperture: PhysicalAperture = PhysicalAperture.AUTO,
    var zoomLevel: OpticalZoomLevel = OpticalZoomLevel.X1,
    var photoResolution: PhotoResolution = PhotoResolution.MP12,
    var exposureMode: ExposureControlMode = ExposureControlMode.AUTO,
    var manualShutterSeconds: Double = 1.0 / 125.0,
    var manualISO: Double = 200.0,
    var histogramEnabled: Boolean = true,
    var canonPreset: CanonPreset = CanonPreset.PORTRAIT,
    var nikonPreset: NikonPreset = NikonPreset.CLASSIC,
    var fujiPreset: FujiPreset = FujiPreset.CLASSIC_CHROME,
    var captureMode: CaptureMode = CaptureMode.PHOTO,
    var camcorderOverlayEnabled: Boolean = true,
    var polaroidFrameEnabled: Boolean = true,
    var soundEffectsEnabled: Boolean = true,
    /** 촬영 시간/날짜 각인 옵션 (2026.12.18 22:35) */
    var timeStampEnabled: Boolean = true,
    /** 촬영 장소 각인 옵션 (예: 부산 수영구 광안동) */
    var locationStampEnabled: Boolean = true,
    /** 현재/마지막으로 조회한 읽기 좋은 지역명 (Geocoder) */
    var locationLabel: String? = null
) {
    /** 현재 옵션(시간/장소 ON/OFF)에 따른 각인 문구. 꺼져 있으면 빈 문자열. */
    fun stampLine(
        date: Date = Date(),
        calendar: Calendar = DateStampFormatter.defaultCalendar(),
        place: String? = locationLabel
    ): String = StampFormatter.line(
        date = date,
        calendar = calendar,
        place = place,
        includeTime = timeStampEnabled,
        includeLocation = locationStampEnabled
    )

    val torchAvailable: Boolean get() = cameraPosition == CameraPosition.BACK
    val isTorchActive: Boolean get() = torch == TorchSetting.ON && cameraPosition == CameraPosition.BACK

    fun effectiveTorchMode(hasTorch: Boolean): TorchSetting =
        if (torch == TorchSetting.ON && cameraPosition == CameraPosition.BACK && hasTorch) TorchSetting.ON else TorchSetting.OFF

    fun applyProGuideScene(scene: ProGuideScene) {
        setBodyMode(scene.recommendedBodyMode)
        leicaPreset = scene.recommendedLeicaPreset
        ccdPreset = scene.recommendedCCDPreset
        focalLength = scene.recommendedFocalLength
        exposureEV = ExposureDial.snapped(scene.recommendedEV)
        apertureBlur = scene.suggestedAperture
    }

    fun matchesProGuideScene(scene: ProGuideScene): Boolean {
        if (bodyMode != scene.recommendedBodyMode ||
            focalLength != scene.recommendedFocalLength ||
            abs(exposureEV - ExposureDial.snapped(scene.recommendedEV)) >= 0.001 ||
            apertureBlur != scene.suggestedAperture
        ) return false
        return when (scene.recommendedBodyMode) {
            BodyMode.LEICA -> leicaPreset == scene.recommendedLeicaPreset
            BodyMode.CCD -> ccdPreset == scene.recommendedCCDPreset
            else -> false
        }
    }

    @kotlin.jvm.JvmName("switchBodyMode")
    fun setBodyMode(mode: BodyMode) {
        bodyMode = mode
        aspectRatio = mode.defaultAspectRatio
    }

    val resolvedFilmLook: FilmLook
        get() = when (bodyMode) {
            BodyMode.LEICA -> when (leicaPreset) {
                LeicaPreset.STD -> FilmLook.LEICA_STD
                LeicaPreset.VIV -> FilmLook.LEICA_VIV
                LeicaPreset.CHR -> FilmLook.LEICA_CHR
                LeicaPreset.MONO -> FilmLook.LEICA_MONO
            }
            BodyMode.CCD -> when (ccdPreset) {
                CCDPreset.CCD2004 -> FilmLook.CCD2004
                CCDPreset.SOFT_GLOW -> FilmLook.CCD_SOFT_GLOW
                CCDPreset.COOL -> FilmLook.CCD_COOL
            }
            BodyMode.CANON -> if (canonPreset == CanonPreset.PORTRAIT) FilmLook.CANON_PORTRAIT else FilmLook.CANON_IXY
            BodyMode.NIKON -> if (nikonPreset == NikonPreset.CLASSIC) FilmLook.NIKON_CLASSIC else FilmLook.NIKON_VIVID
            BodyMode.FUJI -> if (fujiPreset == FujiPreset.CLASSIC_CHROME) FilmLook.FUJI_CLASSIC_CHROME else FilmLook.FUJI_X100
            BodyMode.KODAK -> FilmLook.KODAK_GOLD200
            BodyMode.HASSELBLAD -> FilmLook.HASSELBLAD_500
            BodyMode.CONTAX -> FilmLook.CONTAX_T2
            BodyMode.POLAROID -> FilmLook.POLAROID_SX70
        }

    val brandTheme: CameraBrandTheme get() = resolvedFilmLook.brandTheme

    fun apply(filmLook: FilmLook) {
        when (filmLook) {
            FilmLook.LEICA_STD -> { setBodyMode(BodyMode.LEICA); leicaPreset = LeicaPreset.STD }
            FilmLook.LEICA_VIV -> { setBodyMode(BodyMode.LEICA); leicaPreset = LeicaPreset.VIV }
            FilmLook.LEICA_CHR -> { setBodyMode(BodyMode.LEICA); leicaPreset = LeicaPreset.CHR }
            FilmLook.LEICA_MONO -> { setBodyMode(BodyMode.LEICA); leicaPreset = LeicaPreset.MONO }
            FilmLook.CCD2004 -> { setBodyMode(BodyMode.CCD); ccdPreset = CCDPreset.CCD2004 }
            FilmLook.CCD_SOFT_GLOW -> { setBodyMode(BodyMode.CCD); ccdPreset = CCDPreset.SOFT_GLOW }
            FilmLook.CCD_COOL -> { setBodyMode(BodyMode.CCD); ccdPreset = CCDPreset.COOL }
            FilmLook.CANON_PORTRAIT -> { setBodyMode(BodyMode.CANON); canonPreset = CanonPreset.PORTRAIT }
            FilmLook.CANON_IXY -> { setBodyMode(BodyMode.CANON); canonPreset = CanonPreset.IXY }
            FilmLook.NIKON_CLASSIC -> { setBodyMode(BodyMode.NIKON); nikonPreset = NikonPreset.CLASSIC }
            FilmLook.NIKON_VIVID -> { setBodyMode(BodyMode.NIKON); nikonPreset = NikonPreset.VIVID }
            FilmLook.FUJI_CLASSIC_CHROME -> { setBodyMode(BodyMode.FUJI); fujiPreset = FujiPreset.CLASSIC_CHROME }
            FilmLook.FUJI_X100 -> { setBodyMode(BodyMode.FUJI); fujiPreset = FujiPreset.X100 }
            FilmLook.KODAK_GOLD200 -> setBodyMode(BodyMode.KODAK)
            FilmLook.HASSELBLAD_500 -> setBodyMode(BodyMode.HASSELBLAD)
            FilmLook.CONTAX_T2 -> setBodyMode(BodyMode.CONTAX)
            FilmLook.POLAROID_SX70 -> setBodyMode(BodyMode.POLAROID)
        }
    }

    val activePresetTitle: String
        get() = when (bodyMode) {
            BodyMode.LEICA -> leicaPreset.raw
            BodyMode.CCD -> ccdPreset.displayTitle
            BodyMode.CANON -> canonPreset.displayTitle
            BodyMode.NIKON -> nikonPreset.displayTitle
            BodyMode.FUJI -> fujiPreset.displayTitle
            BodyMode.KODAK -> KodakPreset.GOLD200.displayTitle
            BodyMode.HASSELBLAD -> HasselbladPreset.MEDIUM_FORMAT.displayTitle
            BodyMode.CONTAX -> ContaxPreset.T_STAR.displayTitle
            BodyMode.POLAROID -> PolaroidPreset.SX70.displayTitle
        }

    val activeFilterID: String get() = resolvedFilmLook.raw

    var overlayStampEnabled: Boolean
        get() = when (bodyMode) {
            BodyMode.CCD -> ccdDateStampEnabled
            BodyMode.POLAROID -> polaroidFrameEnabled
            else -> leicaWatermarkEnabled
        }
        set(value) {
            when (bodyMode) {
                BodyMode.CCD -> ccdDateStampEnabled = value
                BodyMode.POLAROID -> polaroidFrameEnabled = value
                else -> leicaWatermarkEnabled = value
            }
        }

    fun resolvedFilterParameters(): FilterParameters = when (bodyMode) {
        BodyMode.LEICA -> RetroPresets.leica(leicaPreset, exposureEV)
        BodyMode.CCD -> RetroPresets.ccd(ccdPreset, ccdGrainStrength, ccdVignetteStrength, exposureEV)
        BodyMode.CANON -> RetroPresets.canon(canonPreset, ccdGrainStrength, ccdVignetteStrength, exposureEV)
        BodyMode.NIKON -> RetroPresets.nikon(nikonPreset, ccdGrainStrength, ccdVignetteStrength, exposureEV)
        BodyMode.FUJI -> RetroPresets.fuji(fujiPreset, ccdGrainStrength, ccdVignetteStrength, exposureEV)
        BodyMode.KODAK -> RetroPresets.kodak(KodakPreset.GOLD200, ccdGrainStrength, ccdVignetteStrength, exposureEV)
        BodyMode.HASSELBLAD -> RetroPresets.hasselblad(HasselbladPreset.MEDIUM_FORMAT, ccdGrainStrength, ccdVignetteStrength, exposureEV)
        BodyMode.CONTAX -> RetroPresets.contax(ContaxPreset.T_STAR, ccdGrainStrength, ccdVignetteStrength, exposureEV)
        BodyMode.POLAROID -> RetroPresets.polaroid(PolaroidPreset.SX70, ccdGrainStrength, ccdVignetteStrength, exposureEV)
    }

    fun resolvedApertureLabel(physicalApertureSupported: Boolean = true): String {
        if (physicalAperture != PhysicalAperture.AUTO && physicalApertureSupported && zoomLevel.supportsPhysicalVariableAperture) {
            return physicalAperture.apertureLabel
        }
        if (apertureBlur != ApertureBlur.OFF) return apertureBlur.apertureLabel
        if (physicalAperture != PhysicalAperture.AUTO) return physicalAperture.suggestedBokehFallback.apertureLabel
        return zoomLevel.defaultApertureLabel
    }

    fun leicaMetadata(
        date: Date = Date(),
        calendar: Calendar = DateStampFormatter.defaultCalendar(),
        physicalApertureSupported: Boolean = true
    ): LeicaFrameMetadata = LeicaFrameMetadataFactory.make(
        zoomLevel = zoomLevel,
        aperture = resolvedApertureLabel(physicalApertureSupported),
        preset = leicaPreset,
        date = date,
        calendar = calendar,
        stampLine = stampLine(date, calendar)
    )

    fun ccdDateStampText(date: Date = Date(), calendar: Calendar = DateStampFormatter.defaultCalendar()): String =
        DateStampFormatter.dateStampText(date, calendar, ccdDateStampYearStyle)

    fun summaryText(date: Date = Date(), calendar: Calendar = DateStampFormatter.defaultCalendar()): String {
        val ev = ExposureDial.label(exposureEV)
        return when (bodyMode) {
            BodyMode.LEICA -> "LEICA · ${leicaPreset.raw} · ${zoomLevel.focalLabel} · ${aspectRatio.raw} · $ev"
            BodyMode.CCD -> "CCD 2004 · ${ccdPreset.wheelTitle} · ${aspectRatio.raw} · $ev"
            BodyMode.CANON -> "CANON · ${canonPreset.displayTitle} · ${aspectRatio.raw} · $ev"
            BodyMode.NIKON -> "NIKON · ${nikonPreset.displayTitle} · ${aspectRatio.raw} · $ev"
            BodyMode.FUJI -> "FUJIFILM · ${fujiPreset.displayTitle} · ${aspectRatio.raw} · $ev"
            BodyMode.KODAK -> "KODAK · ${KodakPreset.GOLD200.displayTitle} · ${aspectRatio.raw} · $ev"
            BodyMode.HASSELBLAD -> "HASSELBLAD · 500C/M · ${aspectRatio.raw} · $ev"
            BodyMode.CONTAX -> "CONTAX · T2 · ${aspectRatio.raw} · $ev"
            BodyMode.POLAROID -> "POLAROID · SX-70 · ${aspectRatio.raw} · $ev"
        }
    }

    companion object {
        private val json = Json { ignoreUnknownKeys = true; encodeDefaults = true }

        fun fromJson(text: String): RetroSettings? = runCatching { json.decodeFromString<RetroSettings>(text) }.getOrNull()
        fun toJson(settings: RetroSettings): String = json.encodeToString(settings)
    }
}

// MARK: - Level Math

object LevelMath {
    fun tiltDegrees(rawRollRadians: Double, isLandscape: Boolean): Double {
        val degrees = rawRollRadians * 180.0 / Math.PI
        var value = degrees
        if (isLandscape) {
            val minus = degrees - 90.0
            val plus = degrees + 90.0
            value = if (abs(minus) <= abs(plus)) minus else plus
        }
        while (value > 180.0) value -= 360.0
        while (value < -180.0) value += 360.0
        return value
    }

    fun isLevel(tiltDegrees: Double, tolerance: Double = 1.0): Boolean = abs(tiltDegrees) < tolerance
    fun clamped(tiltDegrees: Double, limit: Double = 25.0): Double = min(limit, max(-limit, tiltDegrees))
    fun normalizedIndicator(tiltDegrees: Double, limit: Double = 25.0): Double = clamped(tiltDegrees, limit) / limit
}
