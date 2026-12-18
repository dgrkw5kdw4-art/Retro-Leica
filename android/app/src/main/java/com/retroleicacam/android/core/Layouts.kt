package com.retroleicacam.android.core

import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.roundToInt

// MARK: - Date Formatting

object DateStampFormatter {
    fun defaultCalendar(timeZone: TimeZone = TimeZone.getDefault()): Calendar =
        Calendar.getInstance(timeZone, Locale.KOREA)

    /** CCD LED 날짜 스탬프: "'26 12 18" / "'04 12 18" */
    fun dateStampText(date: Date, calendar: Calendar, yearStyle: DateStampYearStyle = DateStampYearStyle.CURRENT): String {
        val c = calendar.clone() as Calendar
        c.time = date
        val year = c.get(Calendar.YEAR)
        val shortYear = when (yearStyle) {
            DateStampYearStyle.CURRENT -> ((year % 100) + 100) % 100
            DateStampYearStyle.RETRO_2004 -> 4
        }
        return String.format(Locale.US, "'%02d %02d %02d", shortYear, c.get(Calendar.MONTH) + 1, c.get(Calendar.DAY_OF_MONTH))
    }

    /** 라이카 하단 프레임 날짜: "2026.12.18" */
    fun leicaDateText(date: Date, calendar: Calendar): String {
        val c = calendar.clone() as Calendar
        c.time = date
        return String.format(
            Locale.US, "%04d.%02d.%02d",
            c.get(Calendar.YEAR), c.get(Calendar.MONTH) + 1, c.get(Calendar.DAY_OF_MONTH)
        )
    }

    /** 라이카 하단 프레임 시간: "21:03" */
    fun leicaTimeText(date: Date, calendar: Calendar): String {
        val c = calendar.clone() as Calendar
        c.time = date
        return String.format(Locale.US, "%02d:%02d", c.get(Calendar.HOUR_OF_DAY), c.get(Calendar.MINUTE))
    }

    /** 연도 뱃지: "'26" */
    fun yearBadgeTitle(date: Date, calendar: Calendar): String {
        val c = calendar.clone() as Calendar
        c.time = date
        val year = c.get(Calendar.YEAR)
        return String.format(Locale.US, "'%02d", ((year % 100) + 100) % 100)
    }
}

// MARK: - Leica Frame Metadata

data class LeicaFrameMetadata(
    val cameraLabel: String,
    val focalLengthMM: Int,
    val aperture: String,
    val signature: String,
    val lensName: String,
    val presetCode: String,
    val dateText: String,
    val timeText: String,
    /** 시간/장소 각인 옵션이 켜져 있을 때의 한 줄 (예: "2026.12.18 22:35 · 부산 광안리") */
    val stampLine: String = ""
) {
    val focalLabel: String get() = "${focalLengthMM}mm"
    val rightBottomText: String get() = "$focalLabel · $presetCode"
    val secondaryLine: String get() = lensName
}

object LeicaFrameMetadataFactory {
    const val cameraLabel = "LEICA LUX"

    fun make(
        zoomLevel: OpticalZoomLevel,
        aperture: String,
        preset: LeicaPreset,
        date: Date,
        calendar: Calendar,
        stampLine: String = ""
    ): LeicaFrameMetadata {
        val focalMM = zoomLevel.focalLengthMM
        return LeicaFrameMetadata(
            cameraLabel = cameraLabel,
            focalLengthMM = focalMM,
            aperture = aperture,
            signature = "$cameraLabel · ${focalMM}mm $aperture",
            lensName = zoomLevel.lensName,
            presetCode = preset.raw,
            dateText = DateStampFormatter.leicaDateText(date, calendar),
            timeText = DateStampFormatter.leicaTimeText(date, calendar),
            stampLine = stampLine
        )
    }

    fun make(
        focalLength: LeicaFocalLength,
        preset: LeicaPreset,
        date: Date,
        calendar: Calendar,
        stampLine: String = ""
    ): LeicaFrameMetadata = LeicaFrameMetadata(
        cameraLabel = cameraLabel,
        focalLengthMM = focalLength.mm,
        aperture = focalLength.aperture,
        signature = "$cameraLabel · ${focalLength.mm}mm ${focalLength.aperture}",
        lensName = focalLength.lensName,
        presetCode = preset.raw,
        dateText = DateStampFormatter.leicaDateText(date, calendar),
        timeText = DateStampFormatter.leicaTimeText(date, calendar),
        stampLine = stampLine
    )
}

// MARK: - Leica White Watermark Frame Layout

data class LeicaFrameLayout(
    val photoWidth: Int,
    val photoHeight: Int,
    val footerHeight: Int,
    val outputWidth: Int,
    val outputHeight: Int,
    val horizontalPadding: Int,
    val redDotRect: PixelRect,
    val signatureRect: PixelRect,
    val secondaryRect: PixelRect,
    val dateRect: PixelRect,
    val presetRect: PixelRect,
    val signatureFontSize: Double,
    val secondaryFontSize: Double,
    val dateFontSize: Double,
    val presetFontSize: Double,
    val presetFontSizeExtra: Double,
    val footerBackgroundHex: Int = 0xF4F1EA,
    val hasStamp: Boolean = false,
    val stampRect: PixelRect? = null,
    val stampFontSize: Double = 0.0
) {
    companion object {
        /** 흰색 하단 여백 프레임의 레이아웃(픽셀 단위)을 계산한다. */
        fun make(
            photoWidth: Int,
            photoHeight: Int,
            footerHeight: Int? = null,
            hasStamp: Boolean = false
        ): LeicaFrameLayout {
            val width = max(1, photoWidth)
            val height = max(1, photoHeight)
            val baseFooter = footerHeight ?: max(48, (width * 0.115).roundToInt())
            val stampExtra = if (hasStamp) max(16, (baseFooter * 0.24).roundToInt()) else 0
            val footer = baseFooter + stampExtra
            val outputW = width
            val outputH = height + footer
            val padding = max(10, (width * 0.042).roundToInt())
            val footerTop = height

            val dotDiameter = max(8, (footer * 0.20).roundToInt())
            val dotX = padding
            val dotY = footerTop + (footer - dotDiameter) / 2
            val redDot = PixelRect(dotX, dotY, dotDiameter, dotDiameter)

            val gap = max(6, (dotDiameter * 0.5).toInt())
            val textX = dotX + dotDiameter + gap
            val rightWidth = max(20, (width * 0.40).toInt())
            val rightX = max(textX + 10, width - padding - rightWidth)
            val leftWidth = max(10, rightX - gap - textX)

            val signatureFont = max(10.0, footer * 0.24)
            val secondaryFont = max(8.0, footer * 0.145)
            val dateFont = max(10.0, footer * 0.205)
            val presetFont = max(8.0, footer * 0.135)

            val sigHeight = (signatureFont * 1.25).roundToInt()
            val secHeight = (secondaryFont * 1.25).roundToInt()
            val dateHeight = (dateFont * 1.25).roundToInt()
            val presetHeight = (presetFont * 1.25).roundToInt()

            val topY = footerTop + (footer * 0.19).roundToInt()
            val rowGap = max(2, (footer * 0.045).roundToInt())

            val signatureRect = PixelRect(textX, topY, leftWidth, sigHeight)
            val secondaryRect = PixelRect(textX, topY + sigHeight + rowGap, leftWidth, secHeight)
            val dateRect = PixelRect(rightX, topY, rightWidth, dateHeight)
            val presetRect = PixelRect(rightX, topY + dateHeight + rowGap, rightWidth, presetHeight)

            val stampFont = if (hasStamp) max(9.0, footer * 0.15) else 0.0
            val stampHeight = if (hasStamp) (stampFont * 1.25).roundToInt() else 0
            val stampTop = secondaryRect.maxY + rowGap
            val stampWidth = max(10, width - padding - textX)
            val stampRect = if (hasStamp) PixelRect(textX, stampTop, stampWidth, stampHeight) else null

            return LeicaFrameLayout(
                photoWidth = width,
                photoHeight = height,
                footerHeight = footer,
                outputWidth = outputW,
                outputHeight = outputH,
                horizontalPadding = padding,
                redDotRect = redDot,
                signatureRect = signatureRect,
                secondaryRect = secondaryRect,
                dateRect = dateRect,
                presetRect = presetRect,
                signatureFontSize = signatureFont,
                secondaryFontSize = secondaryFont,
                dateFontSize = dateFont,
                presetFontSize = presetFont,
                presetFontSizeExtra = max(8.0, footer * 0.115),
                footerBackgroundHex = 0xF4F1EA,
                hasStamp = hasStamp,
                stampRect = stampRect,
                stampFontSize = stampFont
            )
        }
    }
}

// MARK: - LED Dot Matrix & CCD Date Stamp Layout

data class LedDot(val column: Int, val row: Int)

object LedDotMatrix {
    const val glyphWidth = 5
    const val glyphHeight = 7
    const val glyphSpacing = 1

    private val patterns: Map<Char, List<String>> = mapOf(
        '0' to listOf("01110", "10001", "10011", "10101", "11001", "10001", "01110"),
        '1' to listOf("00100", "01100", "00100", "00100", "00100", "00100", "01110"),
        '2' to listOf("01110", "10001", "00001", "00010", "00100", "01000", "11111"),
        '3' to listOf("11110", "00001", "00001", "01110", "00001", "00001", "11110"),
        '4' to listOf("00010", "00110", "01010", "10010", "11111", "00010", "00010"),
        '5' to listOf("11111", "10000", "11110", "00001", "00001", "10001", "01110"),
        '6' to listOf("00110", "01000", "10000", "11110", "10001", "10001", "01110"),
        '7' to listOf("11111", "00001", "00010", "00100", "01000", "01000", "01000"),
        '8' to listOf("01110", "10001", "10001", "01110", "10001", "10001", "01110"),
        '9' to listOf("01110", "10001", "10001", "01111", "00001", "00010", "01100"),
        '\'' to listOf("01100", "01000", "01000", "00000", "00000", "00000", "00000"),
        ' ' to listOf("00000", "00000", "00000", "00000", "00000", "00000", "00000")
    )

    fun pattern(character: Char): List<String> = patterns[character] ?: patterns.getValue(' ')

    fun columns(text: String): Int {
        val count = text.length
        if (count == 0) return 0
        return count * glyphWidth + (count - 1) * glyphSpacing
    }

    fun dots(text: String): List<LedDot> {
        val result = ArrayList<LedDot>()
        var xOffset = 0
        text.forEachIndexed { index, character ->
            val rows = pattern(character)
            rows.forEachIndexed { rowIndex, rowString ->
                rowString.forEachIndexed { colIndex, bit ->
                    if (bit == '1') result.add(LedDot(xOffset + colIndex, rowIndex))
                }
            }
            xOffset += glyphWidth
            if (index < text.length - 1) xOffset += glyphSpacing
        }
        return result
    }
}

data class DateStampLayout(
    val text: String,
    val imageWidth: Int,
    val imageHeight: Int,
    val columns: Int,
    val rows: Int,
    val pitch: Int,
    val dotSize: Int,
    val originX: Int,
    val originY: Int,
    val trailingMargin: Int,
    val bottomMargin: Int
) {
    val gridRect: PixelRect get() = PixelRect(originX, originY, columns * pitch, rows * pitch)
    val inkRect: PixelRect
        get() = PixelRect(originX, originY, max(0, (columns - 1) * pitch + dotSize), max(0, (rows - 1) * pitch + dotSize))

    fun rect(dot: LedDot): PixelRect =
        PixelRect(originX + dot.column * pitch, originY + dot.row * pitch, dotSize, dotSize)

    companion object {
        fun make(
            imageWidth: Int,
            imageHeight: Int,
            text: String,
            widthFraction: Double = 0.32,
            trailingMarginFraction: Double = 0.035,
            bottomMarginFraction: Double = 0.035
        ): DateStampLayout {
            val width = max(1, imageWidth)
            val height = max(1, imageHeight)
            val cols = max(1, LedDotMatrix.columns(text))
            val rows = LedDotMatrix.glyphHeight
            val targetWidth = width * widthFraction
            val pitch = max(2, (targetWidth / cols).roundToInt())
            val dotSize = max(1, (pitch * 0.72).roundToInt())
            val gridWidth = cols * pitch
            val gridHeight = rows * pitch
            val trailing = max(4, (width * trailingMarginFraction).roundToInt())
            val bottom = max(4, (height * bottomMarginFraction).roundToInt())
            val x = max(0, width - trailing - gridWidth)
            val y = max(0, height - bottom - gridHeight)
            return DateStampLayout(text, width, height, cols, rows, pitch, dotSize, x, y, trailing, bottom)
        }
    }
}

// MARK: - Photo EXIF Metadata

data class PhotoEXIFMetadata(
    var focalLengthMM: Double? = null,
    var aperture: Double? = null,
    var exposureSeconds: Double? = null,
    var iso: Int? = null,
    var captureDate: Date? = null,
    /** EXIF GPS로부터 읽거나 사용자가 직접 입력한 장소명 */
    var locationName: String? = null
) {
    val isEmpty: Boolean
        get() = focalLengthMM == null && aperture == null && exposureSeconds == null && iso == null && captureDate == null && locationName == null

    val isComplete: Boolean
        get() = focalLengthMM != null && aperture != null && exposureSeconds != null && iso != null && captureDate != null

    val focalText: String?
        get() {
            val focal = focalLengthMM ?: return null
            if (focal <= 0) return null
            return if (abs(focal - focal.roundToInt()) < 0.05) "${focal.roundToInt()}mm"
            else String.format(Locale.US, "%.1fmm", focal)
        }

    val apertureText: String?
        get() {
            val value = aperture ?: return null
            if (value <= 0) return null
            if (abs(value - value.roundToInt()) < 0.005) return String.format(Locale.US, "f/%.1f", value)
            val tenths = (value * 10).roundToInt()
            if (abs(value * 10 - tenths) < 0.02) return String.format(Locale.US, "f/%.1f", value)
            return String.format(Locale.US, "f/%.2f", value)
        }

    val shutterText: String?
        get() {
            val seconds = exposureSeconds ?: return null
            if (seconds <= 0) return null
            return ManualExposure.shutterLabel(seconds)
        }

    val isoText: String?
        get() {
            val value = iso ?: return null
            if (value <= 0) return null
            return "ISO $value"
        }

    val specComponents: List<String>
        get() = listOfNotNull(focalText, apertureText, shutterText, isoText)

    /** "50mm · f/1.8 · 1/125s · ISO 400" */
    val specLine: String get() = specComponents.joinToString(" · ")

    fun dateText(calendar: Calendar = DateStampFormatter.defaultCalendar()): String? =
        captureDate?.let { DateStampFormatter.leicaDateText(it, calendar) }

    fun merged(with: PhotoEXIFMetadata): PhotoEXIFMetadata = PhotoEXIFMetadata(
        focalLengthMM = focalLengthMM ?: with.focalLengthMM,
        aperture = aperture ?: with.aperture,
        exposureSeconds = exposureSeconds ?: with.exposureSeconds,
        iso = iso ?: with.iso,
        captureDate = captureDate ?: with.captureDate,
        locationName = locationName ?: with.locationName
    )

    companion object {
        val EMPTY = PhotoEXIFMetadata()

        fun parseFocalLength(text: String): Double? {
            val cleaned = text.lowercase().replace("mm", "").trim()
            return cleaned.toDoubleOrNull()?.takeIf { it > 0 }
        }

        fun parseAperture(text: String): Double? {
            val cleaned = text.lowercase().replace("f/", "").replace("f", "").trim()
            return cleaned.toDoubleOrNull()?.takeIf { it > 0 }
        }

        fun parseShutter(text: String): Double? {
            val cleaned = text.lowercase().replace("s", "").replace(" ", "")
            if (cleaned.isEmpty()) return null
            if (cleaned.contains("/")) {
                val parts = cleaned.split("/")
                if (parts.size != 2) return null
                val numerator = parts[0].toDoubleOrNull() ?: return null
                val denominator = parts[1].toDoubleOrNull() ?: return null
                if (numerator <= 0 || denominator <= 0) return null
                return numerator / denominator
            }
            return cleaned.toDoubleOrNull()?.takeIf { it > 0 }
        }

        fun parseISO(text: String): Int? {
            val digits = text.filter { it.isDigit() }
            return digits.toIntOrNull()?.takeIf { it > 0 }
        }

        /** EXIF "yyyy:MM:dd HH:mm:ss" 문자열 파싱 */
        fun parseExifDateString(text: String, calendar: Calendar = DateStampFormatter.defaultCalendar()): Date? {
            val format = SimpleDateFormat("yyyy:MM:dd HH:mm:ss", Locale.US)
            format.timeZone = calendar.timeZone
            return runCatching { format.parse(text.trim()) }.getOrNull()
        }
    }
}

// MARK: - Leica Gallery Print Frame (화이트 / 매트 블랙 여백 인화 프레임)

enum class GalleryPrintFrameStyle(val raw: String) {
    WHITE("white"), MATTE_BLACK("matteBlack");

    val displayTitle: String get() = if (this == WHITE) "화이트" else "매트 블랙"
    val backgroundHex: Int get() = if (this == WHITE) 0xF6F3EC else 0x111113
    val inkHex: Int get() = if (this == WHITE) 0x17181A else 0xF4F1EA
    val subInkHex: Int get() = if (this == WHITE) 0x55575C else 0x9A9C9F
    val separatorHex: Int get() = if (this == WHITE) 0xDDD8CC else 0x2A2B2E
    val redDotHex: Int get() = 0xD92B2B
}

data class GalleryPrintMetadata(
    val brandLabel: String = "LEICA LUX",
    val specLine: String,
    val dateText: String,
    val caption: String = "",
    val lookTitle: String = "",
    /** 시간/장소 각인 옵션이 켜져 있을 때의 한 줄 */
    val stampLine: String = ""
) {
    /** 우측 상단 날짜 + 룩 이름: "2026.12.18 · 캐논 웜" */
    val dateLookText: String
        get() = listOf(dateText, lookTitle).filter { it.isNotEmpty() }.joinToString(" · ")

    companion object {
        fun make(
            exif: PhotoEXIFMetadata,
            look: FilmLook,
            caption: String = "",
            date: Date = Date(),
            calendar: Calendar = DateStampFormatter.defaultCalendar(),
            stampLine: String = ""
        ): GalleryPrintMetadata {
            val resolvedDate = exif.captureDate ?: date
            val spec = exif.specLine.ifEmpty { look.englishName }
            return GalleryPrintMetadata(
                brandLabel = "LEICA LUX",
                specLine = spec,
                dateText = DateStampFormatter.leicaDateText(resolvedDate, calendar),
                caption = caption.trim(),
                lookTitle = look.displayName,
                stampLine = stampLine.trim()
            )
        }
    }
}

data class GalleryPrintLayout(
    val style: GalleryPrintFrameStyle,
    val photoWidth: Int,
    val photoHeight: Int,
    val border: Int,
    val footerHeight: Int,
    val outputWidth: Int,
    val outputHeight: Int,
    val photoRect: PixelRect,
    val footerRect: PixelRect,
    val redDotRect: PixelRect,
    val brandRect: PixelRect,
    val specRect: PixelRect,
    val dateRect: PixelRect,
    val captionRect: PixelRect,
    val brandFontSize: Double,
    val specFontSize: Double,
    val dateFontSize: Double,
    val captionFontSize: Double,
    val hasCaption: Boolean,
    val backgroundColorHex: Int,
    val inkColorHex: Int,
    val subInkColorHex: Int,
    val separatorColorHex: Int,
    val redDotColorHex: Int,
    val hasStamp: Boolean = false,
    val stampRect: PixelRect? = null,
    val stampFontSize: Double = 0.0
) {
    companion object {
        fun make(
            photoWidth: Int,
            photoHeight: Int,
            style: GalleryPrintFrameStyle,
            hasCaption: Boolean = true,
            hasStamp: Boolean = false
        ): GalleryPrintLayout {
            val width = max(1, photoWidth)
            val height = max(1, photoHeight)
            val border = max(18, (minOf(width, height) * 0.045).roundToInt())
            val baseFooter = max(64, (border * 2.0).roundToInt())
            val captionExtra = if (hasCaption) max(28, (border * 0.62).roundToInt()) else 0
            val stampExtra = if (hasStamp) max(26, (border * 0.58).roundToInt()) else 0
            val footerHeight = baseFooter + captionExtra + stampExtra
            val outputWidth = width + border * 2
            val outputHeight = border + height + footerHeight + border
            val photoRect = PixelRect(border, border, width, height)
            val footerTop = border + height
            val footerRect = PixelRect(border, footerTop, width, footerHeight)

            val textPad = max(10, (border * 0.32).roundToInt())
            val contentX = border + textPad
            val contentW = max(20, width - textPad * 2)
            val topPad = max(8, (baseFooter * 0.18).roundToInt())
            val dotDiameter = max(10, (baseFooter * 0.22).roundToInt())
            val dotX = contentX
            val dotY = footerTop + topPad + max(0, (((baseFooter * 0.24).toInt() * 1.25).toInt() - dotDiameter) / 2)
            val gap = max(6, dotDiameter / 2)
            val textX = dotX + dotDiameter + gap
            val rightWidth = max(24, (contentW * 0.34).roundToInt())
            val rightX = contentX + contentW - rightWidth
            val leftWidth = max(0, rightX - gap - textX)

            val brandFont = max(11.0, baseFooter * 0.24)
            val specFont = max(9.0, baseFooter * 0.17)
            val dateFont = max(9.0, baseFooter * 0.17)
            val captionFont = max(9.0, baseFooter * 0.16)
            val brandH = (brandFont * 1.25).roundToInt()
            val specH = (specFont * 1.25).roundToInt()
            val dateH = (dateFont * 1.25).roundToInt()
            val rowGap = max(2, (baseFooter * 0.04).roundToInt())

            val brandRect = PixelRect(textX, footerTop + topPad, leftWidth, brandH)
            val specRect = PixelRect(textX, footerTop + topPad + brandH + rowGap, leftWidth, specH)
            val dateRect = PixelRect(rightX, footerTop + topPad, rightWidth, dateH)
            val captionTop = footerTop + topPad + brandH + rowGap + specH + max(6, (baseFooter * 0.12).roundToInt())
            val captionH = if (hasCaption) (captionFont * 1.3).roundToInt() else 0
            val captionRect = PixelRect(contentX, captionTop, contentW, captionH)

            val stampFont = if (hasStamp) max(9.0, baseFooter * 0.155) else 0.0
            val stampH = if (hasStamp) (stampFont * 1.3).roundToInt() else 0
            val stampTop = captionTop + captionH + (if (hasCaption) max(3, (baseFooter * 0.04).roundToInt()) else 0)
            val stampRect = if (hasStamp) PixelRect(contentX, stampTop, contentW, stampH) else null

            return GalleryPrintLayout(
                style = style,
                photoWidth = width,
                photoHeight = height,
                border = border,
                footerHeight = footerHeight,
                outputWidth = outputWidth,
                outputHeight = outputHeight,
                photoRect = photoRect,
                footerRect = footerRect,
                redDotRect = PixelRect(dotX, dotY, dotDiameter, dotDiameter),
                brandRect = brandRect,
                specRect = specRect,
                dateRect = dateRect,
                captionRect = captionRect,
                brandFontSize = brandFont,
                specFontSize = specFont,
                dateFontSize = dateFont,
                captionFontSize = captionFont,
                hasCaption = hasCaption,
                backgroundColorHex = style.backgroundHex,
                inkColorHex = style.inkHex,
                subInkColorHex = style.subInkHex,
                separatorColorHex = style.separatorHex,
                redDotColorHex = style.redDotHex,
                hasStamp = hasStamp,
                stampRect = stampRect,
                stampFontSize = stampFont
            )
        }
    }
}

// MARK: - Polaroid SX-70 Instant White Frame

data class PolaroidFrameMetadata(
    val brandLabel: String = "POLAROID SX-70",
    val caption: String = "",
    val dateText: String = "",
    val stampLine: String = ""
) {
    companion object {
        fun make(
            caption: String = "",
            date: Date = Date(),
            calendar: Calendar = DateStampFormatter.defaultCalendar(),
            stampLine: String = ""
        ): PolaroidFrameMetadata = PolaroidFrameMetadata(
            brandLabel = "POLAROID SX-70",
            caption = caption.trim(),
            dateText = DateStampFormatter.leicaDateText(date, calendar),
            stampLine = stampLine.trim()
        )
    }
}

data class PolaroidFrameLayout(
    val photoWidth: Int,
    val photoHeight: Int,
    val sideBorder: Int,
    val topBorder: Int,
    val bottomBorder: Int,
    val outputWidth: Int,
    val outputHeight: Int,
    val photoRect: PixelRect,
    val bottomRect: PixelRect,
    val brandRect: PixelRect,
    val dateRect: PixelRect,
    val captionRect: PixelRect,
    val brandFontSize: Double,
    val dateFontSize: Double,
    val captionFontSize: Double,
    val hasCaption: Boolean,
    val backgroundColorHex: Int,
    val inkColorHex: Int,
    val hasStamp: Boolean = false,
    val stampRect: PixelRect? = null,
    val stampFontSize: Double = 0.0
) {
    companion object {
        fun make(
            photoWidth: Int,
            photoHeight: Int,
            hasCaption: Boolean = false,
            hasStamp: Boolean = false
        ): PolaroidFrameLayout {
            val width = max(1, photoWidth)
            val height = max(1, photoHeight)
            val side = max(18, (minOf(width, height) * 0.065).roundToInt())
            val top = side
            val bottom = max(64, (side * 3.1).roundToInt()) +
                (if (hasCaption) max(24, (side * 0.9).roundToInt()) else 0) +
                (if (hasStamp) max(26, (side * 0.95).roundToInt()) else 0)
            val outputWidth = width + side * 2
            val outputHeight = top + height + bottom
            val photoRect = PixelRect(side, top, width, height)
            val bottomRect = PixelRect(side, top + height, width, bottom)

            val textPad = max(10, (side * 0.15).roundToInt())
            val contentX = side + textPad
            val contentW = max(20, width - textPad * 2)
            val brandFont = max(10.0, bottom * 0.14)
            val dateFont = max(9.0, bottom * 0.10)
            val captionFont = max(9.0, bottom * 0.115)
            val brandH = (brandFont * 1.25).roundToInt()
            val dateH = (dateFont * 1.25).roundToInt()
            val brandTop = top + height + max(8, (bottom * 0.14).roundToInt())
            val brandW = max(20, (contentW * 0.62).toInt())
            val dateW = max(0, contentW - brandW - max(6, textPad))
            val brandRect = PixelRect(contentX, brandTop, brandW, brandH)
            val dateRect = PixelRect(contentX + contentW - dateW, brandTop + max(0, (brandH - dateH)), dateW, dateH)
            val captionTop = brandRect.maxY + max(4, (bottom * 0.04).roundToInt())
            val captionH = if (hasCaption) (captionFont * 1.3).roundToInt() else 0
            val captionRect = PixelRect(contentX, captionTop, contentW, captionH)

            val stampFont = if (hasStamp) max(9.0, bottom * 0.10) else 0.0
            val stampH = if (hasStamp) (stampFont * 1.25).roundToInt() else 0
            val stampTop = captionRect.maxY + (if (hasCaption) max(3, (bottom * 0.025).roundToInt()) else 0)
            val stampRect = if (hasStamp) PixelRect(contentX, stampTop, contentW, stampH) else null

            return PolaroidFrameLayout(
                photoWidth = width,
                photoHeight = height,
                sideBorder = side,
                topBorder = top,
                bottomBorder = bottom,
                outputWidth = outputWidth,
                outputHeight = outputHeight,
                photoRect = photoRect,
                bottomRect = bottomRect,
                brandRect = brandRect,
                dateRect = dateRect,
                captionRect = captionRect,
                brandFontSize = brandFont,
                dateFontSize = dateFont,
                captionFontSize = captionFont,
                hasCaption = hasCaption,
                backgroundColorHex = 0xF7F4EA,
                inkColorHex = 0x2B2620,
                hasStamp = hasStamp,
                stampRect = stampRect,
                stampFontSize = stampFont
            )
        }
    }
}

// MARK: - 4-Cut Photo Booth (2×2 · 1×4 Strip)

enum class PhotoBoothLayoutMode(val raw: String) {
    GRID_2X2("2x2"), STRIP_1X4("1x4");

    val displayTitle: String get() = if (this == GRID_2X2) "2×2" else "1×4 스트립"
    val columns: Int get() = if (this == GRID_2X2) 2 else 1
    val rows: Int get() = if (this == GRID_2X2) 2 else 4
    val cellCount: Int get() = 4
    val next: PhotoBoothLayoutMode get() = if (this == GRID_2X2) STRIP_1X4 else GRID_2X2
}

enum class PhotoBoothFrameStyle(val raw: String) {
    WHITE("white"), MATTE_BLACK("matteBlack");

    val displayTitle: String get() = if (this == WHITE) "화이트" else "매트 블랙"
    val backgroundHex: Int get() = if (this == WHITE) 0xF6F3EC else 0x111113
    val inkHex: Int get() = if (this == WHITE) 0x17181A else 0xF4F1EA
    val subInkHex: Int get() = if (this == WHITE) 0x55575C else 0x9A9C9F
    val borderHex: Int get() = if (this == WHITE) 0xD6D0C2 else 0x2E3034
}

data class PhotoBoothMetadata(
    val dateText: String,
    val caption: String = "",
    val lookTitle: String = "",
    val stampLine: String = ""
) {
    /** 좌측 하단 각인: "2026.12.18 · 캐논 웜" */
    val dateLine: String
        get() = listOf(dateText, lookTitle).filter { it.isNotEmpty() }.joinToString(" · ")

    companion object {
        fun make(
            date: Date = Date(),
            caption: String = "",
            look: FilmLook? = null,
            calendar: Calendar = DateStampFormatter.defaultCalendar(),
            stampLine: String = ""
        ): PhotoBoothMetadata = PhotoBoothMetadata(
            dateText = DateStampFormatter.leicaDateText(date, calendar),
            caption = caption.trim(),
            lookTitle = look?.displayName ?: "",
            stampLine = stampLine.trim()
        )
    }
}

data class PhotoBoothLayout(
    val mode: PhotoBoothLayoutMode,
    val style: PhotoBoothFrameStyle,
    val cellWidth: Int,
    val cellHeight: Int,
    val outerPadding: Int,
    val gutter: Int,
    val footerHeight: Int,
    val outputWidth: Int,
    val outputHeight: Int,
    val cellRects: List<PixelRect>,
    val footerRect: PixelRect,
    val dateRect: PixelRect,
    val captionRect: PixelRect,
    val dateFontSize: Double,
    val captionFontSize: Double,
    val hasCaption: Boolean,
    val backgroundColorHex: Int,
    val inkHex: Int,
    val subInkHex: Int,
    val borderHex: Int,
    val hasStamp: Boolean = false,
    val stampRect: PixelRect? = null,
    val stampFontSize: Double = 0.0
) {
    companion object {
        fun make(
            mode: PhotoBoothLayoutMode,
            style: PhotoBoothFrameStyle,
            cellWidth: Int,
            cellHeight: Int,
            hasCaption: Boolean = true,
            hasStamp: Boolean = false
        ): PhotoBoothLayout {
            val cw = max(1, cellWidth)
            val ch = max(1, cellHeight)
            val pad = max(14, (minOf(cw, ch) * 0.055).roundToInt())
            val gutter = max(8, (pad * 0.55).toInt())
            val footer = max(48, (pad * 2.2).toInt()) +
                (if (hasCaption) max(20, (pad * 0.7).toInt()) else 0) +
                (if (hasStamp) max(24, (pad * 0.9).toInt()) else 0)
            val columns = mode.columns
            val rows = mode.rows
            val outputWidth = pad * 2 + cw * columns + gutter * (columns - 1)
            val contentHeight = ch * rows + gutter * (rows - 1)
            val outputHeight = pad + contentHeight + footer + pad

            val rects = ArrayList<PixelRect>(4)
            for (row in 0 until rows) {
                for (column in 0 until columns) {
                    rects.add(PixelRect(pad + column * (cw + gutter), pad + row * (ch + gutter), cw, ch))
                }
            }

            val footerTop = pad + contentHeight
            val footerRect = PixelRect(pad, footerTop, outputWidth - pad * 2, footer)
            val innerTop = footerTop + max(8, (footer * 0.20).roundToInt())
            val dateFont = max(10.0, footer * 0.22)
            val captionFont = max(9.0, footer * 0.17)
            val dateH = (dateFont * 1.25).roundToInt()
            val captionH = if (hasCaption) (captionFont * 1.25).roundToInt() else 0
            val contentW = max(20, outputWidth - pad * 2)
            val dateW = max(24, (contentW * 0.36).toInt())
            val dateRect = PixelRect(pad, innerTop, dateW, dateH)
            val captionX = pad + dateW + max(6, gutter)
            val captionW = max(0, (outputWidth - pad) - captionX)
            val captionRect = PixelRect(captionX, innerTop + max(0, (dateH - captionH) / 2), captionW, captionH)

            val stampFont = if (hasStamp) max(9.0, footer * 0.17) else 0.0
            val stampH = if (hasStamp) (stampFont * 1.25).roundToInt() else 0
            val stampTop = innerTop + dateH + max(4, (footer * 0.05).roundToInt())
            val stampRect = if (hasStamp) PixelRect(pad, stampTop, contentW, stampH) else null

            return PhotoBoothLayout(
                mode = mode,
                style = style,
                cellWidth = cw,
                cellHeight = ch,
                outerPadding = pad,
                gutter = gutter,
                footerHeight = footer,
                outputWidth = outputWidth,
                outputHeight = outputHeight,
                cellRects = rects,
                footerRect = footerRect,
                dateRect = dateRect,
                captionRect = captionRect,
                dateFontSize = dateFont,
                captionFontSize = captionFont,
                hasCaption = hasCaption,
                backgroundColorHex = style.backgroundHex,
                inkHex = style.inkHex,
                subInkHex = style.subInkHex,
                borderHex = style.borderHex,
                hasStamp = hasStamp,
                stampRect = stampRect,
                stampFontSize = stampFont
            )
        }
    }
}
