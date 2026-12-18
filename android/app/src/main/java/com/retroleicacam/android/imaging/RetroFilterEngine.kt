package com.retroleicacam.android.imaging

import android.graphics.Bitmap
import android.graphics.Color
import com.retroleicacam.android.core.ApertureBlur
import com.retroleicacam.android.core.AspectRatio
import com.retroleicacam.android.core.CropCalculator
import com.retroleicacam.android.core.DateStampFormatter
import com.retroleicacam.android.core.ExposureDial
import com.retroleicacam.android.core.FilmLook
import com.retroleicacam.android.core.FilterParameters
import com.retroleicacam.android.core.LeicaFrameMetadataFactory
import com.retroleicacam.android.core.PolaroidFrameMetadata
import com.retroleicacam.android.core.RetroSettings
import java.util.Calendar
import java.util.Date
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.roundToInt

/**
 * RetroLeicaCam 색감 파이프라인 (Android Bitmap 구현).
 *
 * iOS CoreImage 파이프라인과 동일한 순서로 동작한다:
 * 노출 이득 → 컬러 매트릭스 → 채도 → 대비/밝기 → 분할 톤 → (강도 블렌딩)
 * → 블룸 → 할레이션 → (F값 아웃포커싱) → 비네팅 → 그레인 → 오버레이(프레임/스탬프).
 */
object RetroFilterEngine {

    // MARK: - Public API

    /** 카메라 실시간 프리뷰 프레임(작은 크기)에 현재 설정의 필름 룩을 입힌다. */
    fun renderPreviewFrame(src: Bitmap, settings: RetroSettings, focusPoint: Pair<Float, Float>? = null): Bitmap {
        val params = settings.resolvedFilterParameters()
        return applyPipeline(
            src = src,
            params = params,
            apertureBlur = effectiveApertureBlur(settings),
            focusPoint = focusPoint,
            intensity = 1.0,
            applyGrain = true
        )
    }

    /** 고화질 스틸 렌더링(촬영본/갤러리 가져오기): 비율 크롭 → 필터 → 아웃포커싱 → 워터마크/날짜/폴라로이드 프레임. */
    fun renderStill(
        image: Bitmap,
        settings: RetroSettings,
        timestamp: Date = Date(),
        calendar: Calendar = DateStampFormatter.defaultCalendar(),
        applyOverlays: Boolean = true,
        focusPoint: Pair<Float, Float>? = null,
        intensity: Double = 1.0,
        lookOverride: FilmLook? = null,
        maxDimension: Int? = null
    ): Bitmap {
        var working = cropToAspect(image, settings.aspectRatio)
        if (maxDimension != null) {
            val longest = max(working.width, working.height)
            if (longest > maxDimension) {
                val scale = maxDimension.toFloat() / longest
                working = Bitmap.createScaledBitmap(
                    working, max(1, (working.width * scale).roundToInt()), max(1, (working.height * scale).roundToInt()), true
                )
            }
        }
        val params = if (lookOverride != null) {
            lookOverride.filterParameters(settings.ccdGrainStrength, settings.ccdVignetteStrength, settings.exposureEV)
        } else {
            settings.resolvedFilterParameters()
        }
        var result = applyPipeline(
            src = working,
            params = params,
            apertureBlur = effectiveApertureBlur(settings),
            focusPoint = focusPoint,
            intensity = intensity
        )

        if (applyOverlays) {
            val stampLine = settings.stampLine(timestamp, calendar)
            when {
                settings.bodyMode.raw == "leica" && settings.leicaWatermarkEnabled -> {
                    val metadata = settings.leicaMetadata(timestamp, calendar, physicalApertureSupported = false)
                    result = OverlayRenderer.composeLeicaFrame(result, metadata)
                }
                settings.bodyMode.raw == "ccd" && settings.ccdDateStampEnabled -> {
                    val stampText = settings.ccdDateStampText(timestamp, calendar)
                    result = OverlayRenderer.composeDateStamp(result, stampText, stampLine.ifEmpty { null })
                }
                settings.bodyMode.raw == "polaroid" && settings.polaroidFrameEnabled -> {
                    val metadata = PolaroidFrameMetadata.make(caption = "", date = timestamp, calendar = calendar, stampLine = stampLine)
                    result = OverlayRenderer.composePolaroidFrame(result, metadata)
                }
            }
        }
        return result
    }

    /** 후편집·4컷 포토부스용: 비율 크롭 없이 원본 비율 그대로 FilmLook 색감을 intensity(0~1)만큼 입힌다. */
    fun renderEdited(
        image: Bitmap,
        look: FilmLook,
        intensity: Double = 1.0,
        grainStrength: Double = 0.55,
        vignetteStrength: Double = 0.45,
        exposureEV: Double = 0.0,
        maxDimension: Int? = null
    ): Bitmap {
        var working = image
        if (maxDimension != null) {
            val longest = max(working.width, working.height)
            if (longest > maxDimension) {
                val scale = maxDimension.toFloat() / longest
                working = Bitmap.createScaledBitmap(
                    working, max(1, (working.width * scale).roundToInt()), max(1, (working.height * scale).roundToInt()), true
                )
            }
        }
        val params = look.filterParameters(grainStrength, vignetteStrength, exposureEV)
        return applyPipeline(working, params, ApertureBlur.OFF, null, intensity)
    }

    fun cropToAspect(src: Bitmap, aspect: AspectRatio): Bitmap {
        val rect = CropCalculator.centeredCropRect(src.width, src.height, aspect)
        if (rect.x == 0 && rect.y == 0 && rect.width == src.width && rect.height == src.height) return src
        return Bitmap.createBitmap(src, rect.x, rect.y, rect.width, rect.height)
    }

    /** 실제로 적용할 소프트웨어 아웃포커싱 F값 (물리 조리개 미지원 → 제안 보케 폴백). */
    fun effectiveApertureBlur(settings: RetroSettings): ApertureBlur {
        if (settings.apertureBlur != ApertureBlur.OFF) return settings.apertureBlur
        if (settings.physicalAperture.fNumber != null) {
            // Android 기기에서는 물리 가변 조리개를 제어하지 않으므로 같은 F값의 SIM 보케로 폴백
            return settings.physicalAperture.suggestedBokehFallback
        }
        return ApertureBlur.OFF
    }

    // MARK: - Pipeline

    private fun applyPipeline(
        src: Bitmap,
        params: FilterParameters,
        apertureBlur: ApertureBlur,
        focusPoint: Pair<Float, Float>?,
        intensity: Double,
        applyGrain: Boolean = true
    ): Bitmap {
        if (src.width <= 0 || src.height <= 0) return src
        val working = src.copy(Bitmap.Config.ARGB_8888, true)
        val w = working.width
        val h = working.height
        val pixels = IntArray(w * h)
        working.getPixels(pixels, 0, w, 0, 0, w, h)

        // 1) 컬러 파이프라인 + 강도 블렌딩
        val colored = applyColorPipeline(pixels, params, intensity)

        // 2) 블룸
        var out = colored
        if (params.bloomIntensity > 0.001) {
            out = applyBloom(out, w, h, params.bloomIntensity, params.bloomRadiusPercent)
        }

        // 3) 할레이션 (따뜻한 붉은 기운)
        if (params.halationIntensity > 0.001) {
            out = applyHalation(out, w, h, params.halationIntensity)
        }

        // 4) 선택한 F값 아웃포커싱 (초점 중심 방사형 보케)
        if (apertureBlur.blurStrength > 0.001) {
            out = applyOutOfFocus(out, w, h, apertureBlur, focusPoint)
        }

        // 5) 비네팅
        if (params.vignetteIntensity > 0.001) {
            out = applyVignette(out, w, h, params.vignetteIntensity)
        }

        // 6) 센서 그레인
        if (applyGrain && params.grainStrength > 0.001) {
            out = applyGrain(out, w, h, params.grainStrength)
        }

        val result = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        result.setPixels(out, 0, w, 0, 0, w, h)
        return result
    }

    /** 픽셀 하나(ARGB IntArray)에 노출·매트릭스·채도·대비·분할톤을 적용하고 intensity로 원본과 블렌딩한다. */
    private fun applyColorPipeline(pixels: IntArray, params: FilterParameters, intensityRaw: Double): IntArray {
        val count = pixels.size
        val out = IntArray(count)
        val t = if (!intensityRaw.isFinite()) 1.0 else min(1.0, max(0.0, intensityRaw))
        val inv = 1.0 - t
        val gain = ExposureDial.gain(params.exposureEV)

        val rr = params.matrix.red.r; val rg = params.matrix.red.g; val rb = params.matrix.red.b; val ro = params.matrix.offset.r
        val gr = params.matrix.green.r; val gg = params.matrix.green.g; val gb = params.matrix.green.b; val go = params.matrix.offset.g
        val br = params.matrix.blue.r; val bg = params.matrix.blue.g; val bb = params.matrix.blue.b; val bo = params.matrix.offset.b

        val sat = params.saturation
        val hasSat = abs(sat - 1.0) > 1e-9
        val contrast = params.contrast
        val bright = params.brightnessOffset
        val hasContrast = abs(contrast - 1.0) > 1e-9 || abs(bright) > 1e-9

        val sStr = params.shadowTintStrength
        val hStr = params.highlightTintStrength
        val hasTint = sStr > 1e-9 || hStr > 1e-9
        val sr = params.shadowTint.r; val sg = params.shadowTint.g; val sb = params.shadowTint.b
        val hr = params.highlightTint.r; val hg = params.highlightTint.g; val hb = params.highlightTint.b

        for (i in 0 until count) {
            val c = pixels[i]
            val or = ((c shr 16) and 0xFF) / 255.0
            val og = ((c shr 8) and 0xFF) / 255.0
            val ob = (c and 0xFF) / 255.0

            val r0 = or * gain
            val g0 = og * gain
            val b0 = ob * gain

            var r = clamp01(rr * r0 + rg * g0 + rb * b0 + ro)
            var g = clamp01(gr * r0 + gg * g0 + gb * b0 + go)
            var b = clamp01(br * r0 + bg * g0 + bb * b0 + bo)

            if (hasSat) {
                val y = 0.299 * r + 0.587 * g + 0.114 * b
                r = clamp01(y + (r - y) * sat)
                g = clamp01(y + (g - y) * sat)
                b = clamp01(y + (b - y) * sat)
            }

            if (hasContrast) {
                r = clamp01((r - 0.5) * contrast + 0.5 + bright)
                g = clamp01((g - 0.5) * contrast + 0.5 + bright)
                b = clamp01((b - 0.5) * contrast + 0.5 + bright)
            }

            if (hasTint) {
                val y = 0.299 * r + 0.587 * g + 0.114 * b
                val sw = (1.0 - y) * (1.0 - y) * sStr
                val hw = y * y * hStr
                r = clamp01(r + sr * sw + hr * hw)
                g = clamp01(g + sg * sw + hg * hw)
                b = clamp01(b + sb * sw + hb * hw)
            }

            if (t < 0.999) {
                r = or * inv + r * t
                g = og * inv + g * t
                b = ob * inv + b * t
            }

            out[i] = (0xFF shl 24) or ((r * 255.0 + 0.5).toInt().coerceIn(0, 255) shl 16) or
                ((g * 255.0 + 0.5).toInt().coerceIn(0, 255) shl 8) or
                (b * 255.0 + 0.5).toInt().coerceIn(0, 255)
        }
        return out
    }

    private fun clamp01(v: Double): Double = if (v < 0.0) 0.0 else if (v > 1.0) 1.0 else v

    // MARK: - Bloom / Halation

    private fun applyBloom(pixels: IntArray, w: Int, h: Int, intensity: Double, radiusPercent: Double): IntArray {
        val minSide = min(w, h)
        val radius = max(2f, (minSide * radiusPercent / 100.0).toFloat())
        val smallW = max(1, min(w, 160)); val smallH = max(1, (h * smallW / w.toDouble()).roundToInt())
        val small = downsampleBrightPass(pixels, w, h, smallW, smallH)
        val smallRadius = max(1, (radius * smallW / w).roundToInt())
        val blurredSmall = boxBlur(small, smallW, smallH, smallRadius)
        val blurred = upscaleInts(blurredSmall, smallW, smallH, w, h)
        val amount = min(1.0, max(0.0, intensity))
        val out = IntArray(pixels.size)
        for (i in pixels.indices) {
            val a = pixels[i]
            val b = blurred[i]
            val ar = (a shr 16) and 0xFF; val ag = (a shr 8) and 0xFF; val ab = a and 0xFF
            val br = ((b shr 16) and 0xFF) * amount
            val bg = ((b shr 8) and 0xFF) * amount
            val bb = (b and 0xFF) * amount
            // screen blend
            val rr = (255.0 - (255.0 - ar) * (255.0 - min(255.0, br)) / 255.0).toInt().coerceIn(0, 255)
            val rg = (255.0 - (255.0 - ag) * (255.0 - min(255.0, bg)) / 255.0).toInt().coerceIn(0, 255)
            val rb = (255.0 - (255.0 - ab) * (255.0 - min(255.0, bb)) / 255.0).toInt().coerceIn(0, 255)
            out[i] = (0xFF shl 24) or (rr shl 16) or (rg shl 8) or rb
        }
        return out
    }

    /** 밝은 부분만 뽑아 축소한 버퍼 (임계값 0.55 이상). */
    private fun downsampleBrightPass(pixels: IntArray, w: Int, h: Int, sw: Int, sh: Int): IntArray {
        val out = IntArray(sw * sh)
        for (sy in 0 until sh) {
            val y0 = (sy * h / sh); val y1 = max(y0 + 1, ((sy + 1) * h / sh))
            for (sx in 0 until sw) {
                val x0 = (sx * w / sw); val x1 = max(x0 + 1, ((sx + 1) * w / sw))
                var ar = 0; var ag = 0; var ab = 0; var n = 0
                for (y in y0 until min(y1, h)) for (x in x0 until min(x1, w)) {
                    val c = pixels[y * w + x]
                    val r = (c shr 16) and 0xFF; val g = (c shr 8) and 0xFF; val b = c and 0xFF
                    val luma = (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255.0
                    val k = if (luma > 0.55) ((luma - 0.55) / 0.45) else 0.0
                    ar += (r * k).toInt(); ag += (g * k).toInt(); ab += (b * k).toInt(); n++
                }
                if (n > 0) {
                    out[sy * sw + sx] = (0xFF shl 24) or ((ar / n) shl 16) or ((ag / n) shl 8) or (ab / n)
                }
            }
        }
        return out
    }

    private fun applyHalation(pixels: IntArray, w: Int, h: Int, intensity: Double): IntArray {
        val minSide = min(w, h)
        val radius = max(2.0, minSide * 0.012)
        val sw = max(1, min(w, 200)); val sh = max(1, (h * sw / w.toDouble()).roundToInt())
        val small = downsampleInts(pixels, w, h, sw, sh)
        val blurredSmall = boxBlur(small, sw, sh, max(1, (radius * sw / w).roundToInt()))
        val blurred = upscaleInts(blurredSmall, sw, sh, w, h)
        val amount = min(1.0, max(0.0, intensity)) * 0.9
        val out = IntArray(pixels.size)
        for (i in pixels.indices) {
            val a = pixels[i]; val b = blurred[i]
            val ar = (a shr 16) and 0xFF; val ag = (a shr 8) and 0xFF; val ab = a and 0xFF
            val tr = min(255.0, ((b shr 16) and 0xFF) * 1.25) * amount
            val tg = min(255.0, ((b shr 8) and 0xFF) * 0.68) * amount
            val tb = min(255.0, (b and 0xFF) * 0.44) * amount
            val rr = (255.0 - (255.0 - ar) * (255.0 - tr) / 255.0).toInt().coerceIn(0, 255)
            val rg = (255.0 - (255.0 - ag) * (255.0 - tg) / 255.0).toInt().coerceIn(0, 255)
            val rb = (255.0 - (255.0 - ab) * (255.0 - tb) / 255.0).toInt().coerceIn(0, 255)
            out[i] = (0xFF shl 24) or (rr shl 16) or (rg shl 8) or rb
        }
        return out
    }

    // MARK: - Out of Focus (Simulated Aperture Bokeh)

    private fun applyOutOfFocus(
        pixels: IntArray,
        w: Int,
        h: Int,
        aperture: ApertureBlur,
        focusPoint: Pair<Float, Float>?
    ): IntArray {
        val minSide = min(w, h)
        val radius = max(1f, aperture.blurRadius(minSide.toFloat()))
        val sw = max(1, min(w, max(16, (w * 4f / radius).roundToInt())))
        val sh = max(1, (h * sw / w.toDouble()).roundToInt())
        val small = downsampleInts(pixels, w, h, sw, sh)
        val blurredSmall = boxBlur(small, sw, sh, max(1, (radius * sw / w).roundToInt()))
        val blurred = upscaleInts(blurredSmall, sw, sh, w, h)

        val fx = ((focusPoint?.first ?: 0.5f).coerceIn(0f, 1f)) * w
        val fy = ((focusPoint?.second ?: 0.5f).coerceIn(0f, 1f)) * h
        val inner = minSide * 0.16
        val outer = minSide * 0.52
        val out = IntArray(pixels.size)
        for (y in 0 until h) {
            val dy = y - fy
            for (x in 0 until w) {
                val dx = x - fx
                val dist = kotlin.math.sqrt(dx * dx + dy * dy)
                val weight = when {
                    dist <= inner -> 0.0
                    dist >= outer -> 1.0
                    else -> ((dist - inner) / (outer - inner)).toDouble()
                }
                val i = y * w + x
                if (weight <= 0.0) {
                    out[i] = pixels[i]
                } else {
                    val a = pixels[i]; val b = blurred[i]
                    val inv = 1.0 - weight
                    val ar = ((a shr 16) and 0xFF) * inv + ((b shr 16) and 0xFF) * weight
                    val ag = (((a shr 8) and 0xFF) * inv + ((b shr 8) and 0xFF) * weight)
                    val ab = ((a and 0xFF) * inv + (b and 0xFF) * weight)
                    out[i] = (0xFF shl 24) or (ar.toInt().coerceIn(0, 255) shl 16) or
                        (ag.toInt().coerceIn(0, 255) shl 8) or ab.toInt().coerceIn(0, 255)
                }
            }
        }
        return out
    }

    // MARK: - Vignette & Grain

    private fun applyVignette(pixels: IntArray, w: Int, h: Int, intensity: Double): IntArray {
        val minSide = min(w, h)
        val cx = w / 2f; val cy = h / 2f
        val radius = minSide * 0.72f
        val amount = min(1.0, max(0.0, intensity))
        val out = IntArray(pixels.size)
        var i = 0
        for (y in 0 until h) {
            val dy = y - cy
            for (x in 0 until w) {
                val dx = x - cx
                val dist = kotlin.math.sqrt(dx * dx + dy * dy) / radius
                val tt = min(1.0, dist.toDouble())
                val factor = 1.0 - amount * tt * tt * 0.85
                val c = pixels[i]
                val r = (((c shr 16) and 0xFF) * factor).toInt().coerceIn(0, 255)
                val g = (((c shr 8) and 0xFF) * factor).toInt().coerceIn(0, 255)
                val b = ((c and 0xFF) * factor).toInt().coerceIn(0, 255)
                out[i] = (0xFF shl 24) or (r shl 16) or (g shl 8) or b
                i++
            }
        }
        return out
    }

    private fun applyGrain(pixels: IntArray, w: Int, h: Int, strength: Double): IntArray {
        val amount = min(1.0, max(0.0, strength))
        val out = IntArray(pixels.size)
        var i = 0
        for (y in 0 until h) {
            for (x in 0 until w) {
                val c = pixels[i]
                var seed = x * 374761393 + y * 668265263
                seed = (seed xor (seed ushr 13)) * 1274126177
                seed = seed xor (seed ushr 16)
                val noise = ((seed and 0xFFFF) / 32767.5 - 1.0) * amount * 0.11
                var r = ((c shr 16) and 0xFF) / 255.0
                var g = ((c shr 8) and 0xFF) / 255.0
                var b = (c and 0xFF) / 255.0
                r = (r + noise * (0.4 + 0.6 * (1.0 - r))).coerceIn(0.0, 1.0)
                g = (g + noise * (0.4 + 0.6 * (1.0 - g))).coerceIn(0.0, 1.0)
                b = (b + noise * (0.4 + 0.6 * (1.0 - b))).coerceIn(0.0, 1.0)
                out[i] = (0xFF shl 24) or ((r * 255.0).toInt() shl 16) or ((g * 255.0).toInt() shl 8) or (b * 255.0).toInt()
                i++
            }
        }
        return out
    }

    // MARK: - Bitmap helpers (downsample / box blur / upscale)

    private fun downsampleInts(pixels: IntArray, w: Int, h: Int, sw: Int, sh: Int): IntArray {
        if (sw == w && sh == h) return pixels.copyOf()
        val out = IntArray(sw * sh)
        for (sy in 0 until sh) {
            val y = min(h - 1, sy * h / sh)
            val srcRow = y * w
            for (sx in 0 until sw) {
                val x = min(w - 1, sx * w / sw)
                out[sy * sw + sx] = pixels[srcRow + x]
            }
        }
        return out
    }

    private fun upscaleInts(small: IntArray, sw: Int, sh: Int, w: Int, h: Int): IntArray {
        if (sw == w && sh == h) return small
        val out = IntArray(w * h)
        for (y in 0 until h) {
            val fy = (y + 0.5f) * sh / h - 0.5f
            val y0 = fy.toInt().coerceIn(0, sh - 1); val y1 = (y0 + 1).coerceAtMost(sh - 1)
            val wy = (fy - y0).coerceIn(0f, 1f)
            for (x in 0 until w) {
                val fx = (x + 0.5f) * sw / w - 0.5f
                val x0 = fx.toInt().coerceIn(0, sw - 1); val x1 = (x0 + 1).coerceAtMost(sw - 1)
                val wx = (fx - x0).coerceIn(0f, 1f)
                val c00 = small[y0 * sw + x0]; val c10 = small[y0 * sw + x1]
                val c01 = small[y1 * sw + x0]; val c11 = small[y1 * sw + x1]
                val r = bilinear((c00 shr 16) and 0xFF, (c10 shr 16) and 0xFF, (c01 shr 16) and 0xFF, (c11 shr 16) and 0xFF, wx, wy)
                val g = bilinear((c00 shr 8) and 0xFF, (c10 shr 8) and 0xFF, (c01 shr 8) and 0xFF, (c11 shr 8) and 0xFF, wx, wy)
                val b = bilinear(c00 and 0xFF, c10 and 0xFF, c01 and 0xFF, c11 and 0xFF, wx, wy)
                out[y * w + x] = (0xFF shl 24) or (r shl 16) or (g shl 8) or b
            }
        }
        return out
    }

    private fun bilinear(c00: Int, c10: Int, c01: Int, c11: Int, wx: Float, wy: Float): Int {
        val top = c00 + (c10 - c00) * wx
        val bottom = c01 + (c11 - c01) * wx
        return (top + (bottom - top) * wy).roundToInt().coerceIn(0, 255)
    }

    /** 분리형 박스 블러 (O(n), 채널별 슬라이딩 윈도우). */
    fun boxBlur(pixels: IntArray, w: Int, h: Int, radius: Int): IntArray {
        if (radius <= 0 || w <= 0 || h <= 0) return pixels.copyOf()
        val r = min(radius, max(w, h))
        val temp = IntArray(w * h)
        val window = 2 * r + 1
        // Horizontal
        for (y in 0 until h) {
            val row = y * w
            var ar = 0L; var ag = 0L; var ab = 0L
            for (k in -r..r) {
                val x = k.coerceIn(0, w - 1)
                val c = pixels[row + x]
                ar += (c shr 16) and 0xFF; ag += (c shr 8) and 0xFF; ab += c and 0xFF
            }
            for (x in 0 until w) {
                temp[row + x] = (0xFF shl 24) or ((ar / window).toInt() shl 16) or ((ag / window).toInt() shl 8) or (ab / window).toInt()
                val addX = (x + r + 1).coerceAtMost(w - 1)
                val remX = (x - r).coerceAtLeast(0)
                val add = pixels[row + addX]; val rem = pixels[row + remX]
                ar += ((add shr 16) and 0xFF) - ((rem shr 16) and 0xFF)
                ag += ((add shr 8) and 0xFF) - ((rem shr 8) and 0xFF)
                ab += (add and 0xFF) - (rem and 0xFF)
            }
        }
        // Vertical
        val out = IntArray(w * h)
        for (x in 0 until w) {
            var ar = 0L; var ag = 0L; var ab = 0L
            for (k in -r..r) {
                val y = k.coerceIn(0, h - 1)
                val c = temp[y * w + x]
                ar += (c shr 16) and 0xFF; ag += (c shr 8) and 0xFF; ab += c and 0xFF
            }
            for (y in 0 until h) {
                out[y * w + x] = (0xFF shl 24) or ((ar / window).toInt() shl 16) or ((ag / window).toInt() shl 8) or (ab / window).toInt()
                val addY = (y + r + 1).coerceAtMost(h - 1)
                val remY = (y - r).coerceAtLeast(0)
                val add = temp[addY * w + x]; val rem = temp[remY * w + x]
                ar += ((add shr 16) and 0xFF) - ((rem shr 16) and 0xFF)
                ag += ((add shr 8) and 0xFF) - ((rem shr 8) and 0xFF)
                ab += (add and 0xFF) - (rem and 0xFF)
            }
        }
        return out
    }
}
