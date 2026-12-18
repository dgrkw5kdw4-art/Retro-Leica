package com.retroleicacam.android.camera

import android.content.ContentValues
import android.content.Context
import android.graphics.Bitmap
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import java.io.ByteArrayOutputStream
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/** MediaStore 저장 · 썸네일 생성 · 이미지 디코딩 유틸. */
object PhotoSaver {

    fun saveImageToMediaStore(context: Context, bitmap: Bitmap, quality: Int = 95): Boolean {
        val bytes = jpegBytes(bitmap, quality) ?: return false
        return saveBytesToMediaStore(context, bytes, "IMG_${timestampName()}.jpg", "image/jpeg")
    }

    fun saveBytesToMediaStore(context: Context, bytes: ByteArray, displayName: String, mimeType: String): Boolean {
        return runCatching {
            val resolver = context.contentResolver
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val isVideo = mimeType.startsWith("video")
                val collection = if (isVideo) MediaStore.Video.Media.EXTERNAL_CONTENT_URI else MediaStore.Images.Media.EXTERNAL_CONTENT_URI
                val relativePath = if (isVideo) "${Environment.DIRECTORY_MOVIES}/RetroLeicaCam" else "${Environment.DIRECTORY_PICTURES}/RetroLeicaCam"
                val values = ContentValues().apply {
                    put(MediaStore.MediaColumns.DISPLAY_NAME, displayName)
                    put(MediaStore.MediaColumns.MIME_TYPE, mimeType)
                    put(MediaStore.MediaColumns.RELATIVE_PATH, relativePath)
                    put(MediaStore.MediaColumns.IS_PENDING, 1)
                }
                val uri = resolver.insert(collection, values) ?: return false
                resolver.openOutputStream(uri)?.use { it.write(bytes) } ?: return false
                val done = ContentValues().apply { put(MediaStore.MediaColumns.IS_PENDING, 0) }
                resolver.update(uri, done, null, null)
                true
            } else {
                @Suppress("DEPRECATION")
                if (mimeType.startsWith("video")) {
                    val dir = File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_MOVIES), "RetroLeicaCam")
                    if (!dir.exists()) dir.mkdirs()
                    val out = File(dir, displayName)
                    out.writeBytes(bytes)
                    android.media.MediaScannerConnection.scanFile(context, arrayOf(out.absolutePath), arrayOf(mimeType), null)
                    true
                } else {
                    val dir = File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_PICTURES), "RetroLeicaCam")
                    if (!dir.exists()) dir.mkdirs()
                    val out = File(dir, displayName)
                    out.writeBytes(bytes)
                    android.media.MediaScannerConnection.scanFile(context, arrayOf(out.absolutePath), arrayOf(mimeType), null)
                    true
                }
            }
        }.getOrElse { false }
    }

    fun saveVideoFileToMediaStore(context: Context, file: File, displayName: String): Boolean {
        val bytes = runCatching { file.readBytes() }.getOrNull() ?: return false
        return saveBytesToMediaStore(context, bytes, displayName, "video/mp4")
    }

    fun jpegBytes(bitmap: Bitmap, quality: Int = 95): ByteArray? = runCatching {
        val out = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.JPEG, quality, out)
        out.toByteArray()
    }.getOrNull()

    fun makeThumbnailBytes(bitmap: Bitmap, maxDimension: Int = 640, quality: Int = 82): ByteArray? {
        val longest = maxOf(bitmap.width, bitmap.height)
        if (longest <= 0) return null
        val scale = minOf(1f, maxDimension.toFloat() / longest)
        val tw = maxOf(1, (bitmap.width * scale).toInt())
        val th = maxOf(1, (bitmap.height * scale).toInt())
        val thumb = Bitmap.createScaledBitmap(bitmap, tw, th, true)
        val bytes = jpegBytes(thumb, quality)
        if (thumb !== bitmap) thumb.recycle()
        return bytes
    }

    fun videoThumbnailBytes(file: File, maxDimension: Int = 640): ByteArray? {
        val retriever = MediaMetadataRetriever()
        return try {
            retriever.setDataSource(file.absolutePath)
            val frame = retriever.getFrameAtTime(0) ?: return null
            makeThumbnailBytes(frame, maxDimension)
        } catch (_: Exception) {
            null
        } finally {
            runCatching { retriever.release() }
        }
    }

    fun videoDurationSeconds(file: File): Double {
        val retriever = MediaMetadataRetriever()
        return try {
            retriever.setDataSource(file.absolutePath)
            val ms = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull() ?: 0L
            ms / 1000.0
        } catch (_: Exception) {
            0.0
        } finally {
            runCatching { retriever.release() }
        }
    }

    private fun timestampName(): String = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.US).format(Date())

    fun safeDisplayName(prefix: String, ext: String = "jpg"): String = "${prefix}_${timestampName()}.$ext"
}
