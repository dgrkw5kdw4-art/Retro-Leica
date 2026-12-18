package com.retroleicacam.android.camera

import android.content.Context
import android.net.Uri
import androidx.exifinterface.media.ExifInterface
import com.retroleicacam.android.core.PhotoEXIFMetadata
import java.io.InputStream

data class LoadedPhotoExif(
    val metadata: PhotoEXIFMetadata,
    val latitude: Double? = null,
    val longitude: Double? = null
)

/** 앨범 사진의 EXIF(초점거리·조리개·셔터·ISO·촬영일시·GPS 좌표)를 읽어온다. */
object PhotoMetadataLoader {

    fun load(context: Context, uri: Uri): LoadedPhotoExif {
        return runCatching {
            context.contentResolver.openInputStream(uri)?.use { load(it) } ?: LoadedPhotoExif(PhotoEXIFMetadata())
        }.getOrElse { LoadedPhotoExif(PhotoEXIFMetadata()) }
    }

    fun load(inputStream: InputStream): LoadedPhotoExif {
        return runCatching {
            val exif = ExifInterface(inputStream)
            parse(exif)
        }.getOrElse { LoadedPhotoExif(PhotoEXIFMetadata()) }
    }

    private fun parse(exif: ExifInterface): LoadedPhotoExif {
        val focal = exif.getAttributeDouble(ExifInterface.TAG_FOCAL_LENGTH, -1.0).takeIf { it > 0 }
        val aperture = exif.getAttributeDouble(ExifInterface.TAG_F_NUMBER, -1.0).takeIf { it > 0 }
            ?: exif.getAttributeDouble(ExifInterface.TAG_APERTURE_VALUE, -1.0).takeIf { it > 0 }?.let { Math.pow(2.0, it / 2.0) }
        val exposure = exif.getAttributeDouble(ExifInterface.TAG_EXPOSURE_TIME, -1.0).takeIf { it > 0 }
            ?: exif.getAttributeDouble(ExifInterface.TAG_SHUTTER_SPEED_VALUE, Double.NaN).takeIf { it.isNaN().not() }
                ?.let { Math.pow(2.0, -it) }?.takeIf { it > 0 }
        val iso = exif.getAttributeInt(ExifInterface.TAG_PHOTOGRAPHIC_SENSITIVITY, -1)
            .takeIf { it > 0 } ?: exif.getAttributeInt(ExifInterface.TAG_ISO_SPEED_RATINGS, -1).takeIf { it > 0 }
        val dateText = exif.getAttribute(ExifInterface.TAG_DATETIME_ORIGINAL)
            ?: exif.getAttribute(ExifInterface.TAG_DATETIME)
        val captureDate = dateText?.let { PhotoEXIFMetadata.parseExifDateString(it) }
        val latLong = exif.latLong
        val metadata = PhotoEXIFMetadata(
            focalLengthMM = focal,
            aperture = aperture,
            exposureSeconds = exposure,
            iso = iso,
            captureDate = captureDate,
            locationName = null
        )
        return LoadedPhotoExif(
            metadata = metadata,
            latitude = latLong?.getOrNull(0),
            longitude = latLong?.getOrNull(1)
        )
    }
}
