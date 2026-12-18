package com.retroleicacam.android.camera

import android.Manifest
import android.annotation.SuppressLint
import android.content.Context
import android.content.pm.PackageManager
import android.location.Address
import android.location.Geocoder
import android.location.Location
import android.location.LocationManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import androidx.core.content.ContextCompat
import java.util.Locale
import java.util.concurrent.Executors

/**
 * 촬영 장소 각인용 위치 조회 + 역지오코딩(읽기 좋은 짧은 지역명) 캐시.
 * 권한이 없거나 위치를 못 구해도 조용히 null을 돌려주어 촬영/저장을 막지 않는다.
 */
class LocationProvider(private val context: Context) {
    private val appContext = context.applicationContext
    private val executor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    @Volatile
    var cachedLabel: String? = null
        private set

    fun hasPermission(): Boolean {
        val fine = ContextCompat.checkSelfPermission(appContext, Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED
        val coarse = ContextCompat.checkSelfPermission(appContext, Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED
        return fine || coarse
    }

    /** 마지막/현재 위치를 받아 비동기로 짧은 지역명을 조회한다. 결과가 없으면 null. */
    fun fetchLocationLabel(onResult: (String?) -> Unit) {
        if (!hasPermission()) {
            onResult(null)
            return
        }
        val last = lastKnownLocation()
        if (last != null) {
            resolvePlaceAsync(last.latitude, last.longitude, onResult)
            return
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            try {
                val lm = appContext.getSystemService(Context.LOCATION_SERVICE) as? LocationManager
                val provider = when {
                    lm?.isProviderEnabled(LocationManager.NETWORK_PROVIDER) == true -> LocationManager.NETWORK_PROVIDER
                    lm?.isProviderEnabled(LocationManager.GPS_PROVIDER) == true -> LocationManager.GPS_PROVIDER
                    else -> null
                }
                if (lm != null && provider != null) {
                    lm.getCurrentLocation(provider, null, ContextCompat.getMainExecutor(appContext)) { loc ->
                        if (loc != null) resolvePlaceAsync(loc.latitude, loc.longitude, onResult) else onResult(cachedLabel)
                    }
                    return
                }
            } catch (_: SecurityException) {
                onResult(null); return
            } catch (_: Exception) {
                // fall through
            }
        }
        onResult(cachedLabel)
    }

    @SuppressLint("MissingPermission")
    private fun lastKnownLocation(): Location? {
        return try {
            val lm = appContext.getSystemService(Context.LOCATION_SERVICE) as? LocationManager ?: return null
            var best: Location? = null
            for (provider in listOf(LocationManager.GPS_PROVIDER, LocationManager.NETWORK_PROVIDER, LocationManager.PASSIVE_PROVIDER)) {
                try {
                    if (!lm.isProviderEnabled(provider)) continue
                    val loc = lm.getLastKnownLocation(provider) ?: continue
                    if (best == null || loc.time > best.time) best = loc
                } catch (_: SecurityException) {
                    return null
                } catch (_: Exception) {
                    // ignore provider
                }
            }
            best
        } catch (_: Exception) {
            null
        }
    }

    /** 좌표 → 짧은 지역명 (예: "이천시 신둔면", "부산 수영구 광안동"). */
    fun resolvePlaceAsync(latitude: Double, longitude: Double, onResult: (String?) -> Unit) {
        executor.execute {
            val label = reverseGeocode(latitude, longitude)
            if (label != null) cachedLabel = label
            mainHandler.post { onResult(label) }
        }
    }

    private fun reverseGeocode(latitude: Double, longitude: Double): String? {
        if (!Geocoder.isPresent()) return null
        return try {
            @Suppress("DEPRECATION")
            val addresses = Geocoder(appContext, Locale.KOREA).getFromLocation(latitude, longitude, 1)
            val address = addresses?.firstOrNull() ?: return null
            formatShortPlace(address)
        } catch (_: Exception) {
            null
        }
    }

    fun shutdown() {
        executor.shutdownNow()
    }

    companion object {
        private val METRO_SUFFIXES = listOf("특별자치시", "특별자치도", "특별시", "광역시", "도")

        /** Geocoder Address → 읽기 좋은 짧은 지역명. */
        fun formatShortPlace(address: Address): String? {
            val adminRaw = address.adminArea?.trim().orEmpty()
            val locality = (address.locality ?: address.subAdminArea)?.trim().orEmpty()
            val sub = (address.subLocality ?: address.thoroughfare)?.trim().orEmpty()
            val adminShort = shortenAdmin(adminRaw)

            val parts = ArrayList<String>(3)
            // "경기도 이천시"처럼 도 아래의 시라면 도 이름은 생략하고 "이천시 신둔면"으로.
            // "부산광역시 수영구"처럼 광역시 아래의 구라면 "부산 수영구"로.
            if (adminShort.isNotEmpty() && !(locality.endsWith("시") && !adminShort.contains("서울") && !adminShort.contains("부산")
                        && !adminShort.contains("대구") && !adminShort.contains("인천") && !adminShort.contains("광주")
                        && !adminShort.contains("대전") && !adminShort.contains("울산") && !adminShort.contains("세종"))) {
                parts.add(adminShort)
            }
            if (locality.isNotEmpty() && locality != adminShort) parts.add(locality)
            if (sub.isNotEmpty() && sub != locality && sub != adminShort) parts.add(sub)

            if (parts.isEmpty()) {
                // fallback: feature name / full address
                val fallback = address.getAddressLine(0)?.trim().orEmpty()
                if (fallback.isNotEmpty()) return fallback.take(40)
                return null
            }
            return parts.joinToString(" ")
        }

        private fun shortenAdmin(admin: String): String {
            if (admin.isEmpty()) return ""
            for (suffix in METRO_SUFFIXES) {
                if (admin.endsWith(suffix)) return admin.removeSuffix(suffix)
            }
            return admin
        }
    }
}
