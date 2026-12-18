package com.retroleicacam.android.ui

import android.app.Application
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.os.SystemClock
import android.view.View
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.exifinterface.media.ExifInterface
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.retroleicacam.android.camera.CameraController
import com.retroleicacam.android.camera.LocationProvider
import com.retroleicacam.android.camera.PhotoSaver
import com.retroleicacam.android.camera.VideoFilmProcessor
import com.retroleicacam.android.core.CaptureMode
import com.retroleicacam.android.core.FilmLook
import com.retroleicacam.android.core.FilmRollItem
import com.retroleicacam.android.core.FilmRollMetadata
import com.retroleicacam.android.core.FilmRollStore
import com.retroleicacam.android.core.LuminanceHistogram
import com.retroleicacam.android.core.OpticalZoomLevel
import com.retroleicacam.android.core.ProGuideScene
import com.retroleicacam.android.core.RetroSettings
import com.retroleicacam.android.imaging.RetroFilterEngine
import com.retroleicacam.android.sound.ShutterSoundEngine
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.ByteArrayInputStream
import java.io.File
import java.util.Date

sealed interface AppSheet {
    data object None : AppSheet
    data object Gallery : AppSheet
    data object FilmRoll : AppSheet
    data object PostEditor : AppSheet
    data object PhotoBooth : AppSheet
}

class CameraViewModel(application: Application) : AndroidViewModel(application) {

    private val prefs = application.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
    val filmRollStore: FilmRollStore = FilmRollStore(File(application.filesDir, "film_roll"))
    val soundEngine: ShutterSoundEngine = ShutterSoundEngine(application)
    val locationProvider: LocationProvider = LocationProvider(application)

    var settings by mutableStateOf(loadSettings())
        private set

    // 카메라/UI 상태
    var previewFrame by mutableStateOf<Bitmap?>(null)
    var histogram by mutableStateOf<LuminanceHistogram?>(null)
    var statusMessage by mutableStateOf<String?>(null)
    var countdownRemaining by mutableStateOf<Int?>(null)
    var isProcessing by mutableStateOf(false)
    var isProcessingVideo by mutableStateOf(false)
    var isRecording by mutableStateOf(false)
    var recordingElapsed by mutableStateOf(0.0)
    var lastPhoto by mutableStateOf<Bitmap?>(null)
    var focusPoint by mutableStateOf<Pair<Float, Float>?>(null)
    var availableZoomLevels by mutableStateOf(OpticalZoomLevel.entries.toList())
    var maxPhotoMegapixels by mutableStateOf(48.0)
    var hasTorch by mutableStateOf(true)
    var permissionDenied by mutableStateOf(false)
    var cameraUnavailable by mutableStateOf(false)

    // 화면 상태
    var activeSheet by mutableStateOf<AppSheet>(AppSheet.None)
    var showCheatSheet by mutableStateOf(false)
    var isGuideEnabled by mutableStateOf(false)
    var guideScene by mutableStateOf(ProGuideScene.PORTRAIT)
    var pendingPostImage by mutableStateOf<Bitmap?>(null)
    var pendingPostLook by mutableStateOf<FilmLook?>(null)
    var pendingBoothImage by mutableStateOf<Bitmap?>(null)
    var pendingBoothLook by mutableStateOf<FilmLook?>(null)
    var filmRollVersion by mutableStateOf(0)

    private var controller: CameraController? = null
    private var countdownJob: Job? = null
    private var statusJob: Job? = null
    private var recordingTimerJob: Job? = null
    private var recordingStartUptime = 0L

    val palette: RetroPalette get() = paletteFor(settings.brandTheme)

    // MARK: - Settings persistence & updates

    private fun loadSettings(): RetroSettings {
        val json = prefs.getString(KEY_SETTINGS, null) ?: return RetroSettings()
        return RetroSettings.fromJson(json) ?: RetroSettings()
    }

    private fun persist(s: RetroSettings) {
        prefs.edit().putString(KEY_SETTINGS, RetroSettings.toJson(s)).apply()
    }

    fun updateSettings(transform: (RetroSettings) -> RetroSettings) {
        val old = settings
        val new = transform(old)
        if (new == old) return
        settings = new
        persist(new)
        controller?.updateSettings(new)
        if (old.locationStampEnabled != new.locationStampEnabled && new.locationStampEnabled) refreshLocation()
    }

    fun refreshLocation() {
        if (!locationProvider.hasPermission()) return
        locationProvider.fetchLocationLabel { label ->
            if (label != null && settings.locationLabel != label) {
                updateSettings { it.copy(locationLabel = label) }
            }
        }
    }

    // MARK: - Camera controller binding

    fun attachController(c: CameraController) {
        controller = c
        c.start(settings)
        refreshLocation()
    }

    fun detachController() {
        cancelCountdown()
        controller?.stop()
        controller = null
    }

    fun onCapabilities(zoomLevels: List<OpticalZoomLevel>, maxMegapixels: Double, hasTorchValue: Boolean) {
        availableZoomLevels = zoomLevels
        maxPhotoMegapixels = maxMegapixels
        hasTorch = hasTorchValue
    }

    fun onPreviewFrame(bitmap: Bitmap, hist: LuminanceHistogram) {
        previewFrame = bitmap
        histogram = hist
    }

    fun onRecordingStateChanged(recording: Boolean) {
        isRecording = recording
        if (recording) {
            recordingStartUptime = SystemClock.uptimeMillis()
            recordingElapsed = 0.0
            recordingTimerJob?.cancel()
            recordingTimerJob = viewModelScope.launch {
                while (isRecording) {
                    recordingElapsed = (SystemClock.uptimeMillis() - recordingStartUptime) / 1000.0
                    delay(100)
                }
            }
        } else {
            recordingTimerJob?.cancel()
            recordingTimerJob = null
        }
    }

    fun onStatus(message: String) = setStatus(message, 3.0)

    fun setStatus(message: String?, clearAfterSeconds: Double? = null) {
        statusMessage = message
        statusJob?.cancel()
        statusJob = null
        if (message != null && clearAfterSeconds != null) {
            statusJob = viewModelScope.launch {
                delay((clearAfterSeconds * 1000).toLong())
                if (statusMessage == message) statusMessage = null
            }
        }
    }

    // MARK: - Shutter / recording

    fun shutterTapped(view: View?) {
        val c = controller
        if (settings.captureMode == CaptureMode.VIDEO) {
            if (c == null) return
            if (c.isRecording) {
                c.stopRecording()
            } else {
                soundEngine.playDialClickWithHaptic(view, settings.soundEffectsEnabled)
                c.startRecording()
            }
            return
        }
        if (countdownRemaining != null) {
            cancelCountdown()
            return
        }
        val seconds = settings.timer.seconds
        if (seconds > 0) startCountdown(seconds) else captureNow(view)
    }

    private fun startCountdown(seconds: Int) {
        countdownJob?.cancel()
        countdownJob = viewModelScope.launch {
            for (s in seconds downTo 1) {
                countdownRemaining = s
                soundEngine.playDialClick(settings.soundEffectsEnabled)
                delay(1000)
            }
            countdownRemaining = null
            countdownJob = null
            captureNow(null)
        }
    }

    fun cancelCountdown() {
        countdownJob?.cancel()
        countdownJob = null
        countdownRemaining = null
    }

    private fun captureNow(view: View?) {
        val snapshot = settings
        soundEngine.playShutterWithHaptic(view, snapshot.brandTheme, snapshot.soundEffectsEnabled)
        controller?.takePhoto()
    }

    fun toggleRecordingDirect() {
        val c = controller ?: return
        if (c.isRecording) c.stopRecording() else c.startRecording()
    }

    fun tapToFocus(nx: Float, ny: Float) {
        val c = controller ?: return
        focusPoint = nx.coerceIn(0f, 1f) to ny.coerceIn(0f, 1f)
        c.focusAt(nx, ny)
    }

    fun clearFocusPoint() {
        focusPoint = null
        controller?.clearFocusPoint()
    }

    // MARK: - Photo / Video result handling

    fun onPhotoCaptured(jpegBytes: ByteArray, timestampMillis: Long) {
        val snapshot = settings
        val focus = focusPoint
        isProcessing = true
        viewModelScope.launch(Dispatchers.Default) {
            val decoded = decodeWithOrientation(jpegBytes)
            if (decoded == null) {
                withContext(Dispatchers.Main) {
                    isProcessing = false
                    setStatus("사진 데이터를 읽지 못했습니다", 3.0)
                }
                return@launch
            }
            val rendered = RetroFilterEngine.renderStill(
                image = decoded,
                settings = snapshot,
                timestamp = Date(timestampMillis),
                applyOverlays = true,
                focusPoint = focus?.let { it.first to it.second },
                maxDimension = 3600
            )
            val fullJpeg = PhotoSaver.jpegBytes(rendered, 95)
            val thumbBytes = PhotoSaver.makeThumbnailBytes(rendered, 640)
            if (fullJpeg != null) {
                val metadata = FilmRollMetadata.make(snapshot)
                runCatching { filmRollStore.addPhoto(fullJpeg, thumbBytes, metadata, timestampMillis) }
            }
            val saved = PhotoSaver.saveImageToMediaStore(getApplication(), rendered)
            withContext(Dispatchers.Main) {
                lastPhoto = rendered
                isProcessing = false
                filmRollVersion++
                if (saved) setStatus("사진첩에 저장됨", 2.0) else setStatus("사진첩 저장에 실패했습니다", 3.0)
            }
        }
    }

    fun onVideoRecorded(file: File, timestampMillis: Long) {
        val snapshot = settings
        isProcessingVideo = true
        viewModelScope.launch(Dispatchers.Default) {
            val processed = VideoFilmProcessor.process(getApplication(), file, snapshot, Date(timestampMillis))
            val finalFile = processed ?: file
            val duration = PhotoSaver.videoDurationSeconds(finalFile)
            val thumbBytes = PhotoSaver.videoThumbnailBytes(finalFile, 640)
            val metadata = FilmRollMetadata.make(snapshot)
            runCatching { filmRollStore.addVideo(finalFile, thumbBytes, metadata, duration, timestampMillis) }
            val thumbBitmap = thumbBytes?.let { runCatching { BitmapFactory.decodeByteArray(it, 0, it.size) }.getOrNull() }
            val saved = PhotoSaver.saveVideoFileToMediaStore(
                getApplication(), finalFile, PhotoSaver.safeDisplayName("VID", "mp4")
            )
            withContext(Dispatchers.Main) {
                isProcessingVideo = false
                if (thumbBitmap != null) lastPhoto = thumbBitmap
                filmRollVersion++
                setStatus(if (saved) "동영상이 사진첩에 저장됨" else "동영상 저장에 실패했습니다", 2.5)
            }
            runCatching { if (file.exists()) file.delete() }
            if (processed != null && processed != file) runCatching { processed.delete() }
        }
    }

    // MARK: - Film roll helpers

    fun filmRollItems(favoritesOnly: Boolean): List<FilmRollItem> = filmRollStore.filtered(favoritesOnly)

    fun toggleFavorite(id: String) {
        filmRollStore.toggleFavorite(id)
        filmRollVersion++
    }

    fun deleteFilmRollItem(id: String) {
        filmRollStore.delete(id)
        filmRollVersion++
    }

    fun loadThumbnail(item: FilmRollItem): Bitmap? = decodeFileScaled(filmRollStore.thumbnailFile(item), 480)

    fun loadFullBitmap(item: FilmRollItem): Bitmap? = decodeFileScaled(filmRollStore.mediaFile(item), 2400)

    private fun decodeFileScaled(file: File, maxDimension: Int): Bitmap? {
        if (!file.exists()) return null
        return runCatching {
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeFile(file.absolutePath, bounds)
            var sample = 1
            val longest = maxOf(bounds.outWidth, bounds.outHeight)
            while (longest / sample > maxDimension * 2) sample *= 2
            val opts = BitmapFactory.Options().apply {
                inSampleSize = sample
                inPreferredConfig = Bitmap.Config.ARGB_8888
            }
            val bmp = BitmapFactory.decodeFile(file.absolutePath, opts)
            if (bmp != null) {
                val longestNow = maxOf(bmp.width, bmp.height)
                if (longestNow > maxDimension) {
                    val s = maxDimension.toFloat() / longestNow
                    val scaled = Bitmap.createScaledBitmap(bmp, (bmp.width * s).toInt().coerceAtLeast(1), (bmp.height * s).toInt().coerceAtLeast(1), true)
                    if (scaled !== bmp) bmp.recycle()
                    scaled
                } else bmp
            } else null
        }.getOrNull()
    }

    // MARK: - Saving edited images

    suspend fun saveBitmapToGallery(bitmap: Bitmap): Boolean = withContext(Dispatchers.IO) {
        PhotoSaver.saveImageToMediaStore(getApplication(), bitmap)
    }

    // MARK: - Sound

    fun playDialClickWithHaptic(view: View?) = soundEngine.playDialClickWithHaptic(view, settings.soundEffectsEnabled)
    fun playDialClick() = soundEngine.playDialClick(settings.soundEffectsEnabled)
    fun playSoundTogglePreview() = soundEngine.playTogglePreview(settings.soundEffectsEnabled)

    // MARK: - Sheet navigation

    fun openPostEditor(image: Bitmap? = null, look: FilmLook? = null) {
        pendingPostImage = image
        pendingPostLook = look ?: settings.resolvedFilmLook
        activeSheet = AppSheet.PostEditor
    }

    fun openPhotoBooth(image: Bitmap? = null, look: FilmLook? = null) {
        pendingBoothImage = image
        pendingBoothLook = look ?: settings.resolvedFilmLook
        activeSheet = AppSheet.PhotoBooth
    }

    fun closeSheet() {
        activeSheet = AppSheet.None
        pendingPostImage = null
        pendingPostLook = null
        pendingBoothImage = null
        pendingBoothLook = null
        filmRollVersion++
    }

    override fun onCleared() {
        super.onCleared()
        detachController()
        soundEngine.release()
        locationProvider.shutdown()
    }

    companion object {
        private const val PREFS_NAME = "retroleica"
        private const val KEY_SETTINGS = "settings_json"

        fun decodeWithOrientation(bytes: ByteArray): Bitmap? {
            return runCatching {
                val opts = BitmapFactory.Options().apply { inPreferredConfig = Bitmap.Config.ARGB_8888 }
                val bmp = BitmapFactory.decodeByteArray(bytes, 0, bytes.size, opts) ?: return null
                val exif = ExifInterface(ByteArrayInputStream(bytes))
                val orientation = exif.getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL)
                val matrix = Matrix()
                when (orientation) {
                    ExifInterface.ORIENTATION_ROTATE_90 -> matrix.postRotate(90f)
                    ExifInterface.ORIENTATION_ROTATE_180 -> matrix.postRotate(180f)
                    ExifInterface.ORIENTATION_ROTATE_270 -> matrix.postRotate(270f)
                    ExifInterface.ORIENTATION_FLIP_HORIZONTAL -> matrix.postScale(-1f, 1f)
                    ExifInterface.ORIENTATION_FLIP_VERTICAL -> matrix.postScale(1f, -1f)
                    ExifInterface.ORIENTATION_TRANSPOSE -> { matrix.postRotate(90f); matrix.postScale(-1f, 1f) }
                    ExifInterface.ORIENTATION_TRANSVERSE -> { matrix.postRotate(270f); matrix.postScale(-1f, 1f) }
                }
                if (orientation == ExifInterface.ORIENTATION_NORMAL) bmp
                else {
                    val rotated = Bitmap.createBitmap(bmp, 0, 0, bmp.width, bmp.height, matrix, true)
                    if (rotated !== bmp) bmp.recycle()
                    rotated
                }
            }.getOrNull()
        }
    }
}
