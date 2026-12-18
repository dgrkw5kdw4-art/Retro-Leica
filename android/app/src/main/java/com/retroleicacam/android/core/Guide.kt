package com.retroleicacam.android.core

import java.util.Calendar
import java.util.Date
import java.util.Locale
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min

// MARK: - Beginner Pro Guide (Scene Presets & Cheat Sheet)

enum class ProGuideOverlayKind {
    PORTRAIT_EYELINE, STREET_DIAGONAL, LANDSCAPE_THIRDS, FOOD_CAFE_ANGLES, NIGHT_VERTICALS
}

enum class ProGuideScene(val raw: String) {
    PORTRAIT("portrait"), STREET("street"), LANDSCAPE("landscape"), FOOD_CAFE("foodCafe"), NIGHT("night");

    val chipTitle: String
        get() = when (this) {
            PORTRAIT -> "인물"; STREET -> "거리"; LANDSCAPE -> "풍경"; FOOD_CAFE -> "카페"; NIGHT -> "야경"
        }

    val displayTitle: String
        get() = when (this) {
            PORTRAIT -> "인물"; STREET -> "거리·스냅"; LANDSCAPE -> "풍경·여행"; FOOD_CAFE -> "음식·카페"; NIGHT -> "야경·실내"
        }

    val recommendedBodyMode: BodyMode
        get() = when (this) {
            PORTRAIT, STREET, LANDSCAPE -> BodyMode.LEICA
            FOOD_CAFE, NIGHT -> BodyMode.CCD
        }

    val recommendedLeicaPreset: LeicaPreset
        get() = when (this) {
            PORTRAIT -> LeicaPreset.STD
            STREET -> LeicaPreset.CHR
            LANDSCAPE -> LeicaPreset.VIV
            FOOD_CAFE, NIGHT -> LeicaPreset.STD
        }

    val recommendedCCDPreset: CCDPreset
        get() = when (this) {
            FOOD_CAFE -> CCDPreset.SOFT_GLOW
            NIGHT -> CCDPreset.CCD2004
            else -> CCDPreset.CCD2004
        }

    val recommendedPresetTitle: String
        get() = when (recommendedBodyMode) {
            BodyMode.LEICA -> recommendedLeicaPreset.raw
            BodyMode.CCD -> recommendedCCDPreset.displayTitle
            else -> recommendedLeicaPreset.raw
        }

    val recommendedFocalLength: LeicaFocalLength
        get() = when (this) {
            PORTRAIT -> LeicaFocalLength.MM50
            STREET -> LeicaFocalLength.MM35
            LANDSCAPE -> LeicaFocalLength.MM28
            FOOD_CAFE -> LeicaFocalLength.MM35
            NIGHT -> LeicaFocalLength.MM28
        }

    val recommendedEV: Double
        get() = when (this) {
            PORTRAIT, STREET, LANDSCAPE -> 0.0
            FOOD_CAFE -> 0.33
            NIGHT -> -0.67
        }

    val suggestedAperture: ApertureBlur
        get() = when (this) {
            PORTRAIT, NIGHT -> ApertureBlur.F14
            FOOD_CAFE -> ApertureBlur.F20
            STREET -> ApertureBlur.F40
            LANDSCAPE -> ApertureBlur.F80
        }

    val suggestedApertureLabel: String get() = suggestedAperture.apertureLabel
    val suggestedApertureLCDText: String get() = suggestedAperture.lcdText

    val compositionRuleTitle: String
        get() = when (this) {
            PORTRAIT -> "상단 1/3 아이라인"
            STREET -> "35mm 2/3 스냅 포인트"
            LANDSCAPE -> "삼분할 지평선"
            FOOD_CAFE -> "45° 사광 / 탑뷰"
            NIGHT -> "하이라이트 억제 -0.7 EV"
        }

    val tipText: String
        get() = when (this) {
            PORTRAIT -> "얼굴을 화면 위 1/3 선에 두고, 50mm로 인물에게 한 걸음 다가가 보세요."
            STREET -> "35mm 화각으로 2~3걸음 거리의 사람·간판을 담아 보세요. 프레임 안 2/3만 써도 좋아요."
            LANDSCAPE -> "하늘이나 땅을 가로 1/3 선에 맞추고, 수평계가 초록불일 때 셔터를 누르세요."
            FOOD_CAFE -> "창가에서 45°로 빛을 받게 두고, 접시를 위에서(탑뷰) 또는 45°로 담아 보세요."
            NIGHT -> "네온·가로등이 하얗게 날아가지 않게 노출을 낮추고, 건물 수직선에 맞춰 담아 보세요."
        }

    val apertureExplanation: String
        get() = when (this) {
            PORTRAIT -> "f/1.4는 배경을 부드럽게 날려 인물을 돋보이게 합니다."
            STREET -> "f/4.0은 주인공은 선명하게, 배경은 살짝만 흐리게 해 거리 스냅에 잘 맞습니다."
            LANDSCAPE -> "f/8.0은 먼 풍경까지 전체를 또렷하게 담는 기본값입니다."
            FOOD_CAFE -> "f/2.0은 음식 주변만 은은하게 흐려 접시를 돋보이게 합니다."
            NIGHT -> "f/1.4는 어두운 밤에 빛을 최대한 모으고 배경 불빛을 부드럽게 날립니다."
        }

    val overlayKind: ProGuideOverlayKind
        get() = when (this) {
            PORTRAIT -> ProGuideOverlayKind.PORTRAIT_EYELINE
            STREET -> ProGuideOverlayKind.STREET_DIAGONAL
            LANDSCAPE -> ProGuideOverlayKind.LANDSCAPE_THIRDS
            FOOD_CAFE -> ProGuideOverlayKind.FOOD_CAFE_ANGLES
            NIGHT -> ProGuideOverlayKind.NIGHT_VERTICALS
        }

    val coachLine: String
        get() = "$compositionRuleTitle · $suggestedApertureLCDText · ${recommendedFocalLength.label} · ${ExposureDial.label(recommendedEV)}"
}

enum class ProCheatSheetCategory(val raw: String) {
    APERTURE("aperture"), FOCAL_LENGTH("focalLength"), EXPOSURE("exposure");

    val title: String
        get() = when (this) {
            APERTURE -> "조리개 (F값) · 아웃포커싱"
            FOCAL_LENGTH -> "초점거리 (화각)"
            EXPOSURE -> "노출 (EV 밝기)"
        }
}

data class ProCheatSheetItem(
    val id: String,
    val category: ProCheatSheetCategory,
    val value: String,
    val title: String,
    val explanation: String
)

object ProGuideCheatSheet {
    const val introNote =
        "iPhone 18 Pro의 24mm 메인 카메라는 물리 가변 조리개(f/1.48~f/4.0)를 지원하고, 그 밖의 렌즈에서는 실제 조리개가 고정되어 있어요. 이 앱은 물리 조리개(PHYS)를 우선 적용하고, 선택한 F값만큼 배경을 흐리는 소프트웨어 아웃포커싱(보케, SIM)과 초점거리(화각), 노출(EV), 색감, 구도 가이드로 프로 감성을 만들어 냅니다."

    val items: List<ProCheatSheetItem> = listOf(
        ProCheatSheetItem("ap-f14", ProCheatSheetCategory.APERTURE, "f/1.4", "강한 아웃포커싱", "배경이 크게 뭉개지고 인물·주인공만 또렷하게 남아요."),
        ProCheatSheetItem("ap-f20", ProCheatSheetCategory.APERTURE, "f/2.0", "인물·음식", "주인공은 선명하게, 뒤 배경은 부드럽게 흐려져요."),
        ProCheatSheetItem("ap-f28", ProCheatSheetCategory.APERTURE, "f/2.8", "스냅", "배경이 살짝 흐려지며 주인공과 주변 분위기가 함께 담겨요."),
        ProCheatSheetItem("ap-f40", ProCheatSheetCategory.APERTURE, "f/4.0", "선명", "배경 흐림이 적어 거리 풍경과 함께 인물을 담기 좋아요."),
        ProCheatSheetItem("ap-f80", ProCheatSheetCategory.APERTURE, "f/8.0", "전체 또렷", "화면 안 모든 것이 또렷해요. 풍경·건축·단체 사진에 좋아요."),
        ProCheatSheetItem("fl-28", ProCheatSheetCategory.FOCAL_LENGTH, "28mm", "넓게 담기", "화각이 넓어 풍경·야경·좁은 실내를 시원하게 담아요."),
        ProCheatSheetItem("fl-35", ProCheatSheetCategory.FOCAL_LENGTH, "35mm", "사람 눈 느낌", "거리 스냅·카페에서 가장 자연스러운 화각이에요."),
        ProCheatSheetItem("fl-50", ProCheatSheetCategory.FOCAL_LENGTH, "50mm", "인물 클로즈업", "배경을 덜 담고 인물·디테일에 집중할 때 좋아요."),
        ProCheatSheetItem("ev-m07", ProCheatSheetCategory.EXPOSURE, "-0.7 EV", "어둡게 (하이라이트 보호)", "네온·가로등·밝은 하늘이 하얗게 날아가지 않게 해요."),
        ProCheatSheetItem("ev-0", ProCheatSheetCategory.EXPOSURE, "0.0 EV", "기본 밝기", "카메라가 계산한 기본 밝기예요. 대부분의 장면에 잘 맞아요."),
        ProCheatSheetItem("ev-p03", ProCheatSheetCategory.EXPOSURE, "+0.3 EV", "살짝 밝게", "카페·음식·실내처럼 조금 밝게 보여 주고 싶을 때 좋아요."),
        ProCheatSheetItem("ev-p07", ProCheatSheetCategory.EXPOSURE, "+0.7 EV", "밝게 (역광 보정)", "역광에서 얼굴이 어둡게 나올 때 밝기를 올려요.")
    )

    fun items(category: ProCheatSheetCategory): List<ProCheatSheetItem> = items.filter { it.category == category }
}

// MARK: - Vintage Camcorder Timecode & 90s Overlay

object CamcorderTimecode {
    /** 초 단위 시간을 캠코더 타임코드로 포맷한다: "00:00", "01:05", 1시간 이상은 "1:01:01". */
    fun format(seconds: Double): String {
        val safe = if (seconds.isFinite()) seconds else 0.0
        val total = max(0, floor(safe).toInt())
        val hours = total / 3600
        val minutes = (total % 3600) / 60
        val secs = total % 60
        return if (hours > 0) String.format(Locale.US, "%d:%02d:%02d", hours, minutes, secs)
        else String.format(Locale.US, "%02d:%02d", minutes, secs)
    }

    /** 빨간 닷 REC 타이머 라벨: "REC 00:07" */
    fun recLabel(seconds: Double): String = "REC " + format(seconds)
}

object CamcorderOverlayFormatter {
    private val monthAbbreviations = listOf(
        "JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"
    )

    /** "DEC. 18 2026" */
    fun dateText(date: Date, calendar: Calendar = DateStampFormatter.defaultCalendar()): String {
        val c = calendar.clone() as Calendar
        c.time = date
        val monthIndex = min(12, max(1, c.get(Calendar.MONTH) + 1)) - 1
        return String.format(
            Locale.US, "%s. %02d %04d",
            monthAbbreviations[monthIndex], c.get(Calendar.DAY_OF_MONTH), c.get(Calendar.YEAR)
        )
    }

    /** "PM 9:03:05" (12시간제) */
    fun clockText(date: Date, calendar: Calendar = DateStampFormatter.defaultCalendar()): String {
        val c = calendar.clone() as Calendar
        c.time = date
        val hour24 = c.get(Calendar.HOUR_OF_DAY)
        val suffix = if (hour24 >= 12) "PM" else "AM"
        var hour12 = hour24 % 12
        if (hour12 == 0) hour12 = 12
        return String.format(
            Locale.US, "%s %d:%02d:%02d",
            suffix, hour12, c.get(Calendar.MINUTE), c.get(Calendar.SECOND)
        )
    }

    /** 영상에 각인되는 두 줄: [시각, 날짜] */
    fun overlayLines(date: Date, calendar: Calendar = DateStampFormatter.defaultCalendar()): List<String> =
        listOf(clockText(date, calendar), dateText(date, calendar))
}

/** 동영상 후처리(색감·그레인·90s 오버레이)에 사용하는 레시피. */
data class VideoGradeRecipe(
    val look: FilmLook,
    val filterID: String,
    val intensity: Double,
    val grainStrength: Double,
    val vignetteStrength: Double,
    val exposureEV: Double,
    val camcorderOverlayEnabled: Boolean,
    val overlayLines: List<String>
) {
    fun filterParameters(): FilterParameters =
        look.filterParameters(grainStrength, vignetteStrength, exposureEV)

    companion object {
        fun make(
            settings: RetroSettings,
            timestamp: Date,
            calendar: Calendar = DateStampFormatter.defaultCalendar()
        ): VideoGradeRecipe {
            val look = settings.resolvedFilmLook
            val lines = if (settings.camcorderOverlayEnabled) CamcorderOverlayFormatter.overlayLines(timestamp, calendar) else emptyList()
            return VideoGradeRecipe(
                look = look,
                filterID = look.raw,
                intensity = 1.0,
                grainStrength = settings.ccdGrainStrength,
                vignetteStrength = settings.ccdVignetteStrength,
                exposureEV = settings.exposureEV,
                camcorderOverlayEnabled = settings.camcorderOverlayEnabled,
                overlayLines = lines
            )
        }
    }
}
