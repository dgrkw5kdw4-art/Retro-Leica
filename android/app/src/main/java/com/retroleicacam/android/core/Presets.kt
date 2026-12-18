package com.retroleicacam.android.core

import kotlin.math.min
import kotlin.math.max

/** 17종 필름/브랜드 카메라 룩의 픽셀 변환 파라미터 (iOS `RetroPresets`와 동일). */
object RetroPresets {

    fun leica(preset: LeicaPreset, exposureEV: Double = 0.0): FilterParameters {
        val ev = ExposureDial.clamped(exposureEV)
        return when (preset) {
            LeicaPreset.STD -> FilterParameters(
                id = "LEICA-STD",
                displayName = "STD",
                matrix = ColorMatrix3x4(
                    red = RGBTriple(1.05, -0.02, 0.00),
                    green = RGBTriple(-0.01, 1.04, 0.01),
                    blue = RGBTriple(0.00, 0.01, 1.03),
                    offset = RGBTriple(-0.005, 0.000, 0.005)
                ),
                saturation = 1.03,
                contrast = 1.04,
                brightnessOffset = 0.0,
                exposureEV = ev
            )
            LeicaPreset.VIV -> FilterParameters(
                id = "LEICA-VIV",
                displayName = "VIV",
                matrix = ColorMatrix3x4(
                    red = RGBTriple(1.14, -0.07, -0.02),
                    green = RGBTriple(-0.04, 1.11, -0.03),
                    blue = RGBTriple(-0.02, -0.06, 1.14),
                    offset = RGBTriple.ZERO
                ),
                saturation = 1.18,
                contrast = 1.06,
                brightnessOffset = 0.0,
                exposureEV = ev
            )
            LeicaPreset.CHR -> FilterParameters(
                id = "LEICA-CHR",
                displayName = "CHR",
                matrix = ColorMatrix3x4(
                    red = RGBTriple(1.00, 0.03, -0.04),
                    green = RGBTriple(0.00, 0.97, 0.02),
                    blue = RGBTriple(-0.05, 0.04, 0.90),
                    offset = RGBTriple(0.005, 0.010, 0.035)
                ),
                saturation = 0.86,
                contrast = 1.12,
                brightnessOffset = -0.012,
                shadowTint = RGBTriple(-0.010, 0.018, 0.022),
                shadowTintStrength = 0.35,
                highlightTint = RGBTriple(0.030, 0.018, -0.020),
                highlightTintStrength = 0.30,
                exposureEV = ev
            )
            LeicaPreset.MONO -> {
                // Rec.601 루마 가중치 × 1.38 고대비, 중간 회색(0.5) 고정
                val contrast = 1.38
                val weights = ColorMatrix3x4(
                    red = RGBTriple(0.299 * contrast, 0.587 * contrast, 0.114 * contrast),
                    green = RGBTriple(0.299 * contrast, 0.587 * contrast, 0.114 * contrast),
                    blue = RGBTriple(0.299 * contrast, 0.587 * contrast, 0.114 * contrast),
                    offset = RGBTriple(0.5 * (1.0 - contrast), 0.5 * (1.0 - contrast), 0.5 * (1.0 - contrast))
                )
                FilterParameters(
                    id = "LEICA-MONO",
                    displayName = "MONO",
                    matrix = weights,
                    saturation = 1.0,
                    contrast = 1.0,
                    brightnessOffset = 0.0,
                    exposureEV = ev,
                    isMonochrome = true
                )
            }
        }
    }

    fun ccd(
        preset: CCDPreset,
        grainStrength: Double,
        vignetteStrength: Double,
        exposureEV: Double = 0.0
    ): FilterParameters {
        val ev = ExposureDial.clamped(exposureEV)
        val grain = min(1.0, max(0.0, grainStrength))
        val vignette = min(1.0, max(0.0, vignetteStrength))
        return when (preset) {
            CCDPreset.CCD2004 -> FilterParameters(
                id = "CCD-ccd2004",
                displayName = "CCD 2004",
                matrix = ColorMatrix3x4(
                    red = RGBTriple(1.02, 0.02, -0.03),
                    green = RGBTriple(0.00, 1.00, 0.00),
                    blue = RGBTriple(-0.02, 0.03, 0.96),
                    offset = RGBTriple(0.010, 0.016, 0.026)
                ),
                saturation = 0.92,
                contrast = 0.95,
                brightnessOffset = 0.0,
                shadowTint = RGBTriple(-0.032, 0.020, 0.030),
                shadowTintStrength = 1.0,
                highlightTint = RGBTriple(0.042, 0.020, -0.034),
                highlightTintStrength = 1.0,
                bloomIntensity = 0.12,
                bloomRadiusPercent = 1.2,
                halationIntensity = 0.10,
                vignetteIntensity = vignette * 1.0,
                grainStrength = grain * 1.0,
                exposureEV = ev
            )
            CCDPreset.SOFT_GLOW -> FilterParameters(
                id = "CCD-softGlow",
                displayName = "SOFT GLOW",
                matrix = ColorMatrix3x4(
                    red = RGBTriple(1.03, 0.02, 0.00),
                    green = RGBTriple(0.01, 1.01, 0.01),
                    blue = RGBTriple(0.00, 0.02, 0.98),
                    offset = RGBTriple(0.020, 0.018, 0.024)
                ),
                saturation = 0.95,
                contrast = 0.92,
                brightnessOffset = 0.025,
                shadowTint = RGBTriple(-0.010, 0.014, 0.020),
                shadowTintStrength = 0.55,
                highlightTint = RGBTriple(0.055, 0.022, -0.030),
                highlightTintStrength = 0.95,
                bloomIntensity = 0.78,
                bloomRadiusPercent = 2.6,
                halationIntensity = 0.55,
                vignetteIntensity = vignette * 0.85,
                grainStrength = grain * 0.80,
                exposureEV = ev
            )
            CCDPreset.COOL -> FilterParameters(
                id = "CCD-cool",
                displayName = "COOL",
                matrix = ColorMatrix3x4(
                    red = RGBTriple(0.96, 0.02, 0.00),
                    green = RGBTriple(0.00, 1.00, 0.02),
                    blue = RGBTriple(0.00, 0.03, 1.08),
                    offset = RGBTriple(0.000, 0.004, 0.016)
                ),
                saturation = 0.90,
                contrast = 1.02,
                brightnessOffset = 0.0,
                shadowTint = RGBTriple(-0.020, 0.012, 0.040),
                shadowTintStrength = 0.85,
                highlightTint = RGBTriple(-0.010, 0.008, 0.030),
                highlightTintStrength = 0.45,
                bloomIntensity = 0.18,
                bloomRadiusPercent = 1.4,
                halationIntensity = 0.12,
                vignetteIntensity = vignette * 0.90,
                grainStrength = grain * 0.90,
                exposureEV = ev
            )
        }
    }

    // MARK: - Canon (캐논 웜 / 캐논 IXY)

    fun canon(
        preset: CanonPreset,
        grainStrength: Double,
        vignetteStrength: Double,
        exposureEV: Double = 0.0
    ): FilterParameters {
        val ev = ExposureDial.clamped(exposureEV)
        val grain = min(1.0, max(0.0, grainStrength))
        val vignette = min(1.0, max(0.0, vignetteStrength))
        return when (preset) {
            CanonPreset.PORTRAIT -> FilterParameters(
                id = "CANON-portrait",
                displayName = "캐논 웜",
                matrix = ColorMatrix3x4(
                    red = RGBTriple(1.08, 0.00, 0.00),
                    green = RGBTriple(0.00, 1.04, 0.00),
                    blue = RGBTriple(0.00, 0.01, 1.00),
                    offset = RGBTriple(0.014, 0.008, 0.006)
                ),
                saturation = 1.06,
                contrast = 1.02,
                brightnessOffset = 0.018,
                shadowTint = RGBTriple(0.016, 0.006, 0.012),
                shadowTintStrength = 0.35,
                highlightTint = RGBTriple(0.030, 0.016, 0.004),
                highlightTintStrength = 0.55,
                bloomIntensity = 0.20,
                bloomRadiusPercent = 1.8,
                halationIntensity = 0.12,
                vignetteIntensity = vignette * 0.35,
                grainStrength = grain * 0.30,
                exposureEV = ev
            )
            CanonPreset.IXY -> FilterParameters(
                id = "CANON-ixy",
                displayName = "캐논 IXY",
                matrix = ColorMatrix3x4(
                    red = RGBTriple(1.10, -0.02, 0.00),
                    green = RGBTriple(-0.01, 1.05, -0.01),
                    blue = RGBTriple(-0.01, 0.01, 1.04),
                    offset = RGBTriple(0.018, 0.008, 0.022)
                ),
                saturation = 1.14,
                contrast = 1.05,
                brightnessOffset = 0.022,
                shadowTint = RGBTriple(0.016, -0.004, 0.022),
                shadowTintStrength = 0.55,
                highlightTint = RGBTriple(0.030, 0.010, 0.024),
                highlightTintStrength = 0.80,
                bloomIntensity = 0.38,
                bloomRadiusPercent = 2.1,
                halationIntensity = 0.22,
                vignetteIntensity = vignette * 0.80,
                grainStrength = grain * 0.70,
                exposureEV = ev
            )
        }
    }

    // MARK: - Nikon (니콘 클래식 / 니콘 비비드)

    fun nikon(
        preset: NikonPreset,
        grainStrength: Double,
        vignetteStrength: Double,
        exposureEV: Double = 0.0
    ): FilterParameters {
        val ev = ExposureDial.clamped(exposureEV)
        val grain = min(1.0, max(0.0, grainStrength))
        val vignette = min(1.0, max(0.0, vignetteStrength))
        return when (preset) {
            NikonPreset.CLASSIC -> FilterParameters(
                id = "NIKON-classic",
                displayName = "니콘 클래식",
                matrix = ColorMatrix3x4(
                    red = RGBTriple(1.00, -0.03, -0.01),
                    green = RGBTriple(-0.03, 1.07, -0.01),
                    blue = RGBTriple(-0.02, 0.02, 1.14),
                    offset = RGBTriple(-0.006, 0.000, 0.008)
                ),
                saturation = 1.08,
                contrast = 1.14,
                brightnessOffset = -0.006,
                shadowTint = RGBTriple(-0.014, 0.002, 0.022),
                shadowTintStrength = 0.50,
                highlightTint = RGBTriple(-0.010, 0.010, 0.020),
                highlightTintStrength = 0.35,
                bloomIntensity = 0.05,
                bloomRadiusPercent = 1.0,
                halationIntensity = 0.04,
                vignetteIntensity = vignette * 0.75,
                grainStrength = grain * 0.65,
                exposureEV = ev
            )
            NikonPreset.VIVID -> FilterParameters(
                id = "NIKON-vivid",
                displayName = "니콘 비비드",
                matrix = ColorMatrix3x4(
                    red = RGBTriple(1.12, -0.06, -0.02),
                    green = RGBTriple(-0.05, 1.16, -0.04),
                    blue = RGBTriple(-0.02, -0.05, 1.18),
                    offset = RGBTriple(0.000, 0.004, 0.006)
                ),
                saturation = 1.24,
                contrast = 1.10,
                brightnessOffset = 0.0,
                shadowTint = RGBTriple(-0.010, 0.004, 0.016),
                shadowTintStrength = 0.35,
                highlightTint = RGBTriple(-0.006, 0.006, 0.014),
                highlightTintStrength = 0.25,
                bloomIntensity = 0.04,
                bloomRadiusPercent = 0.9,
                halationIntensity = 0.03,
                vignetteIntensity = vignette * 0.80,
                grainStrength = grain * 0.60,
                exposureEV = ev
            )
        }
    }

    // MARK: - Fuji (클래식 크롬 / X100)

    fun fuji(
        preset: FujiPreset,
        grainStrength: Double,
        vignetteStrength: Double,
        exposureEV: Double = 0.0
    ): FilterParameters {
        val ev = ExposureDial.clamped(exposureEV)
        val grain = min(1.0, max(0.0, grainStrength))
        val vignette = min(1.0, max(0.0, vignetteStrength))
        return when (preset) {
            FujiPreset.CLASSIC_CHROME -> FilterParameters(
                id = "FUJI-classicChrome",
                displayName = "클래식 크롬",
                matrix = ColorMatrix3x4(
                    red = RGBTriple(1.00, -0.02, -0.02),
                    green = RGBTriple(-0.02, 1.04, 0.00),
                    blue = RGBTriple(-0.02, 0.02, 1.02),
                    offset = RGBTriple(-0.010, 0.004, 0.006)
                ),
                saturation = 0.88,
                contrast = 1.10,
                brightnessOffset = -0.004,
                shadowTint = RGBTriple(-0.024, 0.018, 0.014),
                shadowTintStrength = 0.70,
                highlightTint = RGBTriple(0.012, 0.010, -0.004),
                highlightTintStrength = 0.40,
                bloomIntensity = 0.06,
                bloomRadiusPercent = 1.1,
                halationIntensity = 0.05,
                vignetteIntensity = vignette * 0.70,
                grainStrength = grain * 0.60,
                exposureEV = ev
            )
            FujiPreset.X100 -> FilterParameters(
                id = "FUJI-X100",
                displayName = "후지 X100",
                matrix = ColorMatrix3x4(
                    red = RGBTriple(0.98, -0.03, -0.02),
                    green = RGBTriple(-0.04, 1.08, 0.01),
                    blue = RGBTriple(-0.03, 0.04, 1.10),
                    offset = RGBTriple(-0.006, 0.008, 0.012)
                ),
                saturation = 1.06,
                contrast = 1.08,
                brightnessOffset = 0.008,
                shadowTint = RGBTriple(-0.028, 0.022, 0.024),
                shadowTintStrength = 0.75,
                highlightTint = RGBTriple(0.008, 0.016, 0.010),
                highlightTintStrength = 0.45,
                bloomIntensity = 0.10,
                bloomRadiusPercent = 1.3,
                halationIntensity = 0.07,
                vignetteIntensity = vignette * 0.65,
                grainStrength = grain * 0.60,
                exposureEV = ev
            )
        }
    }

    // MARK: - Kodak (골드 200)

    fun kodak(
        preset: KodakPreset,
        grainStrength: Double,
        vignetteStrength: Double,
        exposureEV: Double = 0.0
    ): FilterParameters {
        val ev = ExposureDial.clamped(exposureEV)
        val grain = min(1.0, max(0.0, grainStrength))
        val vignette = min(1.0, max(0.0, vignetteStrength))
        return FilterParameters(
            id = "KODAK-gold200",
            displayName = "코닥 골드 200",
            matrix = ColorMatrix3x4(
                red = RGBTriple(1.08, 0.02, -0.02),
                green = RGBTriple(0.01, 1.05, -0.02),
                blue = RGBTriple(-0.03, 0.02, 0.98),
                offset = RGBTriple(0.016, 0.010, -0.004)
            ),
            saturation = 1.08,
            contrast = 1.03,
            brightnessOffset = 0.012,
            shadowTint = RGBTriple(0.018, 0.008, -0.008),
            shadowTintStrength = 0.45,
            highlightTint = RGBTriple(0.045, 0.028, -0.015),
            highlightTintStrength = 0.70,
            bloomIntensity = 0.16,
            bloomRadiusPercent = 1.6,
            halationIntensity = 0.14,
            vignetteIntensity = vignette * 0.70,
            grainStrength = grain * 0.75,
            exposureEV = ev
        )
    }

    // MARK: - 개성 카메라 (Hasselblad 500C/M · Contax T2 · Polaroid SX-70)

    fun hasselblad(
        preset: HasselbladPreset,
        grainStrength: Double,
        vignetteStrength: Double,
        exposureEV: Double = 0.0
    ): FilterParameters {
        val ev = ExposureDial.clamped(exposureEV)
        val grain = min(1.0, max(0.0, grainStrength))
        val vignette = min(1.0, max(0.0, vignetteStrength))
        return FilterParameters(
            id = "HASSELBLAD-500CM",
            displayName = "HASSELBLAD 500C/M",
            matrix = ColorMatrix3x4(
                red = RGBTriple(1.03, -0.01, -0.01),
                green = RGBTriple(-0.01, 1.03, 0.00),
                blue = RGBTriple(-0.01, 0.01, 1.02),
                offset = RGBTriple(-0.004, 0.000, 0.002)
            ),
            saturation = 1.02,
            contrast = 1.06,
            brightnessOffset = 0.0,
            shadowTint = RGBTriple(-0.004, 0.008, 0.006),
            shadowTintStrength = 0.40,
            highlightTint = RGBTriple(0.014, 0.010, 0.002),
            highlightTintStrength = 0.35,
            bloomIntensity = 0.08,
            bloomRadiusPercent = 1.6,
            halationIntensity = 0.06,
            vignetteIntensity = vignette * 0.35,
            grainStrength = grain * 0.50,
            exposureEV = ev
        )
    }

    fun contax(
        preset: ContaxPreset,
        grainStrength: Double,
        vignetteStrength: Double,
        exposureEV: Double = 0.0
    ): FilterParameters {
        val ev = ExposureDial.clamped(exposureEV)
        val grain = min(1.0, max(0.0, grainStrength))
        val vignette = min(1.0, max(0.0, vignetteStrength))
        return FilterParameters(
            id = "CONTAX-T2",
            displayName = "CONTAX T2",
            matrix = ColorMatrix3x4(
                red = RGBTriple(1.06, -0.03, -0.01),
                green = RGBTriple(-0.03, 1.08, 0.00),
                blue = RGBTriple(-0.02, 0.01, 1.10),
                offset = RGBTriple(0.000, 0.004, 0.010)
            ),
            saturation = 1.10,
            contrast = 1.15,
            brightnessOffset = 0.004,
            shadowTint = RGBTriple(-0.008, 0.004, 0.014),
            shadowTintStrength = 0.40,
            highlightTint = RGBTriple(0.010, 0.010, 0.010),
            highlightTintStrength = 0.30,
            bloomIntensity = 0.30,
            bloomRadiusPercent = 1.5,
            halationIntensity = 0.28,
            vignetteIntensity = vignette * 0.45,
            grainStrength = grain * 0.50,
            exposureEV = ev
        )
    }

    fun polaroid(
        preset: PolaroidPreset,
        grainStrength: Double,
        vignetteStrength: Double,
        exposureEV: Double = 0.0
    ): FilterParameters {
        val ev = ExposureDial.clamped(exposureEV)
        val grain = min(1.0, max(0.0, grainStrength))
        val vignette = min(1.0, max(0.0, vignetteStrength))
        return FilterParameters(
            id = "POLAROID-SX70",
            displayName = "POLAROID SX-70",
            matrix = ColorMatrix3x4(
                red = RGBTriple(1.04, 0.03, -0.02),
                green = RGBTriple(0.02, 1.00, -0.02),
                blue = RGBTriple(-0.02, 0.03, 0.88),
                offset = RGBTriple(0.026, 0.020, 0.012)
            ),
            saturation = 0.86,
            contrast = 0.90,
            brightnessOffset = 0.028,
            shadowTint = RGBTriple(0.022, 0.012, 0.000),
            shadowTintStrength = 1.0,
            highlightTint = RGBTriple(0.050, 0.040, 0.018),
            highlightTintStrength = 1.0,
            bloomIntensity = 0.42,
            bloomRadiusPercent = 2.4,
            halationIntensity = 0.30,
            vignetteIntensity = vignette * 0.55,
            grainStrength = grain * 0.70,
            exposureEV = ev
        )
    }
}
