package com.retroleicacam.android.core

import java.util.Calendar
import java.util.Date

/**
 * 촬영 시간/날짜와 장소를 사진 워터마크·인화 프레임·4컷 포토부스 하단에
 * `2026.12.18 22:35 · 부산 광안리` 형태로 각인하기 위한 포맷터.
 *
 * 두 옵션은 각각 독립적으로 켜고 끌 수 있다.
 * - 시간/날짜 각인 ON  → `2026.12.18 22:35`
 * - 장소 각인 ON      → `부산 광안리`
 * - 둘 다 ON          → `2026.12.18 22:35 · 부산 광안리`
 * - 꺼져 있으면 해당 항목을 생략하고, 모두 꺼져 있으면 빈 문자열을 돌려준다.
 */
object StampFormatter {
    /** 시간/날짜 각인 문구: "2026.12.18 22:35" */
    fun dateTimeText(
        date: Date,
        calendar: Calendar = DateStampFormatter.defaultCalendar()
    ): String {
        val dateText = DateStampFormatter.leicaDateText(date, calendar)
        val timeText = DateStampFormatter.leicaTimeText(date, calendar)
        return "$dateText $timeText"
    }

    /** 장소명 정리: 앞뒤 공백 제거, 연속 공백 1칸, "대한민국 " 접두 제거. 비면 null. */
    fun normalizePlace(place: String?): String? {
        if (place == null) return null
        var cleaned = place.trim().replace(Regex("\\s+"), " ")
        if (cleaned.startsWith("대한민국 ")) cleaned = cleaned.removePrefix("대한민국 ").trim()
        if (cleaned.startsWith("South Korea ")) cleaned = cleaned.removePrefix("South Korea ").trim()
        return cleaned.ifEmpty { null }
    }

    /**
     * 옵션에 따라 각인 한 줄을 만든다.
     * 켜진 항목이 없거나 값이 없으면 빈 문자열을 돌려준다.
     */
    fun line(
        date: Date,
        calendar: Calendar = DateStampFormatter.defaultCalendar(),
        place: String? = null,
        includeTime: Boolean = true,
        includeLocation: Boolean = true
    ): String {
        val parts = ArrayList<String>(2)
        if (includeTime) parts.add(dateTimeText(date, calendar))
        if (includeLocation) {
            val normalized = normalizePlace(place)
            if (normalized != null) parts.add(normalized)
            else if (includeTime) {
                // 장소 옵션은 켜져 있지만 아직 위치명이 없으면 시간/날짜만 각인한다.
                // (includeTime=true 이므로 이미 시간이 들어 있음)
            }
        }
        return parts.joinToString(" · ")
    }

    /**
     * 워터마크/프레임 하단에 각인할 블록을 만든다.
     * 기존 날짜 각인 옆에 시간·장소를 덧붙일 때 사용한다.
     */
    fun combinedWithExistingDate(
        existingDateText: String,
        date: Date,
        calendar: Calendar = DateStampFormatter.defaultCalendar(),
        place: String? = null,
        includeTime: Boolean = false,
        includeLocation: Boolean = false
    ): String {
        val parts = ArrayList<String>(3)
        if (existingDateText.isNotBlank()) parts.add(existingDateText.trim())
        if (includeTime) parts.add(DateStampFormatter.leicaTimeText(date, calendar))
        if (includeLocation) {
            normalizePlace(place)?.let { parts.add(it) }
        }
        return parts.joinToString(" · ")
    }
}
