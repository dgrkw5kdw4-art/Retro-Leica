package com.retroleicacam.android.imaging

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Typeface
import com.retroleicacam.android.core.DateStampLayout
import com.retroleicacam.android.core.GalleryPrintFrameStyle
import com.retroleicacam.android.core.GalleryPrintLayout
import com.retroleicacam.android.core.GalleryPrintMetadata
import com.retroleicacam.android.core.LeicaFrameLayout
import com.retroleicacam.android.core.LeicaFrameMetadata
import com.retroleicacam.android.core.LedDotMatrix
import com.retroleicacam.android.core.PhotoBoothFrameStyle
import com.retroleicacam.android.core.PhotoBoothLayout
import com.retroleicacam.android.core.PhotoBoothLayoutMode
import com.retroleicacam.android.core.PhotoBoothMetadata
import com.retroleicacam.android.core.PixelRect
import com.retroleicacam.android.core.PolaroidFrameLayout
import com.retroleicacam.android.core.PolaroidFrameMetadata
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/** 라이카 워터마크 · CCD 날짜 스탬프 · 인화 프레임 · 폴라로이드 · 4컷 포토부스 · 90s 캠코더 오버레이 렌더러. */
object OverlayRenderer {

    private const val RED_DOT = 0xD92B2B
    private const val INK = 0x17181A
    private const val SUB_INK = 0x55575C

    private fun paintFor(
        colorHex: Int,
        size: Float,
        bold: Boolean = false,
        monospace: Boolean = false,
        align: Paint.Align = Paint.Align.LEFT
    ): Paint {
        val family = if (monospace) Typeface.MONOSPACE else Typeface.DEFAULT
        val typeface = if (bold) Typeface.create(family, Typeface.BOLD) else Typeface.create(family, Typeface.NORMAL)
        return Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.rgb((colorHex shr 16) and 0xFF, (colorHex shr 8) and 0xFF, colorHex and 0xFF)
            textSize = size
            this.typeface = typeface
            textAlign = align
        }
    }

    private fun drawTextInRect(
        canvas: Canvas,
        text: String,
        rect: PixelRect,
        fontSize: Double,
        colorHex: Int,
        bold: Boolean = false,
        monospace: Boolean = false,
        align: Paint.Align = Paint.Align.LEFT,
        tracking: Float = 0f
    ) {
        if (text.isEmpty() || rect.width <= 0 || rect.height <= 0) return
        val paint = paintFor(colorHex, fontSize.toFloat(), bold, monospace, Paint.Align.LEFT)
        if (tracking != 0f) paint.letterSpacing = tracking / fontSize.toFloat().coerceAtLeast(1f)
        // 글자가 rect 폭을 넘지 않도록 필요 시 축소
        var textSize = fontSize.toFloat()
        val measured = paint.measureText(text)
        if (measured > rect.width && measured > 0f) {
            textSize = (fontSize * rect.width / measured).coerceAtLeast(6.0).toFloat()
            paint.textSize = textSize
        }
        val fm = paint.fontMetrics
        val baseline = rect.y + (rect.height - (fm.descent - fm.ascent)) / 2f - fm.ascent
        val x = when (align) {
            Paint.Align.CENTER -> rect.x + rect.width / 2f
            Paint.Align.RIGHT -> rect.x + rect.width.toFloat()
            else -> rect.x.toFloat()
        }
        paint.textAlign = align
        canvas.drawText(text, x, baseline, paint)
    }

    // MARK: - Leica 그레이드 워터마크 프레임

    fun composeLeicaFrame(photo: Bitmap, metadata: LeicaFrameMetadata): Bitmap {
        val w = photo.width
        val h = photo.height
        if (w <= 0 || h <= 0) return photo
        val hasStamp = metadata.stampLine.isNotBlank()
        val layout = LeicaFrameLayout.make(w, h, hasStamp = hasStamp)
        val out = Bitmap.createBitmap(layout.outputWidth, layout.outputHeight, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(out)
        canvas.drawColor(Color.rgb(0xF4, 0xF1, 0xEA))
        canvas.drawBitmap(photo, 0f, 0f, null)

        // 사진과 여백 사이 구분선
        val sep = Paint().apply { color = Color.rgb(0xE3, 0xDE, 0xD3) }
        canvas.drawRect(0f, h.toFloat(), layout.outputWidth.toFloat(), h + max(1, layout.footerHeight / 40).toFloat(), sep)

        // 레드닷
        val dot = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.rgb(0xD9, 0x2B, 0x2B) }
        canvas.drawOval(
            RectF(layout.redDotRect.x.toFloat(), layout.redDotRect.y.toFloat(), layout.redDotRect.maxX.toFloat(), layout.redDotRect.maxY.toFloat()),
            dot
        )

        drawTextInRect(canvas, metadata.signature, layout.signatureRect, layout.signatureFontSize, INK, bold = true)
        drawTextInRect(canvas, metadata.secondaryLine, layout.secondaryRect, layout.secondaryFontSize, SUB_INK, bold = false)
        drawTextInRect(canvas, metadata.dateText, layout.dateRect, layout.dateFontSize, INK, bold = true, monospace = true, align = Paint.Align.RIGHT)
        drawTextInRect(canvas, metadata.rightBottomText, layout.presetRect, layout.presetFontSize, SUB_INK, monospace = true, align = Paint.Align.RIGHT)

        if (hasStamp) {
            layout.stampRect?.let { rect ->
                drawTextInRect(canvas, metadata.stampLine, rect, layout.stampFontSize, SUB_INK, bold = true, monospace = true)
            }
        }
        return out
    }

    // MARK: - CCD LED 도트 날짜 스탬프 (+ 시간/장소 각인)

    fun composeDateStamp(photo: Bitmap, text: String, extraLine: String? = null): Bitmap {
        val w = photo.width
        val h = photo.height
        if (w <= 0 || h <= 0 || text.isEmpty()) return photo
        val layout = DateStampLayout.make(w, h, text)
        val dots = LedDotMatrix.dots(text)
        val out = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(out)
        canvas.drawBitmap(photo, 0f, 0f, null)

        val glow = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.argb(0x66, 0xFF, 0x3A, 0x1E)
            maskFilter = android.graphics.BlurMaskFilter(max(2f, layout.dotSize * 0.55f), android.graphics.BlurMaskFilter.Blur.NORMAL)
        }
        val core = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.rgb(0xFF, 0x8A, 0x1E) }
        val hot = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.argb(0x8C, 0xFF, 0xD3, 0x8A) }
        val r = layout.dotSize * 0.22f
        for (d in dots) {
            val rect = layout.rect(d)
            val rf = RectF(rect.x.toFloat(), rect.y.toFloat(), rect.maxX.toFloat(), rect.maxY.toFloat())
            canvas.drawRoundRect(rf, r, r, glow)
        }
        for (d in dots) {
            val rect = layout.rect(d)
            val rf = RectF(rect.x.toFloat(), rect.y.toFloat(), rect.maxX.toFloat(), rect.maxY.toFloat())
            canvas.drawRoundRect(rf, r, r, core)
        }
        val inset = max(0.5f, layout.dotSize * 0.24f)
        for (d in dots) {
            val rect = layout.rect(d)
            val rf = RectF(
                rect.x + inset, rect.y + inset,
                rect.maxX - inset, rect.maxY - inset
            )
            canvas.drawRoundRect(rf, layout.dotSize * 0.15f, layout.dotSize * 0.15f, hot)
        }

        // 시간/장소 각인 (옵션 ON일 때만) — LED 날짜 스탬프 위에 주황 모노스페이스 한 줄
        if (!extraLine.isNullOrBlank()) {
            val font = max(10.0, w * 0.030)
            val paint = paintFor(0xFFC66B, font.toFloat(), bold = true, monospace = true, align = Paint.Align.RIGHT)
            paint.setShadowLayer(max(2.0, font * 0.2).toFloat(), 0f, 0f, Color.argb(0xD0, 0x00, 0x00, 0x00))
            val baseline = layout.originY - max(6.0, font * 0.5).toFloat()
            canvas.drawText(extraLine, (w - layout.trailingMargin).toFloat(), baseline, paint)
        }
        return out
    }

    // MARK: - 라이카 갤러리 인화 프레임

    fun composeGalleryPrint(
        photo: Bitmap,
        metadata: GalleryPrintMetadata,
        style: GalleryPrintFrameStyle
    ): Bitmap {
        val w = photo.width
        val h = photo.height
        if (w <= 0 || h <= 0) return photo
        val hasCaption = metadata.caption.isNotEmpty()
        val hasStamp = metadata.stampLine.isNotEmpty()
        val layout = GalleryPrintLayout.make(w, h, style, hasCaption = hasCaption, hasStamp = hasStamp)
        val out = Bitmap.createBitmap(layout.outputWidth, layout.outputHeight, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(out)
        canvas.drawColor(colorOf(layout.backgroundColorHex))

        canvas.drawBitmap(photo, layout.photoRect.x.toFloat(), layout.photoRect.y.toFloat(), null)

        // 구분선
        val sep = Paint().apply { color = colorOf(layout.separatorColorHex) }
        canvas.drawRect(
            layout.footerRect.x.toFloat(), layout.footerRect.y.toFloat(),
            layout.footerRect.maxX.toFloat(), layout.footerRect.y + max(1, layout.border / 40).toFloat(), sep
        )

        val dot = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = colorOf(layout.redDotColorHex) }
        canvas.drawOval(
            RectF(layout.redDotRect.x.toFloat(), layout.redDotRect.y.toFloat(), layout.redDotRect.maxX.toFloat(), layout.redDotRect.maxY.toFloat()),
            dot
        )

        drawTextInRect(canvas, metadata.brandLabel, layout.brandRect, layout.brandFontSize, layout.inkColorHex, bold = true, tracking = layout.brandFontSize.toFloat() * 0.06f)
        drawTextInRect(canvas, metadata.specLine, layout.specRect, layout.specFontSize, layout.subInkColorHex, tracking = layout.specFontSize.toFloat() * 0.03f)
        drawTextInRect(canvas, metadata.dateLookText, layout.dateRect, layout.dateFontSize, layout.inkColorHex, bold = true, monospace = true, align = Paint.Align.RIGHT)
        if (hasCaption) {
            drawTextInRect(canvas, metadata.caption, layout.captionRect, layout.captionFontSize, layout.inkColorHex)
        }
        if (hasStamp) {
            layout.stampRect?.let {
                drawTextInRect(canvas, metadata.stampLine, it, layout.stampFontSize, layout.inkColorHex, bold = true, monospace = true)
            }
        }
        return out
    }

    // MARK: - 폴라로이드 SX-70 즉석 프레임

    fun composePolaroidFrame(photo: Bitmap, metadata: PolaroidFrameMetadata): Bitmap {
        val w = photo.width
        val h = photo.height
        if (w <= 0 || h <= 0) return photo
        val hasCaption = metadata.caption.isNotEmpty()
        val hasStamp = metadata.stampLine.isNotEmpty()
        val layout = PolaroidFrameLayout.make(w, h, hasCaption = hasCaption, hasStamp = hasStamp)
        val out = Bitmap.createBitmap(layout.outputWidth, layout.outputHeight, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(out)
        canvas.drawColor(colorOf(layout.backgroundColorHex))
        canvas.drawBitmap(photo, layout.photoRect.x.toFloat(), layout.photoRect.y.toFloat(), null)

        drawTextInRect(canvas, metadata.brandLabel, layout.brandRect, layout.brandFontSize, layout.inkColorHex, bold = true)
        drawTextInRect(canvas, metadata.dateText, layout.dateRect, layout.dateFontSize, 0x6E665C, monospace = true, align = Paint.Align.RIGHT)
        if (hasCaption) {
            drawTextInRect(canvas, metadata.caption, layout.captionRect, layout.captionFontSize, layout.inkColorHex)
        }
        if (hasStamp) {
            layout.stampRect?.let {
                drawTextInRect(canvas, metadata.stampLine, it, layout.stampFontSize, 0x6E665C, bold = true, monospace = true)
            }
        }
        return out
    }

    // MARK: - 4컷 포토부스 (2×2 · 1×4)

    fun composePhotoBooth(
        images: List<Bitmap>,
        mode: PhotoBoothLayoutMode,
        style: PhotoBoothFrameStyle,
        metadata: PhotoBoothMetadata,
        cellWidth: Int = 1080,
        cellHeight: Int = 1350
    ): Bitmap? {
        if (images.size < 4) return null
        val hasCaption = metadata.caption.isNotEmpty()
        val hasStamp = metadata.stampLine.isNotEmpty()
        val layout = PhotoBoothLayout.make(mode, style, cellWidth, cellHeight, hasCaption = hasCaption, hasStamp = hasStamp)
        val out = Bitmap.createBitmap(layout.outputWidth, layout.outputHeight, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(out)
        canvas.drawColor(colorOf(layout.backgroundColorHex))

        val borderWidth = max(1, layout.gutter / 8).toFloat()
        val border = Paint().apply { color = colorOf(layout.borderHex) }
        for (i in 0 until 4) {
            val cell = layout.cellRects[i]
            // 얇은 셀 테두리
            canvas.drawRect(cell.x.toFloat(), cell.y.toFloat(), cell.maxX.toFloat(), cell.y + borderWidth, border)
            canvas.drawRect(cell.x.toFloat(), cell.maxY - borderWidth, cell.maxX.toFloat(), cell.maxY.toFloat(), border)
            canvas.drawRect(cell.x.toFloat(), cell.y.toFloat(), cell.x + borderWidth, cell.maxY.toFloat(), border)
            canvas.drawRect(cell.maxX - borderWidth, cell.y.toFloat(), cell.maxX.toFloat(), cell.maxY.toFloat(), border)
            drawAspectFill(canvas, images[i], cell)
        }

        drawTextInRect(canvas, metadata.dateLine, layout.dateRect, layout.dateFontSize, layout.inkHex, bold = true, monospace = true)
        if (hasCaption) {
            drawTextInRect(canvas, metadata.caption, layout.captionRect, layout.captionFontSize, layout.subInkHex, align = Paint.Align.RIGHT)
        }
        if (hasStamp) {
            layout.stampRect?.let {
                drawTextInRect(canvas, metadata.stampLine, it, layout.stampFontSize, layout.inkHex, bold = true, monospace = true)
            }
        }
        return out
    }

    // MARK: - 90s 캠코더 타임스탬프 오버레이 (동영상 프레임 합성용 투명 이미지)

    fun makeCamcorderOverlay(width: Int, height: Int, lines: List<String>): Bitmap? {
        if (width <= 1 || height <= 1 || lines.isEmpty()) return null
        val out = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(out)
        val fontSize = max(14f, height * 0.040f)
        val lineHeight = fontSize * 1.25f
        val padding = max(10f, width * 0.032f)
        val bottomMargin = max(12f, height * 0.045f)
        val paint = paintFor(0xFFC66B, fontSize, bold = true, monospace = true)
        paint.letterSpacing = 0.05f
        paint.setShadowLayer(max(2f, fontSize * 0.18f), 0f, 0f, Color.argb(0xD9, 0, 0, 0))
        lines.forEachIndexed { index, line ->
            val fromBottom = (lines.size - 1 - index).toFloat()
            val baseline = height - bottomMargin - fromBottom * lineHeight - (lineHeight - fontSize) * 0.5f
            canvas.drawText(line, padding, baseline, paint)
        }
        return out
    }

    // MARK: - Helpers

    private fun colorOf(hex: Int): Int = Color.rgb((hex shr 16) and 0xFF, (hex shr 8) and 0xFF, hex and 0xFF)

    private fun drawAspectFill(canvas: Canvas, bitmap: Bitmap, cell: PixelRect) {
        val bw = bitmap.width
        val bh = bitmap.height
        if (bw <= 0 || bh <= 0 || cell.width <= 1 || cell.height <= 1) return
        val scale = max(cell.width.toFloat() / bw, cell.height.toFloat() / bh)
        val dw = bw * scale
        val dh = bh * scale
        val srcW = min(bw, (cell.width / scale).roundToInt().coerceAtLeast(1))
        val srcH = min(bh, (cell.height / scale).roundToInt().coerceAtLeast(1))
        val srcX = (bw - srcW) / 2
        val srcY = (bh - srcH) / 2
        val dst = RectF(cell.x.toFloat(), cell.y.toFloat(), cell.maxX.toFloat(), cell.maxY.toFloat())
        canvas.save()
        canvas.clipRect(dst)
        canvas.drawBitmap(bitmap, Rect(srcX, srcY, srcX + srcW, srcY + srcH), dst, Paint(Paint.FILTER_BITMAP_FLAG))
        canvas.restore()
    }
}
