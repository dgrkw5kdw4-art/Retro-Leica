package com.retroleicacam.android.camera

import android.content.Context
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.Handler
import android.os.Looper
import androidx.media3.common.Effect
import androidx.media3.common.MediaItem
import androidx.media3.common.MimeTypes
import androidx.media3.effect.BitmapOverlay
import androidx.media3.effect.OverlayEffect
import androidx.media3.effect.RgbMatrix
import androidx.media3.transformer.Composition
import androidx.media3.transformer.EditedMediaItem
import androidx.media3.transformer.Effects
import androidx.media3.transformer.ExportException
import androidx.media3.transformer.ExportResult
import androidx.media3.transformer.Transformer
import com.retroleicacam.android.core.ExposureDial
import com.retroleicacam.android.core.FilterParameters
import com.retroleicacam.android.core.RetroSettings
import com.retroleicacam.android.core.VideoGradeRecipe
import com.retroleicacam.android.imaging.OverlayRenderer
import java.io.File
import java.util.Calendar
import java.util.Date
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

/**
 * 빈티지 캠코더로 녹화한 동영상에 필름 룩(선형 색변환 매트릭스)과
 * 선택적 90s 타임코드/날짜 오버레이를 입혀 새 MP4로 저장한다 (Media3 Transformer).
 * 실패하면 null을 돌려주고 호출 측은 원본 녹화 파일을 그대로 사용한다.
 */
object VideoFilmProcessor {

    fun process(
        context: Context,
        inputFile: File,
        settings: RetroSettings,
        timestamp: Date = Date(),
        calendar: Calendar = com.retroleicacam.android.core.DateStampFormatter.defaultCalendar()
    ): File? {
        if (!inputFile.exists() || inputFile.length() <= 0) return null
        val recipe = VideoGradeRecipe.make(settings, timestamp, calendar)
        val outFile = File(context.cacheDir, "retroleica_processed_${timestamp.time}.mp4")
        if (outFile.exists()) outFile.delete()

        return try {
            val params = recipe.filterParameters()
            val effects = ArrayList<Effect>()
            effects.add(matrixEffect(params))
            if (recipe.camcorderOverlayEnabled && recipe.overlayLines.isNotEmpty()) {
                val size = videoSize(inputFile) ?: (1080 to 1920)
                val overlay = OverlayRenderer.makeCamcorderOverlay(size.first, size.second, recipe.overlayLines)
                if (overlay != null) {
                    effects.add(OverlayEffect(listOf(BitmapOverlay.createStaticBitmapOverlay(overlay))))
                }
            }
            val edited = EditedMediaItem.Builder(MediaItem.fromUri(Uri.fromFile(inputFile)))
                .setEffects(Effects(emptyList(), effects))
                .build()

            val latch = CountDownLatch(1)
            var success = false
            val mainHandler = Handler(Looper.getMainLooper())
            mainHandler.post {
                try {
                    val transformer = Transformer.Builder(context)
                        .setAudioMimeType(MimeTypes.AUDIO_AAC)
                        .setVideoMimeType(MimeTypes.VIDEO_H264)
                        .addListener(object : Transformer.Listener {
                            override fun onCompleted(composition: Composition, exportResult: ExportResult) {
                                success = true
                                latch.countDown()
                            }

                            override fun onError(
                                composition: Composition,
                                exportResult: ExportResult,
                                exportException: ExportException
                            ) {
                                latch.countDown()
                            }
                        })
                        .build()
                    transformer.start(edited, outFile.absolutePath)
                } catch (_: Exception) {
                    latch.countDown()
                }
            }
            val finished = latch.await(120, TimeUnit.SECONDS)
            if (finished && success && outFile.exists() && outFile.length() > 0) outFile else {
                runCatching { outFile.delete() }
                null
            }
        } catch (_: Exception) {
            runCatching { outFile.delete() }
            null
        }
    }

    private fun videoSize(file: File): Pair<Int, Int>? {
        val retriever = MediaMetadataRetriever()
        return try {
            retriever.setDataSource(file.absolutePath)
            val w = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH)?.toIntOrNull()
            val h = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT)?.toIntOrNull()
            val rotation = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION)?.toIntOrNull() ?: 0
            if (w == null || h == null || w <= 0 || h <= 0) null
            else if (rotation == 90 || rotation == 270) (h to w) else (w to h)
        } catch (_: Exception) {
            null
        } finally {
            runCatching { retriever.release() }
        }
    }

    /** FilterParameters의 매트릭스·채도·대비·노출을 근사한 선형 4x4 RGB 매트릭스. */
    fun matrixEffect(params: FilterParameters): RgbMatrix {
        val matrix = buildLinearMatrix(params)
        return RgbMatrix { _, _ -> matrix }
    }

    fun buildLinearMatrix(params: FilterParameters): FloatArray {
        val gain = ExposureDial.gain(params.exposureEV)
        val sat = params.saturation
        val contrast = params.contrast
        val bright = params.brightnessOffset
        val lr = 0.299; val lg = 0.587; val lb = 0.114
        // Saturation matrix S (3x3)
        val s = arrayOf(
            doubleArrayOf(lr * (1 - sat) + sat, lg * (1 - sat), lb * (1 - sat)),
            doubleArrayOf(lr * (1 - sat), lg * (1 - sat) + sat, lb * (1 - sat)),
            doubleArrayOf(lr * (1 - sat), lg * (1 - sat), lb * (1 - sat) + sat)
        )
        val m = arrayOf(
            doubleArrayOf(params.matrix.red.r, params.matrix.red.g, params.matrix.red.b, params.matrix.offset.r),
            doubleArrayOf(params.matrix.green.r, params.matrix.green.g, params.matrix.green.b, params.matrix.offset.g),
            doubleArrayOf(params.matrix.blue.r, params.matrix.blue.g, params.matrix.blue.b, params.matrix.offset.b)
        )
        val out = DoubleArray(12)
        for (i in 0 until 3) {
            for (j in 0 until 3) {
                var v = 0.0
                for (k in 0 until 3) v += s[i][k] * m[k][j]
                out[i * 4 + j] = v * gain * contrast
            }
            val off = m[i][3]
            out[i * 4 + 3] = contrast * (off - 0.5) + 0.5 + bright
        }
        // column-major 4x4: columns -> R(0..2,0), G, B, offset
        return floatArrayOf(
            out[0].toFloat(), out[4].toFloat(), out[8].toFloat(), 0f,
            out[1].toFloat(), out[5].toFloat(), out[9].toFloat(), 0f,
            out[2].toFloat(), out[6].toFloat(), out[10].toFloat(), 0f,
            out[3].toFloat(), out[7].toFloat(), out[11].toFloat(), 1f
        )
    }
}
