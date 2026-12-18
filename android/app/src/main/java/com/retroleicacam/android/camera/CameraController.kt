package com.retroleicacam.android.camera

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.hardware.camera2.CaptureRequest
import android.os.SystemClock
import android.util.Size
import androidx.camera.camera2.interop.Camera2CameraControl
import androidx.camera.camera2.interop.CaptureRequestOptions
import androidx.camera.core.Camera
import androidx.camera.core.CameraSelector
import androidx.camera.core.FocusMeteringAction
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.ImageCapture
import androidx.camera.core.ImageCaptureException
import androidx.camera.core.ImageProxy
import androidx.camera.core.Preview
import androidx.camera.core.resolutionselector.ResolutionSelector
import androidx.camera.core.resolutionselector.ResolutionStrategy
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.camera.video.FallbackStrategy
import androidx.camera.video.FileOutputOptions
import androidx.camera.video.Quality
import androidx.camera.video.QualitySelector
import androidx.camera.video.Recorder
import androidx.camera.video.Recording
import androidx.camera.video.VideoCapture
import androidx.camera.video.VideoRecordEvent
import androidx.camera.view.PreviewView
import androidx.core.content.ContextCompat
import androidx.lifecycle.LifecycleOwner
import com.retroleicacam.android.core.CameraPosition
import com.retroleicacam.android.core.CaptureMode
import com.retroleicacam.android.core.ExposureControlMode
import com.retroleicacam.android.core.FlashMode
import com.retroleicacam.android.core.HistogramCalculator
import com.retroleicacam.android.core.LuminanceHistogram
import com.retroleicacam.android.core.ManualExposure
import com.retroleicacam.android.core.OpticalZoomLevel
import com.retroleicacam.android.core.OpticalZoomMapping
import com.retroleicacam.android.core.PhotoResolution
import com.retroleicacam.android.core.RetroSettings
import com.retroleicacam.android.imaging.RetroFilterEngine
import java.io.File
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import kotlin.math.max
import kotlin.math.roundToInt

/**
 * CameraX 기반 라이브 뷰파인더(실시간 필터 프리뷰 + 32빈 히스토그램) · 사진 촬영 · 동영상 녹화(오디오 포함).
 * 줌(0.5x~8x) · 플래시 · 지속광 라이트(Torch) · 노출 보정(EV) · 수동 노출(Camera2 Interop) · 탭 포커스 지원.
 */
class CameraController(
    private val context: Context,
    private val lifecycleOwner: LifecycleOwner,
    private val previewView: PreviewView,
    private val callbacks: Callbacks
) {
    interface Callbacks {
        fun onPreviewFrame(bitmap: Bitmap, histogram: LuminanceHistogram)
        fun onPhotoCaptured(jpegBytes: ByteArray, timestampMillis: Long)
        fun onVideoRecorded(file: File, timestampMillis: Long)
        fun onRecordingStateChanged(isRecording: Boolean)
        fun onStatus(message: String)
        fun onCapabilities(zoomLevels: List<OpticalZoomLevel>, maxMegapixels: Double, hasTorch: Boolean)
    }

    private val analysisExecutor = Executors.newSingleThreadExecutor()
    private val mainExecutor = ContextCompat.getMainExecutor(context)

    private var cameraProvider: ProcessCameraProvider? = null
    private var camera: Camera? = null
    private var imageCapture: ImageCapture? = null
    private var videoCapture: VideoCapture<Recorder>? = null
    private var recording: Recording? = null
    private var recordingFile: File? = null
    private var recordingStartMillis: Long = 0L

    private var latestSettings: RetroSettings = RetroSettings()
    private var boundResolution: PhotoResolution? = null
    private var boundPosition: CameraPosition? = null
    private var minZoom = 1f
    private var maxZoom = 8f
    private var supportsBothPhotoAndVideo = true

    @Volatile
    private var previewFocusPoint: Pair<Float, Float>? = null
    @Volatile
    private var lastPreviewTime = 0L
    @Volatile
    private var closed = false

    val isRecording: Boolean get() = recording != null

    fun start(settings: RetroSettings) {
        latestSettings = settings
        closed = false
        val future = ProcessCameraProvider.getInstance(context)
        future.addListener({
            try {
                cameraProvider = future.get()
                bindUseCases(settings)
            } catch (e: Exception) {
                callbacks.onStatus("카메라 초기화 실패: ${e.message ?: "알 수 없는 오류"}")
            }
        }, mainExecutor)
    }

    fun stop() {
        closed = true
        runCatching { recording?.stop() }
        recording = null
        runCatching { cameraProvider?.unbindAll() }
        camera = null
        imageCapture = null
        videoCapture = null
        analysisExecutor.shutdownNow()
    }

    /** 설정 변경 시 호출. 리바인딩이 필요한 변경(전/후면, 해상도, 캡처 모드)이면 자동으로 다시 바인딩한다. */
    fun updateSettings(settings: RetroSettings) {
        val previous = latestSettings
        latestSettings = settings
        val needsRebind = previous.cameraPosition != settings.cameraPosition ||
            previous.photoResolution != settings.photoResolution ||
            previous.captureMode != settings.captureMode
        if (needsRebind && cameraProvider != null && !isRecording) {
            bindUseCases(settings)
        } else {
            applyRuntimeSettings(settings)
        }
    }

    private fun bindUseCases(settings: RetroSettings) {
        val provider = cameraProvider ?: return
        val selector = CameraSelector.Builder()
            .requireLensFacing(if (settings.cameraPosition == CameraPosition.FRONT) CameraSelector.LENS_FACING_FRONT else CameraSelector.LENS_FACING_BACK)
            .build()

        fun buildPreview() = Preview.Builder().build().also { it.setSurfaceProvider(previewView.surfaceProvider) }

        val analysis = ImageAnalysis.Builder()
            .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST)
            .setOutputImageFormat(ImageAnalysis.OUTPUT_IMAGE_FORMAT_RGBA_8888)
            .setResolutionSelector(
                ResolutionSelector.Builder()
                    .setResolutionStrategy(ResolutionStrategy(Size(640, 480), ResolutionStrategy.FALLBACK_RULE_CLOSEST_HIGHER_THEN_LOWER))
                    .build()
            )
            .build()
        analysis.setAnalyzer(analysisExecutor) { proxy -> analyze(proxy) }

        val capture = ImageCapture.Builder()
            .setCaptureMode(ImageCapture.CAPTURE_MODE_MINIMIZE_LATENCY)
            .setFlashMode(flashModeFor(settings.flashMode))
            .setResolutionSelector(captureResolutionSelector(settings.photoResolution))
            .build()

        val recorder = Recorder.Builder()
            .setQualitySelector(QualitySelector.from(Quality.FHD, FallbackStrategy.higherQualityOrLowerThan(Quality.SD)))
            .build()
        val video = VideoCapture.withOutput(recorder)

        provider.unbindAll()
        var bound: Camera? = null
        var usedCapture: ImageCapture? = null
        var usedVideo: VideoCapture<Recorder>? = null

        // 1) Preview + Analysis + ImageCapture + VideoCapture 동시 바인딩 시도
        runCatching {
            bound = provider.bindToLifecycle(lifecycleOwner, selector, buildPreview(), analysis, capture, video)
            usedCapture = capture
            usedVideo = video
            supportsBothPhotoAndVideo = true
        }.onFailure {
            // 2) 기기가 동시 바인딩을 지원하지 않으면 현재 캡처 모드에 맞춰 바인딩
            provider.unbindAll()
            supportsBothPhotoAndVideo = false
            runCatching {
                if (settings.captureMode == CaptureMode.VIDEO) {
                    bound = provider.bindToLifecycle(lifecycleOwner, selector, buildPreview(), analysis, video)
                    usedVideo = video
                } else {
                    bound = provider.bindToLifecycle(lifecycleOwner, selector, buildPreview(), analysis, capture)
                    usedCapture = capture
                }
            }.onFailure { e ->
                callbacks.onStatus("카메라를 시작하지 못했습니다: ${e.message ?: "오류"}")
            }
        }

        camera = bound
        imageCapture = usedCapture
        videoCapture = usedVideo
        boundResolution = settings.photoResolution
        boundPosition = settings.cameraPosition

        bound?.cameraInfo?.zoomState?.value?.let {
            minZoom = it.minZoomRatio
            maxZoom = it.maxZoomRatio
        }
        val levels = OpticalZoomLevel.availableLevels(minZoom.toDouble(), maxZoom.toDouble()).ifEmpty { listOf(OpticalZoomLevel.X1) }
        val hasTorch = bound?.cameraInfo?.hasFlashUnit() ?: false
        callbacks.onCapabilities(levels, 48.0, hasTorch)
        applyRuntimeSettings(settings)
    }

    private fun captureResolutionSelector(resolution: PhotoResolution): ResolutionSelector {
        val target = when (resolution) {
            PhotoResolution.MP12 -> Size(4000, 3000)
            PhotoResolution.MP24 -> Size(6000, 4500)
            PhotoResolution.MP48 -> Size(8000, 6000)
        }
        return ResolutionSelector.Builder()
            .setResolutionStrategy(ResolutionStrategy(target, ResolutionStrategy.FALLBACK_RULE_CLOSEST_LOWER_THEN_HIGHER))
            .build()
    }

    private fun flashModeFor(mode: FlashMode): Int = when (mode) {
        FlashMode.AUTO -> ImageCapture.FLASH_MODE_AUTO
        FlashMode.ON -> ImageCapture.FLASH_MODE_ON
        FlashMode.OFF -> ImageCapture.FLASH_MODE_OFF
    }

    private fun applyRuntimeSettings(settings: RetroSettings) {
        val cam = camera ?: return
        val hasTorch = cam.cameraInfo.hasFlashUnit()

        // 광학 줌 (기기 min/max 범위로 안전 클램프)
        runCatching {
            val factor = OpticalZoomMapping.resolvedZoomFactor(settings.zoomLevel, emptyList(), minZoom.toDouble(), maxZoom.toDouble())
            cam.cameraControl.setZoomRatio(factor.toFloat())
        }

        // 플래시 모드
        runCatching { imageCapture?.flashMode = flashModeFor(settings.flashMode) }

        // 지속광 라이트 (후면 카메라에서만)
        runCatching {
            val wantTorch = settings.effectiveTorchMode(hasTorch) == com.retroleicacam.android.core.TorchSetting.ON
            cam.cameraControl.enableTorch(wantTorch)
        }

        // 노출 보정 EV (하드웨어 범위로 클램프)
        runCatching {
            val state = cam.cameraInfo.exposureState
            if (state.isExposureCompensationSupported) {
                val step = state.exposureCompensationStep.toDouble().takeIf { it > 0 } ?: 0.0
                val range = state.exposureCompensationRange
                if (step > 0) {
                    val idx = (settings.exposureEV / step).roundToInt().coerceIn(range.lower, range.upper)
                    cam.cameraControl.setExposureCompensationIndex(idx)
                }
            }
        }

        // 수동 노출 (AUTO / M) — Camera2 Interop
        runCatching {
            val c2 = Camera2CameraControl.from(cam.cameraControl)
            val builder = CaptureRequestOptions.Builder()
            if (settings.exposureMode == ExposureControlMode.MANUAL) {
                val exposureNs = (ManualExposure.clampedShutter(settings.manualShutterSeconds) * 1_000_000_000.0).toLong()
                val iso = ManualExposure.clampedISO(settings.manualISO).toInt()
                val frameNs = max(exposureNs, (1.0 / 30.0 * 1_000_000_000.0).toLong())
                builder.setCaptureRequestOption(CaptureRequest.CONTROL_AE_MODE, CaptureRequest.CONTROL_AE_MODE_OFF)
                builder.setCaptureRequestOption(CaptureRequest.SENSOR_SENSITIVITY, iso)
                builder.setCaptureRequestOption(CaptureRequest.SENSOR_EXPOSURE_TIME, exposureNs)
                builder.setCaptureRequestOption(CaptureRequest.SENSOR_FRAME_DURATION, frameNs)
            } else {
                builder.setCaptureRequestOption(CaptureRequest.CONTROL_AE_MODE, CaptureRequest.CONTROL_AE_MODE_ON)
            }
            c2.setCaptureRequestOptions(builder.build())
        }
    }

    // MARK: - Analysis (실시간 필터 프리뷰 + 히스토그램)

    private fun analyze(proxy: ImageProxy) {
        if (closed) {
            proxy.close()
            return
        }
        try {
            val now = SystemClock.uptimeMillis()
            if (now - lastPreviewTime < 66) { // 약 15fps
                proxy.close()
                return
            }
            lastPreviewTime = now
            val settings = latestSettings
            val src: Bitmap = proxy.toBitmap()
            val longest = max(src.width, src.height)
            val target = 420
            val scaled = if (longest > target) {
                val s = target.toFloat() / longest
                Bitmap.createScaledBitmap(src, max(1, (src.width * s).roundToInt()), max(1, (src.height * s).roundToInt()), true)
            } else src

            // 32빈 휘도 히스토그램
            val hist = computeHistogram(scaled)

            // 실시간 필름 룩 프리뷰
            val filtered = RetroFilterEngine.renderPreviewFrame(scaled, settings, previewFocusPoint)
            if (scaled !== src) src.recycle()
            if (closed) return
            mainExecutor.execute { callbacks.onPreviewFrame(filtered, hist) }
        } catch (_: Exception) {
            // 프레임 처리 실패는 조용히 무시하고 다음 프레임을 기다린다
        } finally {
            runCatching { proxy.close() }
        }
    }

    private fun computeHistogram(bitmap: Bitmap): LuminanceHistogram {
        val w = bitmap.width
        val h = bitmap.height
        val pixels = IntArray(w * h)
        bitmap.getPixels(pixels, 0, w, 0, 0, w, h)
        val bins = DoubleArray(LuminanceHistogram.BIN_COUNT)
        var samples = 0
        val step = max(1, max(w, h) / 120)
        var y = 0
        while (y < h) {
            var x = 0
            while (x < w) {
                val c = pixels[y * w + x]
                val r = ((c shr 16) and 0xFF) / 255.0
                val g = ((c shr 8) and 0xFF) / 255.0
                val b = (c and 0xFF) / 255.0
                val luma = HistogramCalculator.luminance(r, g, b)
                bins[HistogramCalculator.binIndex(luma)] += 1.0
                samples++
                x += step
            }
            y += step
        }
        if (samples == 0) return LuminanceHistogram.EMPTY
        val total = samples.toDouble()
        return LuminanceHistogram(bins.map { it / total }, samples)
    }

    // MARK: - Photo / Video capture

    fun takePhoto() {
        val capture = imageCapture
        if (capture == null) {
            callbacks.onStatus("사진 촬영을 사용할 수 없습니다")
            return
        }
        val timestamp = System.currentTimeMillis()
        val file = File(context.cacheDir, "capture_$timestamp.jpg")
        val options = ImageCapture.OutputFileOptions.Builder(file).build()
        capture.takePicture(options, mainExecutor, object : ImageCapture.OnImageSavedCallback {
            override fun onImageSaved(outputFileResults: ImageCapture.OutputFileResults) {
                val bytes = runCatching { file.readBytes() }.getOrNull()
                runCatching { file.delete() }
                if (bytes != null && bytes.isNotEmpty()) {
                    callbacks.onPhotoCaptured(bytes, timestamp)
                } else {
                    callbacks.onStatus("사진 데이터를 읽지 못했습니다")
                }
            }

            override fun onError(exception: ImageCaptureException) {
                runCatching { file.delete() }
                callbacks.onStatus("촬영 실패: ${exception.message ?: "알 수 없는 오류"}")
            }
        })
    }

    fun startRecording() {
        if (recording != null) return
        val video = videoCapture
        if (video == null) {
            callbacks.onStatus("동영상 녹화를 사용할 수 없습니다")
            return
        }
        val timestamp = System.currentTimeMillis()
        val file = File(context.cacheDir, "record_$timestamp.mp4")
        recordingFile = file
        recordingStartMillis = timestamp
        try {
            val pending = video.output.prepareRecording(context, FileOutputOptions.Builder(file).build())
            val hasAudioPermission = ContextCompat.checkSelfPermission(context, Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED
            val prepared = if (hasAudioPermission) pending.withAudioEnabled() else pending
            recording = prepared.start(mainExecutor) { event ->
                when (event) {
                    is VideoRecordEvent.Start -> {
                        callbacks.onRecordingStateChanged(true)
                    }
                    is VideoRecordEvent.Finalize -> {
                        val f = recordingFile
                        recording = null
                        recordingFile = null
                        callbacks.onRecordingStateChanged(false)
                        if (event.hasError()) {
                            runCatching { f?.delete() }
                            callbacks.onStatus("녹화 실패 (오류 코드 ${event.error})")
                        } else if (f != null && f.exists() && f.length() > 0) {
                            callbacks.onVideoRecorded(f, recordingStartMillis)
                        }
                    }
                }
            }
        } catch (e: SecurityException) {
            recording = null
            recordingFile = null
            runCatching { file.delete() }
            callbacks.onStatus("마이크 권한이 필요합니다")
        } catch (e: Exception) {
            recording = null
            recordingFile = null
            runCatching { file.delete() }
            callbacks.onStatus("녹화를 시작하지 못했습니다: ${e.message ?: "오류"}")
        }
    }

    fun stopRecording() {
        runCatching { recording?.stop() }
    }

    fun focusAt(normalizedX: Float, normalizedY: Float) {
        val cam = camera ?: return
        runCatching {
            val nx = normalizedX.coerceIn(0f, 1f)
            val ny = normalizedY.coerceIn(0f, 1f)
            previewFocusPoint = nx to ny
            val factory = previewView.meteringPointFactory
            val point = factory.createPoint(nx * previewView.width, ny * previewView.height)
            val action = FocusMeteringAction.Builder(point, FocusMeteringAction.FLAG_AF or FocusMeteringAction.FLAG_AE)
                .setAutoCancelDuration(3, TimeUnit.SECONDS)
                .build()
            cam.cameraControl.startFocusAndMetering(action)
        }
    }

    fun clearFocusPoint() {
        previewFocusPoint = null
    }
}
