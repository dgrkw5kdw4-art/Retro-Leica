package com.retroleicacam.android.core

import kotlinx.serialization.Serializable
import kotlinx.serialization.decodeFromString
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json
import java.io.File
import java.util.Date
import java.util.UUID

@Serializable
enum class FilmRollMediaKind { PHOTO, VIDEO }

/** 촬영 스펙 메타데이터 (렌즈·조리개·셔터·ISO·필터) */
data class FilmRollMetadata(
    val lookID: String,
    val lookName: String,
    val lensName: String,
    val focalLengthMM: Int,
    val apertureLabel: String,
    val shutterLabel: String,
    val isoLabel: String,
    val presetCode: String,
    val filterName: String,
    val caption: String? = null
) {
    companion object {
        fun make(
            settings: RetroSettings,
            liveExposure: LiveExposureReading? = null,
            physicalApertureSupported: Boolean = true,
            caption: String? = null
        ): FilmRollMetadata {
            val readout = FakeExposureMeter.readout(settings, liveExposure, physicalApertureSupported)
            val look = settings.resolvedFilmLook
            return FilmRollMetadata(
                lookID = look.raw,
                lookName = look.displayName,
                lensName = settings.zoomLevel.lensName,
                focalLengthMM = settings.zoomLevel.focalLengthMM,
                apertureLabel = readout.apertureText,
                shutterLabel = readout.shutterText,
                isoLabel = readout.isoText,
                presetCode = look.raw,
                filterName = look.displayName,
                caption = caption
            )
        }
    }
}

@Serializable
data class FilmRollItem(
    val id: String = UUID.randomUUID().toString(),
    var kind: FilmRollMediaKind,
    var fileName: String,
    var thumbnailFileName: String,
    var createdAtMillis: Long = System.currentTimeMillis(),
    var lookID: String,
    var lookName: String,
    var lensName: String,
    var focalLengthMM: Int,
    var apertureLabel: String,
    var shutterLabel: String,
    var isoLabel: String,
    var presetCode: String,
    var filterName: String,
    var caption: String? = null,
    var isFavorite: Boolean = false,
    var durationSeconds: Double? = null
) {
    val createdAt: Date get() = Date(createdAtMillis)

    /** 밀착 인화지 캡션: "50mm · f/1.8 · STD" */
    val specCaption: String get() = "${focalLengthMM}mm · $apertureLabel · $filterName"
}

/** 앱 내부 저장소(`filesDir/film_roll`)의 필름 롤 저장소. */
class FilmRollStore(val directory: File) {
    private val json = Json { prettyPrint = true; ignoreUnknownKeys = true; encodeDefaults = true }
    private val lock = Any()
    private var itemsStorage: MutableList<FilmRollItem> = ArrayList()

    val indexFile: File get() = File(directory, INDEX_FILE_NAME)
    val photosDirectory: File get() = File(directory, PHOTOS_FOLDER)
    val videosDirectory: File get() = File(directory, VIDEOS_FOLDER)
    val thumbsDirectory: File get() = File(directory, THUMBS_FOLDER)

    init {
        prepareDirectories()
        reload()
    }

    private fun prepareDirectories() {
        for (dir in listOf(directory, photosDirectory, videosDirectory, thumbsDirectory)) {
            if (!dir.exists()) dir.mkdirs()
        }
    }

    /** 인덱스를 다시 읽어 최신순(촬영 시각 내림차순)으로 정렬한다. */
    fun reload(): List<FilmRollItem> {
        synchronized(lock) {
            val decoded = runCatching {
                if (!indexFile.exists()) null
                else json.decodeFromString<List<FilmRollItem>>(indexFile.readText())
            }.getOrNull()
            if (decoded == null) {
                itemsStorage = ArrayList()
                return emptyList()
            }
            itemsStorage = decoded.sortedWith(
                compareByDescending<FilmRollItem> { it.createdAtMillis }.thenBy { it.id }
            ).toMutableList()
            return itemsStorage.toList()
        }
    }

    val items: List<FilmRollItem>
        get() = synchronized(lock) { itemsStorage.toList() }

    fun item(id: String): FilmRollItem? = synchronized(lock) { itemsStorage.firstOrNull { it.id == id } }

    /** ★ 베스트 컷만 보거나 전체를 본다. */
    fun filtered(favoritesOnly: Boolean): List<FilmRollItem> =
        if (favoritesOnly) items.filter { it.isFavorite } else items

    fun addPhoto(
        imageData: ByteArray,
        thumbnailData: ByteArray? = null,
        metadata: FilmRollMetadata,
        createdAtMillis: Long = System.currentTimeMillis()
    ): FilmRollItem {
        prepareDirectories()
        val id = UUID.randomUUID().toString()
        val fileName = "$id.jpg"
        val thumbnailFileName = "$id.jpg"
        File(photosDirectory, fileName).writeBytes(imageData)
        File(thumbsDirectory, thumbnailFileName).writeBytes(thumbnailData ?: imageData)
        val item = makeItem(id, FilmRollMediaKind.PHOTO, fileName, thumbnailFileName, metadata, createdAtMillis, null)
        insert(item)
        return item
    }

    fun addVideo(
        videoFile: File,
        thumbnailData: ByteArray? = null,
        metadata: FilmRollMetadata,
        durationSeconds: Double,
        createdAtMillis: Long = System.currentTimeMillis()
    ): FilmRollItem {
        prepareDirectories()
        val id = UUID.randomUUID().toString()
        val ext = videoFile.extension.ifEmpty { "mp4" }
        val fileName = "$id.$ext"
        val thumbnailFileName = "$id.jpg"
        val destination = File(videosDirectory, fileName)
        if (destination.exists()) destination.delete()
        videoFile.copyTo(destination, overwrite = true)
        if (thumbnailData != null) File(thumbsDirectory, thumbnailFileName).writeBytes(thumbnailData)
        val item = makeItem(id, FilmRollMediaKind.VIDEO, fileName, thumbnailFileName, metadata, createdAtMillis, durationSeconds)
        insert(item)
        return item
    }

    private fun makeItem(
        id: String,
        kind: FilmRollMediaKind,
        fileName: String,
        thumbnailFileName: String,
        metadata: FilmRollMetadata,
        createdAtMillis: Long,
        durationSeconds: Double?
    ): FilmRollItem = FilmRollItem(
        id = id,
        kind = kind,
        fileName = fileName,
        thumbnailFileName = thumbnailFileName,
        createdAtMillis = createdAtMillis,
        lookID = metadata.lookID,
        lookName = metadata.lookName,
        lensName = metadata.lensName,
        focalLengthMM = metadata.focalLengthMM,
        apertureLabel = metadata.apertureLabel,
        shutterLabel = metadata.shutterLabel,
        isoLabel = metadata.isoLabel,
        presetCode = metadata.presetCode,
        filterName = metadata.filterName,
        caption = metadata.caption,
        isFavorite = false,
        durationSeconds = durationSeconds
    )

    private fun insert(item: FilmRollItem) {
        val snapshot: List<FilmRollItem>
        synchronized(lock) {
            itemsStorage.add(item)
            itemsStorage.sortWith(compareByDescending<FilmRollItem> { it.createdAtMillis }.thenBy { it.id })
            snapshot = itemsStorage.toList()
        }
        saveIndex(snapshot)
    }

    fun toggleFavorite(id: String): FilmRollItem? {
        val updated: FilmRollItem
        val snapshot: List<FilmRollItem>
        synchronized(lock) {
            val index = itemsStorage.indexOfFirst { it.id == id }
            if (index < 0) return null
            itemsStorage[index].isFavorite = !itemsStorage[index].isFavorite
            updated = itemsStorage[index]
            snapshot = itemsStorage.toList()
        }
        saveIndex(snapshot)
        return updated
    }

    fun delete(id: String): Boolean {
        val removed: FilmRollItem
        val snapshot: List<FilmRollItem>
        synchronized(lock) {
            val index = itemsStorage.indexOfFirst { it.id == id }
            if (index < 0) return false
            removed = itemsStorage.removeAt(index)
            snapshot = itemsStorage.toList()
        }
        val mainFile = if (removed.kind == FilmRollMediaKind.VIDEO) File(videosDirectory, removed.fileName)
        else File(photosDirectory, removed.fileName)
        runCatching { mainFile.delete() }
        runCatching { File(thumbsDirectory, removed.thumbnailFileName).delete() }
        saveIndex(snapshot)
        return true
    }

    fun mediaFile(item: FilmRollItem): File =
        if (item.kind == FilmRollMediaKind.VIDEO) File(videosDirectory, item.fileName)
        else File(photosDirectory, item.fileName)

    fun thumbnailFile(item: FilmRollItem): File = File(thumbsDirectory, item.thumbnailFileName)

    fun imageData(item: FilmRollItem): ByteArray? = runCatching { mediaFile(item).readBytes() }.getOrNull()

    private fun saveIndex(snapshot: List<FilmRollItem>) {
        runCatching { indexFile.writeText(json.encodeToString(snapshot)) }
    }

    companion object {
        const val INDEX_FILE_NAME = "index.json"
        const val PHOTOS_FOLDER = "photos"
        const val VIDEOS_FOLDER = "videos"
        const val THUMBS_FOLDER = "thumbs"
    }
}
