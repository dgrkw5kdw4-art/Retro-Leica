package com.retroleicacam.android.core

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Assert.assertNotEquals
import org.junit.Test
import java.io.File
import java.nio.file.Files
import java.util.Calendar
import java.util.TimeZone
import kotlin.math.abs
import kotlin.math.max

class RetroLeicaCamCoreTest {

    private val kst: Calendar = Calendar.getInstance(TimeZone.getTimeZone("Asia/Seoul"))

    private fun fixedDate(year: Int, month: Int, day: Int, hour: Int, minute: Int): java.util.Date {
        val c = Calendar.getInstance(TimeZone.getTimeZone("Asia/Seoul"))
        c.set(year, month - 1, day, hour, minute, 0)
        c.set(Calendar.MILLISECOND, 0)
        return c.time
    }

    private fun close(a: Double, b: Double, eps: Double = 0.0001): Boolean = abs(a - b) < eps

    // MARK: - Exposure dial

    @Test
    fun exposureDialStopsClampingSnappingAndLabels() {
        assertEquals(13, ExposureDial.stops.size)
        assertEquals(-2.0, ExposureDial.stops.first(), 1e-9)
        assertEquals(2.0, ExposureDial.stops.last(), 1e-9)
        assertEquals(0.0, ExposureDial.snapped(0.01), 1e-9)
        assertEquals(0.33, ExposureDial.snapped(0.3), 1e-9)
        assertEquals(-0.67, ExposureDial.snapped(-0.65), 1e-9)
        assertEquals(2.0, ExposureDial.snapped(5.0), 1e-9)
        assertEquals(-2.0, ExposureDial.snapped(-5.0), 1e-9)
        assertEquals("EV 0.0", ExposureDial.label(0.0))
        assertEquals("EV +0.3", ExposureDial.label(0.33))
        assertEquals("EV -0.7", ExposureDial.label(-0.67))
        assertEquals(2.0, ExposureDial.gain(1.0), 1e-9)
        assertEquals(0.5, ExposureDial.gain(-1.0), 1e-9)
        assertEquals(0.33, ExposureDial.step(0.0, 1), 1e-9)
        assertEquals(-0.33, ExposureDial.step(0.0, -1), 1e-9)
        assertEquals(0.5, ExposureDial.normalizedPosition(0.0), 1e-9)
        assertEquals(0.0, ExposureDial.normalizedPosition(-2.0), 1e-9)
        assertEquals(1.0, ExposureDial.normalizedPosition(2.0), 1e-9)
        assertEquals(0.33, ExposureDial.evForNormalizedPosition(0.58), 1e-9)
    }

    // MARK: - Presets

    @Test
    fun leicaStandardPresetKeepsNeutralGrayBalanced() {
        val p = RetroPresets.leica(LeicaPreset.STD)
        val out = p.applyPixel(0.5, 0.5, 0.5)
        assertTrue(abs(out.r - 0.5) < 0.06 && abs(out.g - 0.5) < 0.06 && abs(out.b - 0.5) < 0.06)
        assertTrue(abs(out.r - out.g) < 0.03 && abs(out.g - out.b) < 0.03)
        assertEquals("LEICA-STD", p.id)
        assertEquals("STD", p.displayName)
    }

    @Test
    fun leicaVividIncreasesSaturationOverStandard() {
        val std = RetroPresets.leica(LeicaPreset.STD).applyPixel(0.8, 0.4, 0.2)
        val viv = RetroPresets.leica(LeicaPreset.VIV).applyPixel(0.8, 0.4, 0.2)
        val stdSpread = max(std.r, max(std.g, std.b)) - minOf(std.r, std.g, std.b)
        val vivSpread = max(viv.r, max(viv.g, viv.b)) - minOf(viv.r, viv.g, viv.b)
        assertTrue(vivSpread > stdSpread)
        assertTrue(RetroPresets.leica(LeicaPreset.VIV).saturation > RetroPresets.leica(LeicaPreset.STD).saturation)
    }

    @Test
    fun leicaClassicFilmDeepensShadowsAndLowersSaturation() {
        val chr = RetroPresets.leica(LeicaPreset.CHR)
        assertEquals(0.86, chr.saturation, 1e-9)
        assertEquals(1.12, chr.contrast, 1e-9)
        assertTrue(chr.shadowTintStrength > 0)
        assertTrue(chr.highlightTintStrength > 0)
        val shadow = chr.applyPixel(0.08, 0.08, 0.08)
        assertTrue(shadow.b > shadow.r)
        assertEquals("LEICA-CHR", chr.id)
    }

    @Test
    fun leicaMonoIsGrayscaleAndHighContrast() {
        val p = RetroPresets.leica(LeicaPreset.MONO)
        assertTrue(p.isMonochrome)
        assertTrue(p.matrix.isGrayscale)
        val out = p.applyPixel(0.85, 0.3, 0.1)
        assertEquals(out.r, out.g, 1e-9)
        assertEquals(out.g, out.b, 1e-9)
        val mid = p.applyPixel(0.5, 0.5, 0.5)
        assertEquals(0.5, mid.r, 0.02)
        val bright = p.applyPixel(0.9, 0.9, 0.9)
        val dark = p.applyPixel(0.1, 0.1, 0.1)
        assertTrue(bright.r - dark.r > 0.9)
    }

    @Test
    fun ccd2004HasCyanGreenShadowsAndWarmHighlights() {
        val p = RetroPresets.ccd(CCDPreset.CCD2004, 0.55, 0.45)
        val shadow = p.applyPixel(0.1, 0.1, 0.1)
        assertTrue("shadow g/b > r", shadow.g > shadow.r && shadow.b > shadow.r)
        val highlight = p.applyPixel(0.9, 0.9, 0.9)
        assertTrue("highlight r > b", highlight.r > highlight.b)
        assertEquals("CCD-ccd2004", p.id)
    }

    @Test
    fun softGlowHasStrongerBloomAndLiftedHighlights() {
        val ccd = RetroPresets.ccd(CCDPreset.CCD2004, 0.55, 0.45)
        val glow = RetroPresets.ccd(CCDPreset.SOFT_GLOW, 0.55, 0.45)
        assertTrue(glow.bloomIntensity > ccd.bloomIntensity * 3)
        assertTrue(glow.halationIntensity > ccd.halationIntensity)
        assertTrue(glow.brightnessOffset > 0)
        assertTrue(glow.applyPixel(0.9, 0.9, 0.9).r >= ccd.applyPixel(0.9, 0.9, 0.9).r)
        assertTrue(glow.bloomRadiusPercent > ccd.bloomRadiusPercent)
    }

    @Test
    fun coolPresetShiftsToneBlue() {
        val cool = RetroPresets.ccd(CCDPreset.COOL, 0.55, 0.45)
        val ccd = RetroPresets.ccd(CCDPreset.CCD2004, 0.55, 0.45)
        val c = cool.applyPixel(0.5, 0.5, 0.5)
        val d = ccd.applyPixel(0.5, 0.5, 0.5)
        assertTrue(c.b - c.r > d.b - d.r)
        assertEquals("CCD-cool", cool.id)
    }

    @Test
    fun ccdGrainAndVignetteStrengthAreClamped() {
        val hi = RetroPresets.ccd(CCDPreset.SOFT_GLOW, 5.0, 5.0)
        assertTrue(hi.grainStrength <= 1.0)
        assertTrue(hi.vignetteIntensity <= 1.0)
        val lo = RetroPresets.ccd(CCDPreset.SOFT_GLOW, -3.0, -3.0)
        assertTrue(lo.grainStrength >= 0.0)
        assertTrue(lo.vignetteIntensity >= 0.0)
    }

    @Test
    fun exposureCompensationBrightensAndDarkensPixels() {
        val bright = RetroPresets.leica(LeicaPreset.STD, 1.0).applyPixel(0.4, 0.4, 0.4)
        val normal = RetroPresets.leica(LeicaPreset.STD, 0.0).applyPixel(0.4, 0.4, 0.4)
        val dark = RetroPresets.leica(LeicaPreset.STD, -1.0).applyPixel(0.4, 0.4, 0.4)
        assertTrue(bright.r > normal.r)
        assertTrue(dark.r < normal.r)
    }

    // MARK: - Crop

    @Test
    fun cropLandscapeImageForAllRatios() {
        val w = 4032
        val h = 3024
        val r43 = CropCalculator.centeredCropRect(w, h, AspectRatio.R4X3)
        assertEquals(PixelRect(0, 0, 4032, 3024), r43)
        val r32 = CropCalculator.centeredCropRect(w, h, AspectRatio.R3X2)
        assertEquals(PixelRect(0, 168, 4032, 2688), r32)
        val r11 = CropCalculator.centeredCropRect(w, h, AspectRatio.R1X1)
        assertEquals(PixelRect(504, 0, 3024, 3024), r11)
        val r169 = CropCalculator.centeredCropRect(w, h, AspectRatio.R16X9)
        assertEquals(PixelRect(0, 378, 4032, 2268), r169)
        for (rect in listOf(r43, r32, r11, r169)) {
            assertTrue(rect.x >= 0 && rect.y >= 0 && rect.maxX <= w && rect.maxY <= h)
        }
    }

    @Test
    fun cropPortraitImageForAllRatios() {
        val w = 3024
        val h = 4032
        assertEquals(PixelRect(0, 0, 3024, 4032), CropCalculator.centeredCropRect(w, h, AspectRatio.R4X3))
        assertEquals(PixelRect(168, 0, 2688, 4032), CropCalculator.centeredCropRect(w, h, AspectRatio.R3X2))
        assertEquals(PixelRect(0, 504, 3024, 3024), CropCalculator.centeredCropRect(w, h, AspectRatio.R1X1))
        assertEquals(PixelRect(378, 0, 2268, 4032), CropCalculator.centeredCropRect(w, h, AspectRatio.R16X9))
    }

    @Test
    fun bodyModeDefaultsAndSwitchingResetsAspect() {
        val s = RetroSettings()
        assertEquals(BodyMode.LEICA, s.bodyMode)
        assertEquals(AspectRatio.R3X2, s.aspectRatio)
        s.setBodyMode(BodyMode.CCD)
        assertEquals(AspectRatio.R4X3, s.aspectRatio)
        s.setBodyMode(BodyMode.HASSELBLAD)
        assertEquals(AspectRatio.R1X1, s.aspectRatio)
        s.setBodyMode(BodyMode.LEICA)
        assertEquals(AspectRatio.R3X2, s.aspectRatio)
        assertEquals(AspectRatio.R4X3, BodyMode.CANON.defaultAspectRatio)
        assertEquals(AspectRatio.R1X1, BodyMode.POLAROID.defaultAspectRatio)
    }

    // MARK: - Orientation & Focus

    @Test
    fun interfaceOrientationRotationMapping() {
        assertEquals(90.0, InterfaceOrientation.PORTRAIT.videoRotationAngle, 1e-9)
        assertEquals(0.0, InterfaceOrientation.LANDSCAPE_LEFT.videoRotationAngle, 1e-9)
        assertEquals(180.0, InterfaceOrientation.LANDSCAPE_RIGHT.videoRotationAngle, 1e-9)
        assertFalse(InterfaceOrientation.PORTRAIT.isLandscape)
        assertTrue(InterfaceOrientation.LANDSCAPE_LEFT.isLandscape)
    }

    @Test
    fun tapToFocusCoordinateMapping() {
        val p = FocusPointMapper.devicePoint(NormalizedPoint(0.25, 0.75), InterfaceOrientation.PORTRAIT, CameraPosition.BACK)
        assertEquals(0.75, p.x, 1e-9)
        assertEquals(0.75, p.y, 1e-9)
        val front = FocusPointMapper.devicePoint(NormalizedPoint(0.25, 0.75), InterfaceOrientation.PORTRAIT, CameraPosition.FRONT)
        assertEquals(0.75, front.x, 1e-9)
        assertEquals(0.25, front.y, 1e-9)
        val landL = FocusPointMapper.devicePoint(NormalizedPoint(0.2, 0.3), InterfaceOrientation.LANDSCAPE_LEFT, CameraPosition.BACK)
        assertEquals(0.2, landL.x, 1e-9)
        assertEquals(0.3, landL.y, 1e-9)
        val landR = FocusPointMapper.devicePoint(NormalizedPoint(0.2, 0.3), InterfaceOrientation.LANDSCAPE_RIGHT, CameraPosition.BACK)
        assertEquals(0.8, landR.x, 1e-9)
        assertEquals(0.7, landR.y, 1e-9)
        assertEquals(NormalizedPoint(0.0, 0.0), FocusPointMapper.devicePoint(NormalizedPoint(5.0, -2.0), InterfaceOrientation.PORTRAIT, CameraPosition.BACK))
    }

    @Test
    fun levelMathPortraitAndLandscape() {
        assertEquals(0.0, LevelMath.tiltDegrees(0.0, false), 0.001)
        assertEquals(0.0, LevelMath.tiltDegrees(Math.PI / 2, true), 0.001)
        assertEquals(0.57, LevelMath.tiltDegrees(Math.PI / 2 + 0.01, true), 0.01)
        assertTrue(LevelMath.isLevel(LevelMath.tiltDegrees(Math.PI / 2 + 0.01, true)))
        assertTrue(LevelMath.isLevel(0.4))
        assertFalse(LevelMath.isLevel(2.0))
        assertEquals(25.0, LevelMath.clamped(60.0), 1e-9)
        assertEquals(1.0, LevelMath.normalizedIndicator(30.0), 1e-9)
        assertEquals(0.0, LevelMath.normalizedIndicator(0.0), 1e-9)
    }

    @Test
    fun focalLengthDataAndFrameLineInsets() {
        assertEquals("28mm", LeicaFocalLength.MM28.label)
        assertEquals("f/1.4", LeicaFocalLength.MM35.aperture)
        assertEquals("F1.4", LeicaFocalLength.MM35.apertureLCDText)
        assertTrue(LeicaFocalLength.MM28.frameLineInsetFraction < LeicaFocalLength.MM35.frameLineInsetFraction)
        assertTrue(LeicaFocalLength.MM35.frameLineInsetFraction < LeicaFocalLength.MM50.frameLineInsetFraction)
        assertEquals(LeicaFocalLength.MM50, LeicaFocalLength.MM35.next)
        assertEquals(LeicaFocalLength.MM28, LeicaFocalLength.MM50.next)
    }

    // MARK: - Leica Frame & Date Stamp

    @Test
    fun leicaFrameMetadataForFixedDate() {
        val date = fixedDate(2026, 12, 18, 21, 3)
        val meta = LeicaFrameMetadataFactory.make(LeicaFocalLength.MM35, LeicaPreset.STD, date, kst)
        assertEquals("LEICA LUX", meta.cameraLabel)
        assertEquals(35, meta.focalLengthMM)
        assertEquals("LEICA LUX · 35mm f/1.4", meta.signature)
        assertEquals("SUMMILUX 35 f/1.4 ASPH.", meta.lensName)
        assertEquals("STD", meta.presetCode)
        assertEquals("2026.12.18", meta.dateText)
        assertEquals("21:03", meta.timeText)
        assertEquals("35mm · STD", meta.rightBottomText)
        assertEquals("SUMMILUX 35 f/1.4 ASPH.", meta.secondaryLine)

        val zoomMeta = LeicaFrameMetadataFactory.make(OpticalZoomLevel.X2, "f/1.48", LeicaPreset.CHR, date, kst)
        assertEquals(48, zoomMeta.focalLengthMM)
        assertEquals("LEICA LUX · 48mm f/1.48", zoomMeta.signature)
        assertEquals("CHR", zoomMeta.presetCode)
    }

    @Test
    fun leicaFrameLayoutOutputSizeAndRects() {
        val layout = LeicaFrameLayout.make(3000, 2000)
        val footer = max(48, (3000 * 0.115).toInt())
        assertEquals(footer, layout.footerHeight)
        assertEquals(3000, layout.outputWidth)
        assertEquals(2000 + footer, layout.outputHeight)
        assertTrue(layout.redDotRect.y >= 2000 && layout.redDotRect.maxY <= layout.outputHeight)
        assertTrue(layout.signatureRect.y >= 2000 && layout.signatureRect.maxX <= 3000)
        assertTrue(layout.secondaryRect.y > layout.signatureRect.y)
        assertTrue(layout.presetRect.y > layout.dateRect.y)
        assertTrue(layout.dateRect.x > layout.signatureRect.x)
        assertFalse(layout.hasStamp)
        assertNull(layout.stampRect)
        assertTrue(layout.signatureFontSize > layout.secondaryFontSize)
    }

    @Test
    fun leicaFrameLayoutSmallImageAndFooterOverride() {
        val small = LeicaFrameLayout.make(10, 10)
        assertTrue(small.footerHeight >= 48)
        assertTrue(small.outputHeight == 10 + small.footerHeight)
        val overridden = LeicaFrameLayout.make(2000, 1000, footerHeight = 120)
        assertEquals(120, overridden.footerHeight)
        assertEquals(1120, overridden.outputHeight)
    }

    @Test
    fun ccdDateStampTextFormatting() {
        val date = fixedDate(2026, 12, 18, 9, 0)
        assertEquals("'26 12 18", DateStampFormatter.dateStampText(date, kst, DateStampYearStyle.CURRENT))
        assertEquals("'04 12 18", DateStampFormatter.dateStampText(date, kst, DateStampYearStyle.RETRO_2004))
        assertEquals("2026.12.18", DateStampFormatter.leicaDateText(date, kst))
        assertEquals("09:00", DateStampFormatter.leicaTimeText(date, kst))
        assertEquals("'26", DateStampFormatter.yearBadgeTitle(date, kst))
        assertEquals(DateStampYearStyle.RETRO_2004, DateStampYearStyle.CURRENT.next)
    }

    @Test
    fun ledDotMatrixGlyphsColumnsAndDots() {
        assertEquals(5, LedDotMatrix.glyphWidth)
        assertEquals(7, LedDotMatrix.glyphHeight)
        assertEquals(53, LedDotMatrix.columns("'26 12 18"))
        assertEquals(0, LedDotMatrix.columns(""))
        val dots = LedDotMatrix.dots("'26 12 18")
        assertTrue(dots.isNotEmpty())
        assertTrue(dots.all { it.column in 0 until 53 && it.row in 0 until 7 })
        assertTrue(LedDotMatrix.pattern('Z').all { it == "00000" })
        // '0' glyph has 3 dots in top row (01110)
        assertEquals(3, LedDotMatrix.dots("0").count { it.row == 0 })
    }

    @Test
    fun dateStampLayoutBottomRightAndWithinBounds() {
        val layout = DateStampLayout.make(4032, 3024, "'26 12 18")
        assertTrue(layout.originX > 0 && layout.originY > 0)
        assertTrue(layout.gridRect.maxX <= 4032)
        assertTrue(layout.gridRect.maxY <= 3024)
        assertTrue(layout.gridRect.maxX >= 4032 - layout.trailingMargin - 2)
        assertTrue(layout.gridRect.maxY >= 3024 - layout.bottomMargin - 2)
        assertTrue(layout.pitch >= 2 && layout.dotSize >= 1 && layout.dotSize < layout.pitch)
        val dots = LedDotMatrix.dots("'26 12 18")
        val first = layout.rect(dots.first())
        assertTrue(first.x >= layout.originX && first.y >= layout.originY)
        assertTrue(layout.inkRect.width > 0 && layout.inkRect.height > 0)
    }

    @Test
    fun filterParametersIdentityHashableAndResolution() {
        val a = RetroPresets.leica(LeicaPreset.STD)
        val b = RetroPresets.leica(LeicaPreset.STD)
        assertEquals(a, b)
        assertEquals(a.hashCode(), b.hashCode())
        assertNotEquals(a, RetroPresets.leica(LeicaPreset.VIV))
        assertFalse(ColorMatrix3x4.IDENTITY.isGrayscale)
        assertTrue(RetroPresets.leica(LeicaPreset.MONO).matrix.isGrayscale)
        val scaled = ColorMatrix3x4.IDENTITY.scaled(2.0)
        assertEquals(2.0, scaled.red.r, 1e-9)
    }

    @Test
    fun flashTimerAndAspectCycles() {
        assertEquals(FlashMode.ON, FlashMode.AUTO.next)
        assertEquals(FlashMode.OFF, FlashMode.ON.next)
        assertEquals(FlashMode.AUTO, FlashMode.OFF.next)
        assertEquals(ShutterTimer.THREE, ShutterTimer.OFF.next)
        assertEquals(0, ShutterTimer.OFF.seconds)
        assertEquals(3, ShutterTimer.THREE.seconds)
        assertEquals(10, ShutterTimer.TEN.seconds)
        assertEquals(AspectRatio.R3X2, AspectRatio.R4X3.next)
        assertEquals(AspectRatio.R4X3, AspectRatio.R16X9.next)
    }

    @Test
    fun fakeExposureMeterReadout() {
        val s = RetroSettings()
        val readout = FakeExposureMeter.readout(s)
        assertEquals("LEICA M", readout.bodyBadgeText)
        assertEquals("1/125s", readout.shutterText)
        assertEquals("F1.4", readout.apertureText)
        assertEquals("ISO 200", readout.isoText)
        assertEquals("EV 0.0", readout.evText)
        assertEquals("3:2", readout.ratioText)
        assertEquals("STD", readout.filterText)
        assertEquals("24mm", readout.focalText)

        val live = LiveExposureReading(400.0, 1.0 / 250.0)
        val liveReadout = FakeExposureMeter.readout(s, live)
        assertEquals("1/250s", liveReadout.shutterText)
        assertEquals("ISO 400", liveReadout.isoText)

        val manual = s.copy(exposureMode = ExposureControlMode.MANUAL, manualShutterSeconds = 1.0 / 60.0, manualISO = 800.0)
        val manualReadout = FakeExposureMeter.readout(manual)
        assertEquals("1/60s", manualReadout.shutterText)
        assertEquals("ISO 800", manualReadout.isoText)
    }

    @Test
    fun settingsSummaryTextAndOverlayToggleMapping() {
        val s = RetroSettings()
        assertEquals("LEICA · STD · 24mm · 3:2 · EV 0.0", s.summaryText())
        val leica = s.copy(); leica.overlayStampEnabled = false; assertFalse(leica.leicaWatermarkEnabled)
        val ccd = RetroSettings(bodyMode = BodyMode.CCD); ccd.overlayStampEnabled = false; assertFalse(ccd.ccdDateStampEnabled)
        val pol = RetroSettings(bodyMode = BodyMode.POLAROID); pol.overlayStampEnabled = false; assertFalse(pol.polaroidFrameEnabled)
        assertEquals("CCD 2004 · CCD '04 · 3:2 · EV 0.0", ccd.summaryText())
    }

    // MARK: - Aperture & hardware

    @Test
    fun apertureBlurOptionsLabelsAndMonotonicBlurRadiusDecrease() {
        assertEquals(6, ApertureBlur.entries.size)
        assertEquals("OFF", ApertureBlur.OFF.shortTitle)
        assertEquals("F1.4", ApertureBlur.F14.shortTitle)
        assertEquals("f/1.4", ApertureBlur.F14.apertureLabel)
        assertEquals(0.0, ApertureBlur.OFF.blurStrength, 1e-9)
        assertEquals(0.0, ApertureBlur.F80.blurStrength, 1e-9)
        assertEquals(1.0, ApertureBlur.F14.blurStrength, 1e-9)
        val strengths = listOf(ApertureBlur.F14, ApertureBlur.F20, ApertureBlur.F28, ApertureBlur.F40, ApertureBlur.F80).map { it.blurStrength }
        for (i in 0 until strengths.size - 1) assertTrue(strengths[i] > strengths[i + 1])
        assertTrue(ApertureBlur.F14.blurRadius(1000f) > 0f)
        assertEquals(ApertureBlur.OFF, ApertureBlur.F80.next)
        assertEquals(ApertureBlur.F14, ApertureBlur.OFF.next)
    }

    @Test
    fun apertureBlurShowsOnTopLCDReadoutInRealTime() {
        val s = RetroSettings(apertureBlur = ApertureBlur.F20)
        assertEquals("SIM F2.0", FakeExposureMeter.readout(s).apertureText)
        assertEquals("f/2.0", s.resolvedApertureLabel())
        val off = RetroSettings()
        assertEquals("F1.4", FakeExposureMeter.readout(off).apertureText)
    }

    @Test
    fun proGuideScenesProvideFiveValidRecommendations() {
        assertEquals(5, ProGuideScene.entries.size)
        for (scene in ProGuideScene.entries) {
            assertTrue(scene.chipTitle.isNotEmpty())
            assertTrue(scene.tipText.isNotEmpty())
            assertTrue(scene.coachLine.contains(scene.suggestedApertureLCDText))
            assertTrue(scene.recommendedEV in -2.0..2.0)
            assertTrue(scene.recommendedPresetTitle.isNotEmpty())
        }
        assertEquals(BodyMode.CCD, ProGuideScene.FOOD_CAFE.recommendedBodyMode)
        assertEquals(LeicaFocalLength.MM50, ProGuideScene.PORTRAIT.recommendedFocalLength)
        assertEquals(ApertureBlur.F80, ProGuideScene.LANDSCAPE.suggestedAperture)
    }

    @Test
    fun applyingProGuideSceneSetsAllRecommendedSettings() {
        val s = RetroSettings()
        for (scene in ProGuideScene.entries) {
            s.applyProGuideScene(scene)
            assertTrue(s.matchesProGuideScene(scene))
            assertEquals(scene.recommendedBodyMode, s.bodyMode)
            assertEquals(scene.recommendedFocalLength, s.focalLength)
            assertEquals(ExposureDial.snapped(scene.recommendedEV), s.exposureEV, 1e-9)
            assertEquals(scene.suggestedAperture, s.apertureBlur)
            assertEquals(scene.recommendedBodyMode.defaultAspectRatio, s.aspectRatio)
        }
    }

    @Test
    fun proGuideCheatSheetCoversApertureFocalLengthAndExposure() {
        assertEquals(3, ProCheatSheetCategory.entries.size)
        assertEquals(5, ProGuideCheatSheet.items(ProCheatSheetCategory.APERTURE).size)
        assertEquals(3, ProGuideCheatSheet.items(ProCheatSheetCategory.FOCAL_LENGTH).size)
        assertEquals(4, ProGuideCheatSheet.items(ProCheatSheetCategory.EXPOSURE).size)
        assertEquals(12, ProGuideCheatSheet.items.size)
        assertTrue(ProGuideCheatSheet.introNote.contains("f/1.48"))
        assertTrue(ProCheatSheetCategory.entries.all { it.title.isNotEmpty() })
    }

    @Test
    fun torchSettingEffectiveModeAndFrontCameraSafety() {
        val s = RetroSettings(torch = TorchSetting.ON, cameraPosition = CameraPosition.BACK)
        assertTrue(s.isTorchActive)
        assertEquals(TorchSetting.ON, s.effectiveTorchMode(true))
        assertEquals(TorchSetting.OFF, s.effectiveTorchMode(false))
        val front = s.copy(cameraPosition = CameraPosition.FRONT)
        assertFalse(front.isTorchActive)
        assertEquals(TorchSetting.OFF, front.effectiveTorchMode(true))
        assertEquals(TorchSetting.OFF, TorchSetting.ON.next)
    }

    @Test
    fun physicalApertureStopsLabelsAndBokehFallback() {
        assertEquals(5, PhysicalAperture.entries.size)
        assertEquals(4, PhysicalAperture.iPhone18ProStops.size)
        assertTrue(PhysicalAperture.AUTO.isAuto)
        assertEquals("f/1.48", PhysicalAperture.F148.lcdText)
        assertEquals("f/4.0", PhysicalAperture.F400.lcdText)
        assertEquals(ApertureBlur.F14, PhysicalAperture.F148.suggestedBokehFallback)
        assertEquals(ApertureBlur.F40, PhysicalAperture.F400.suggestedBokehFallback)
        assertEquals(listOf(PhysicalAperture.F148, PhysicalAperture.F280), PhysicalAperture.matching(listOf(1.48, 2.81, 3.5)))
        assertEquals(PhysicalAperture.F180, PhysicalAperture.F148.next)
    }

    @Test
    fun physicalApertureLCDPriorityAndWatermarkAperture() {
        val supported = RetroSettings(physicalAperture = PhysicalAperture.F148, zoomLevel = OpticalZoomLevel.X1)
        assertEquals("PHYS f/1.48", FakeExposureMeter.apertureText(supported, physicalApertureSupported = true))
        assertEquals("f/1.48", supported.resolvedApertureLabel(physicalApertureSupported = true))
        assertEquals("SIM F1.4", FakeExposureMeter.apertureText(supported, physicalApertureSupported = false))
        val unsupportedZoom = supported.copy(zoomLevel = OpticalZoomLevel.X2, apertureBlur = ApertureBlur.F28)
        assertEquals("SIM F2.8", FakeExposureMeter.apertureText(unsupportedZoom, physicalApertureSupported = true))
        assertEquals("SIM F1.4", FakeExposureMeter.apertureText(unsupportedZoom.copy(apertureBlur = ApertureBlur.OFF), true))
    }

    @Test
    fun opticalZoomLevelMappingSwitchOverAndFocalReflection() {
        assertEquals(5, OpticalZoomLevel.entries.size)
        assertEquals(0.5, OpticalZoomLevel.X05.zoomFactor, 1e-9)
        assertEquals(13, OpticalZoomLevel.X05.focalLengthMM)
        assertEquals(24, OpticalZoomLevel.X1.focalLengthMM)
        assertEquals(200, OpticalZoomLevel.X8.focalLengthMM)
        assertEquals("24mm", OpticalZoomLevel.X1.focalLabel)
        assertTrue(OpticalZoomLevel.X1.supportsPhysicalVariableAperture)
        assertFalse(OpticalZoomLevel.X05.supportsPhysicalVariableAperture)
        assertEquals(OpticalZoomLevel.X2, OpticalZoomLevel.nearest(2.1))
        assertEquals(listOf(OpticalZoomLevel.X05, OpticalZoomLevel.X1, OpticalZoomLevel.X2), OpticalZoomLevel.availableLevels(0.5, 2.0))
        assertEquals(2.1, OpticalZoomMapping.resolvedZoomFactor(OpticalZoomLevel.X2, listOf(2.1), 0.5, 8.0), 1e-9)
        assertEquals(2.0, OpticalZoomMapping.resolvedZoomFactor(OpticalZoomLevel.X2, listOf(4.0), 0.5, 8.0), 1e-9)
        assertEquals(4.0, OpticalZoomMapping.resolvedZoomFactor(OpticalZoomLevel.X8, emptyList(), 0.5, 4.0), 1e-9)
    }

    @Test
    fun manualExposureClampingSteppingAndLCDReadout() {
        assertEquals(1.0 / 4000.0, ManualExposure.clampedShutter(1.0 / 99999.0), 1e-9)
        assertEquals(0.5, ManualExposure.clampedShutter(10.0), 1e-9)
        assertEquals(50.0, ManualExposure.clampedISO(1.0), 1e-9)
        assertEquals(3200.0, ManualExposure.clampedISO(99999.0), 1e-9)
        assertEquals(1.0 / 125.0, ManualExposure.snappedShutter(1.0 / 130.0), 1e-9)
        assertEquals(1.0 / 250.0, ManualExposure.steppedShutter(1.0 / 125.0, -1), 1e-9)
        assertEquals(1.0 / 60.0, ManualExposure.steppedShutter(1.0 / 125.0, 1), 1e-9)
        assertEquals(400.0, ManualExposure.steppedISO(320.0, 1), 1e-9)
        assertEquals(250.0, ManualExposure.steppedISO(320.0, -1), 1e-9)
        assertEquals("1/125s", ManualExposure.shutterLabel(1.0 / 125.0))
        assertEquals("1/2s", ManualExposure.shutterLabel(0.5))
        assertEquals("ISO 200", ManualExposure.isoLabel(200.0))
    }

    @Test
    fun photoResolutionClampingAndDimensionSelection() {
        assertEquals(3, PhotoResolution.entries.size)
        assertEquals(48.0, PhotoResolution.MP48.megapixels, 1e-9)
        assertEquals(PhotoResolution.MP24, PhotoResolution.MP12.next)
        assertEquals(PhotoResolution.MP12, PhotoResolution.MP48.nextClamped(13.0))
        assertEquals(PhotoResolution.MP24, PhotoResolution.MP12.nextClamped(24.0))
        assertEquals(PhotoResolution.MP24, PhotoResolutionPolicy.clamped(PhotoResolution.MP48, 24.0))
        assertEquals(PhotoResolution.MP12, PhotoResolutionPolicy.clamped(PhotoResolution.MP12, 12.0))
        val dims = listOf(PhotoDimensions(4000, 3000), PhotoDimensions(6000, 4500), PhotoDimensions(8000, 6000))
        assertEquals(dims[1], PhotoResolutionPolicy.selectDimensions(PhotoResolution.MP24, dims))
        assertEquals(dims[2], PhotoResolutionPolicy.selectDimensions(PhotoResolution.MP48, dims))
        assertNull(PhotoResolutionPolicy.selectDimensions(PhotoResolution.MP12, emptyList()))
    }

    @Test
    fun histogramBinCalculationAndNormalization() {
        assertEquals(32, LuminanceHistogram.BIN_COUNT)
        assertEquals(0, HistogramCalculator.binIndex(0.0))
        assertEquals(31, HistogramCalculator.binIndex(1.0))
        assertEquals(16, HistogramCalculator.binIndex(0.5))
        assertEquals(1.0, HistogramCalculator.luminance(1.0, 1.0, 1.0), 1e-9)
        assertEquals(0.7152, HistogramCalculator.luminance(0.0, 1.0, 0.0), 1e-9)
        val hist = HistogramCalculator.computeFromLuminances(listOf(0.0, 0.0, 1.0, 0.5))
        assertEquals(4, hist.sampleCount)
        assertEquals(1.0, hist.bins.sum(), 1e-9)
        assertEquals(0.5, hist.bins[0], 1e-9)
        assertEquals(32, hist.displayHeights.size)
        assertEquals(1.0, hist.displayHeights.max(), 1e-9)
        assertEquals(0, hist.peakBinIndex)
        assertEquals(LuminanceHistogram.EMPTY, HistogramCalculator.computeFromLuminances(emptyList()))

        // BGRA buffer: one pure white pixel at (0,0), one black at (1,0)
        val bytes = byteArrayOf(
            0xFF.toByte(), 0xFF.toByte(), 0xFF.toByte(), 0xFF.toByte(),
            0x00, 0x00, 0x00, 0xFF.toByte()
        )
        val bg = HistogramCalculator.computeFromBGRA(bytes, 2, 1, 8, 1)
        assertEquals(2, bg.sampleCount)
        assertEquals(0.5, bg.bins[31], 1e-9)
        assertEquals(0.5, bg.bins[0], 1e-9)
    }

    @Test
    fun hardwareSettingsDefaultsAndPersistenceCodable() {
        val s = RetroSettings()
        assertEquals(OpticalZoomLevel.X1, s.zoomLevel)
        assertEquals(PhotoResolution.MP12, s.photoResolution)
        assertEquals(ExposureControlMode.AUTO, s.exposureMode)
        assertEquals(1.0 / 125.0, s.manualShutterSeconds, 1e-9)
        assertEquals(200.0, s.manualISO, 1e-9)
        assertTrue(s.histogramEnabled)
        assertTrue(s.soundEffectsEnabled)
        assertTrue(s.timeStampEnabled)
        assertTrue(s.locationStampEnabled)
        assertEquals(CanonPreset.PORTRAIT, s.canonPreset)
        assertEquals(NikonPreset.CLASSIC, s.nikonPreset)
        assertEquals(FujiPreset.CLASSIC_CHROME, s.fujiPreset)
        assertEquals(CaptureMode.PHOTO, s.captureMode)

        val modified = s.copy(
            bodyMode = BodyMode.FUJI,
            fujiPreset = FujiPreset.X100,
            zoomLevel = OpticalZoomLevel.X4,
            photoResolution = PhotoResolution.MP48,
            exposureMode = ExposureControlMode.MANUAL,
            manualISO = 800.0,
            timeStampEnabled = false,
            locationStampEnabled = true,
            locationLabel = "부산 수영구 광안동",
            exposureEV = 0.33
        )
        val json = RetroSettings.toJson(modified)
        val restored = RetroSettings.fromJson(json)
        assertEquals(modified, restored)
        assertEquals("부산 수영구 광안동", restored?.locationLabel)
        assertFalse(restored?.timeStampEnabled ?: true)
        assertNotNull(RetroSettings.fromJson("{}"))
    }

    // MARK: - Film looks

    @Test
    fun filmLookCatalogCountsLabelsAndBrandThemeMapping() {
        assertEquals(17, FilmLook.entries.size)
        assertEquals(4, FilmLook.leicaLooks.size)
        assertEquals(3, FilmLook.ccdLooks.size)
        assertEquals(7, FilmLook.groupedLooks.size)
        assertEquals(CameraBrandTheme.LEICA, FilmLook.LEICA_STD.brandTheme)
        assertEquals(CameraBrandTheme.RETRO_CCD, FilmLook.CCD2004.brandTheme)
        assertEquals(CameraBrandTheme.CANON, FilmLook.CANON_PORTRAIT.brandTheme)
        assertEquals(CameraBrandTheme.NIKON, FilmLook.NIKON_CLASSIC.brandTheme)
        assertEquals(CameraBrandTheme.FUJI, FilmLook.FUJI_CLASSIC_CHROME.brandTheme)
        assertEquals(CameraBrandTheme.FUJI_X100, FilmLook.FUJI_X100.brandTheme)
        assertEquals(CameraBrandTheme.KODAK, FilmLook.KODAK_GOLD200.brandTheme)
        assertEquals(CameraBrandTheme.HASSELBLAD, FilmLook.HASSELBLAD_500.brandTheme)
        assertEquals(CameraBrandTheme.CONTAX, FilmLook.CONTAX_T2.brandTheme)
        assertEquals(CameraBrandTheme.POLAROID, FilmLook.POLAROID_SX70.brandTheme)
        for (look in FilmLook.entries) {
            val p = look.filterParameters()
            assertEquals(look.raw, p.id)
            assertTrue(look.displayName.isNotEmpty() && look.captionText.isNotEmpty() && look.englishName.isNotEmpty())
        }
        assertTrue(FilmLook.LEICA_MONO.isMonochrome)
        assertTrue(FilmLook.POLAROID_SX70.isInstantFilm)
        assertFalse(FilmLook.LEICA_STD.isInstantFilm)
    }

    @Test
    fun canonAndNikonLookParameters() {
        val warm = RetroPresets.canon(CanonPreset.PORTRAIT, 0.55, 0.45)
        assertEquals("CANON-portrait", warm.id)
        assertTrue(warm.brightnessOffset > 0)
        assertTrue(warm.highlightTint.r > warm.highlightTint.b)
        val ixy = RetroPresets.canon(CanonPreset.IXY, 0.55, 0.45)
        assertTrue(ixy.saturation > warm.saturation)
        assertTrue(ixy.bloomIntensity > warm.bloomIntensity)

        val classic = RetroPresets.nikon(NikonPreset.CLASSIC, 0.55, 0.45)
        assertEquals("NIKON-classic", classic.id)
        assertTrue(classic.contrast > 1.1)
        assertTrue(classic.matrix.blue.b > 1.1)
        val vivid = RetroPresets.nikon(NikonPreset.VIVID, 0.55, 0.45)
        assertTrue(vivid.saturation > classic.saturation)
        assertTrue(vivid.matrix.green.g > classic.matrix.green.g)
    }

    @Test
    fun fujiKodakAndSpecialtyCameraLookParameters() {
        val chrome = RetroPresets.fuji(FujiPreset.CLASSIC_CHROME, 0.55, 0.45)
        assertEquals("FUJI-classicChrome", chrome.id)
        assertTrue(chrome.saturation < 1.0)
        assertTrue(chrome.shadowTint.g > chrome.shadowTint.r)
        val x100 = RetroPresets.fuji(FujiPreset.X100, 0.55, 0.45)
        assertTrue(x100.matrix.blue.b > 1.05)
        assertTrue(x100.matrix.green.g > 1.05)

        val gold = RetroPresets.kodak(KodakPreset.GOLD200, 0.55, 0.45)
        assertEquals("KODAK-gold200", gold.id)
        assertTrue(gold.highlightTint.r > gold.highlightTint.b)
        assertTrue(gold.highlightTintStrength > 0.5)

        val hasselblad = RetroPresets.hasselblad(HasselbladPreset.MEDIUM_FORMAT, 0.55, 0.45)
        assertEquals("HASSELBLAD-500CM", hasselblad.id)
        assertEquals(1.02, hasselblad.saturation, 1e-9)
        assertTrue(hasselblad.vignetteIntensity < gold.vignetteIntensity)

        val contax = RetroPresets.contax(ContaxPreset.T_STAR, 0.55, 0.45)
        assertEquals("CONTAX-T2", contax.id)
        assertTrue(contax.contrast > 1.1)
        assertTrue(contax.bloomIntensity > 0.2)

        val polaroid = RetroPresets.polaroid(PolaroidPreset.SX70, 0.55, 0.45)
        assertEquals("POLAROID-SX70", polaroid.id)
        assertTrue(polaroid.brightnessOffset > 0.02)
        assertTrue(polaroid.saturation < 1.0)
        assertTrue(polaroid.contrast < 1.0)
        assertTrue(polaroid.highlightTint.r > polaroid.highlightTint.b)
    }

    @Test
    fun filterIntensityBlendingZeroToHundredPercent() {
        val p = RetroPresets.leica(LeicaPreset.VIV)
        val original = RGBTriple(0.8, 0.4, 0.2)
        val filtered = p.applyPixel(0.8, 0.4, 0.2)
        assertEquals(original, p.applyPixel(0.8, 0.4, 0.2, 0.0))
        val full = p.applyPixel(0.8, 0.4, 0.2, 1.0)
        assertEquals(filtered.r, full.r, 1e-9)
        assertEquals(filtered.g, full.g, 1e-9)
        assertEquals(filtered.b, full.b, 1e-9)
        val half = p.applyPixel(0.8, 0.4, 0.2, 0.5)
        assertTrue(half.r > original.r && half.r < filtered.r || abs(half.r - (original.r + filtered.r) / 2) < 1e-6)
        assertEquals(1.0, FilterIntensity.clamped(5.0), 1e-9)
        assertEquals(0.0, FilterIntensity.clamped(-1.0), 1e-9)
        assertEquals(1.0, FilterIntensity.clamped(Double.NaN), 1e-9)
        val mono = RetroPresets.leica(LeicaPreset.MONO)
        val partial = mono.applyPixel(0.9, 0.2, 0.1, 0.5)
        assertTrue(partial.r > partial.g && partial.g > partial.b)
    }

    @Test
    fun photoEXIFMetadataParsingFormattingAndMerge() {
        assertEquals(50.0, PhotoEXIFMetadata.parseFocalLength("50mm")!!, 1e-9)
        assertEquals(1.8, PhotoEXIFMetadata.parseAperture("f/1.8")!!, 1e-9)
        assertEquals(1.0 / 125.0, PhotoEXIFMetadata.parseShutter("1/125s")!!, 1e-9)
        assertEquals(2.5, PhotoEXIFMetadata.parseShutter("2.5")!!, 1e-9)
        assertEquals(400, PhotoEXIFMetadata.parseISO("ISO 400"))
        assertNull(PhotoEXIFMetadata.parseFocalLength("abc"))
        assertNull(PhotoEXIFMetadata.parseAperture("0"))

        val exif = PhotoEXIFMetadata(50.0, 1.8, 1.0 / 125.0, 400, fixedDate(2026, 12, 18, 21, 3))
        assertEquals("50mm", exif.focalText)
        assertEquals("f/1.8", exif.apertureText)
        assertEquals("1/125s", exif.shutterText)
        assertEquals("ISO 400", exif.isoText)
        assertEquals("50mm · f/1.8 · 1/125s · ISO 400", exif.specLine)
        assertEquals("2026.12.18", exif.dateText(kst))
        assertTrue(exif.isComplete)
        val merged = PhotoEXIFMetadata(iso = 800).merged(exif)
        assertEquals(800, merged.iso)
        assertEquals(50.0, merged.focalLengthMM!!, 1e-9)
        val parsedDate = PhotoEXIFMetadata.parseExifDateString("2026:12:18 21:03:00", kst)
        assertNotNull(parsedDate)
        assertEquals("2026.12.18", DateStampFormatter.leicaDateText(parsedDate!!, kst))
        assertEquals(PhotoEXIFMetadata(1.25, 2.0, 0.01, 100), PhotoEXIFMetadata(1.25, 2.0, 0.01, 100))
    }

    @Test
    fun galleryPrintLayoutFrameStylesAndMetadata() {
        assertEquals(2, GalleryPrintFrameStyle.entries.size)
        assertEquals(0xF6F3EC, GalleryPrintFrameStyle.WHITE.backgroundHex)
        assertEquals(0x111113, GalleryPrintFrameStyle.MATTE_BLACK.backgroundHex)
        val meta = GalleryPrintMetadata.make(
            exif = PhotoEXIFMetadata(50.0, 1.8, 1.0 / 125.0, 400, fixedDate(2026, 12, 18, 21, 3)),
            look = FilmLook.CANON_PORTRAIT,
            caption = "2026 겨울, 부산",
            calendar = kst
        )
        assertEquals("LEICA LUX", meta.brandLabel)
        assertEquals("50mm · f/1.8 · 1/125s · ISO 400", meta.specLine)
        assertEquals("2026.12.18", meta.dateText)
        assertEquals("2026.12.18 · 캐논 웜", meta.dateLookText)

        val layout = GalleryPrintLayout.make(3000, 2000, GalleryPrintFrameStyle.WHITE, hasCaption = true)
        assertEquals(3000 + layout.border * 2, layout.outputWidth)
        assertEquals(layout.border + 2000 + layout.footerHeight + layout.border, layout.outputHeight)
        assertEquals(layout.border, layout.photoRect.x)
        assertEquals(layout.border, layout.photoRect.y)
        assertTrue(layout.footerRect.y == layout.photoRect.maxY)
        assertTrue(layout.brandRect.isNotEmptyRect())
        assertTrue(layout.captionRect.height > 0)
        assertTrue(layout.redDotRect.x < layout.brandRect.x)
        val noCaption = GalleryPrintLayout.make(3000, 2000, GalleryPrintFrameStyle.MATTE_BLACK, hasCaption = false)
        assertEquals(0, noCaption.captionRect.height)
        assertTrue(noCaption.footerHeight < layout.footerHeight)
        assertEquals(0xD92B2B, layout.redDotColorHex)
    }

    @Test
    fun polaroidInstantFrameLayoutAndMetadata() {
        val meta = PolaroidFrameMetadata.make(caption = "부산 바다", date = fixedDate(2026, 12, 18, 21, 3), calendar = kst)
        assertEquals("POLAROID SX-70", meta.brandLabel)
        assertEquals("2026.12.18", meta.dateText)
        assertEquals("부산 바다", meta.caption)
        val layout = PolaroidFrameLayout.make(2000, 2000, hasCaption = true)
        assertTrue(layout.sideBorder > 0)
        assertTrue(layout.bottomBorder > layout.topBorder * 2)
        assertEquals(2000 + layout.sideBorder * 2, layout.outputWidth)
        assertEquals(layout.topBorder + 2000 + layout.bottomBorder, layout.outputHeight)
        assertEquals(layout.topBorder + 2000, layout.bottomRect.y)
        assertTrue(layout.brandRect.x < layout.dateRect.x)
        assertTrue(layout.brandRect.maxY <= layout.bottomRect.maxY)
        val noCap = PolaroidFrameLayout.make(2000, 2000, hasCaption = false)
        assertTrue(noCap.bottomBorder < layout.bottomBorder)
        assertEquals(0, noCap.captionRect.height)
    }

    @Test
    fun photoBoothLayout2x2And1x4Coordinates() {
        assertEquals(2, PhotoBoothLayoutMode.GRID_2X2.columns)
        assertEquals(2, PhotoBoothLayoutMode.GRID_2X2.rows)
        assertEquals(1, PhotoBoothLayoutMode.STRIP_1X4.columns)
        assertEquals(4, PhotoBoothLayoutMode.STRIP_1X4.rows)
        assertEquals(PhotoBoothLayoutMode.STRIP_1X4, PhotoBoothLayoutMode.GRID_2X2.next)

        val grid = PhotoBoothLayout.make(PhotoBoothLayoutMode.GRID_2X2, PhotoBoothFrameStyle.WHITE, 1080, 1350, hasCaption = true)
        assertEquals(4, grid.cellRects.size)
        assertEquals(grid.outerPadding, grid.cellRects[0].x)
        assertEquals(grid.outerPadding, grid.cellRects[0].y)
        assertEquals(grid.cellRects[0].maxX + grid.gutter, grid.cellRects[1].x)
        assertEquals(grid.cellRects[0].maxY + grid.gutter, grid.cellRects[2].y)
        assertEquals(grid.outerPadding * 2 + 1080 * 2 + grid.gutter, grid.outputWidth)
        assertTrue(grid.footerRect.y >= grid.cellRects[3].maxY)
        assertEquals(grid.outputWidth - grid.outerPadding * 2, grid.footerRect.width)
        for (i in grid.cellRects.indices) for (j in i + 1 until grid.cellRects.size) {
            assertFalse(grid.cellRects[i].overlaps(grid.cellRects[j]))
        }
        assertTrue(grid.captionRect.height > 0)
        assertTrue(grid.dateRect.x == grid.outerPadding)

        val strip = PhotoBoothLayout.make(PhotoBoothLayoutMode.STRIP_1X4, PhotoBoothFrameStyle.MATTE_BLACK, 1080, 1350)
        assertEquals(4, strip.cellRects.size)
        assertTrue(strip.cellRects.all { it.x == strip.outerPadding })
        for (i in 0 until 3) assertEquals(strip.cellRects[i].maxY + strip.gutter, strip.cellRects[i + 1].y)
        assertEquals(strip.outerPadding * 2 + 1080, strip.outputWidth)
        assertEquals(0x111113, strip.backgroundColorHex)
        assertEquals(0x2E3034, strip.borderHex)
    }

    @Test
    fun camcorderTimecodeOverlayAndVideoRecipe() {
        assertEquals("00:00", CamcorderTimecode.format(0.0))
        assertEquals("01:05", CamcorderTimecode.format(65.4))
        assertEquals("1:01:01", CamcorderTimecode.format(3661.0))
        assertEquals("REC 00:07", CamcorderTimecode.recLabel(7.0))
        val date = fixedDate(2026, 12, 18, 21, 3)
        assertEquals("DEC. 18 2026", CamcorderOverlayFormatter.dateText(date, kst))
        assertEquals("PM 9:03:00", CamcorderOverlayFormatter.clockText(date, kst))
        assertEquals(listOf("PM 9:03:00", "DEC. 18 2026"), CamcorderOverlayFormatter.overlayLines(date, kst))
        val settings = RetroSettings(bodyMode = BodyMode.CCD, camcorderOverlayEnabled = true, exposureEV = 0.33)
        val recipe = VideoGradeRecipe.make(settings, date, kst)
        assertEquals(FilmLook.CCD2004, recipe.look)
        assertEquals(2, recipe.overlayLines.size)
        assertEquals(FilmLook.CCD2004.raw, recipe.filterParameters().id)
        val noOverlay = VideoGradeRecipe.make(settings.copy(camcorderOverlayEnabled = false), date, kst)
        assertTrue(noOverlay.overlayLines.isEmpty())
    }

    @Test
    fun cameraBrandThemesAndRealtimeSettingsMapping() {
        assertEquals(10, CameraBrandTheme.entries.size)
        assertEquals("LEICA M", CameraBrandTheme.LEICA.brandName)
        assertEquals(0x0B0B0C, CameraBrandTheme.LEICA.bodyHex)
        assertEquals(0xFF8A1E, CameraBrandTheme.LEICA.lcdAccentHex)
        assertTrue(CameraBrandTheme.CANON.isLightLCDPanel)
        assertTrue(CameraBrandTheme.CANON.usesRedRingAccent)
        assertTrue(CameraBrandTheme.NIKON.usesYellowStripe)
        assertTrue(CameraBrandTheme.FUJI_X100.usesEmeraldFilmWindow)
        assertTrue(CameraBrandTheme.HASSELBLAD.usesWaistLevelSquareFinder)
        assertTrue(CameraBrandTheme.POLAROID.usesInstantWhiteFrame)
        assertTrue(CameraBrandTheme.CONTAX.usesChromeBezel)
        assertTrue(CameraBrandTheme.RETRO_CCD.usesChromeBezel)
        assertFalse(CameraBrandTheme.CANON.usesChromeBezel)

        val s = RetroSettings()
        s.apply(FilmLook.FUJI_X100)
        assertEquals(BodyMode.FUJI, s.bodyMode)
        assertEquals(FujiPreset.X100, s.fujiPreset)
        assertEquals(CameraBrandTheme.FUJI_X100, s.brandTheme)
        assertEquals("FUJI-X100", s.activeFilterID)
        s.apply(FilmLook.HASSELBLAD_500)
        assertEquals(AspectRatio.R1X1, s.aspectRatio)
        assertEquals(CameraBrandTheme.HASSELBLAD, s.brandTheme)
        s.apply(FilmLook.POLAROID_SX70)
        assertEquals(BodyMode.POLAROID, s.bodyMode)
        assertEquals(CameraBrandTheme.POLAROID, s.brandTheme)
        assertEquals("POLAROID-SX70", s.activeFilterID)
        s.canonPreset = CanonPreset.IXY
        s.setBodyMode(BodyMode.CANON)
        assertEquals("캐논 IXY", s.activePresetTitle)
    }

    @Test
    fun brandSkinTokensCoverEveryTheme() {
        for (theme in CameraBrandTheme.entries) {
            assertTrue("modelBadge ${theme.raw}", theme.modelBadge.isNotBlank())
            assertTrue("shortModel ${theme.raw}", theme.shortModel.isNotBlank())
            assertTrue("plateSubtitle ${theme.raw}", theme.plateSubtitle.isNotBlank())
        }
        assertEquals("LEICA M6", CameraBrandTheme.LEICA.modelBadge)
        assertEquals("CANON AE-1", CameraBrandTheme.CANON.modelBadge)
        assertEquals("NIKON FM2", CameraBrandTheme.NIKON.modelBadge)
        assertEquals("HASSELBLAD 500C/M", CameraBrandTheme.HASSELBLAD.modelBadge)
        assertEquals("CONTAX T2", CameraBrandTheme.CONTAX.modelBadge)
        assertEquals("POLAROID SX-70", CameraBrandTheme.POLAROID.modelBadge)
        assertEquals("FUJI X100", CameraBrandTheme.FUJI_X100.modelBadge)
        assertEquals("KODAK GOLD 200", CameraBrandTheme.KODAK.modelBadge)
        assertEquals("CCD 2004", CameraBrandTheme.RETRO_CCD.modelBadge)
        assertEquals("M6", CameraBrandTheme.LEICA.shortModel)
        assertEquals("AE-1", CameraBrandTheme.CANON.shortModel)
        assertEquals("FM2", CameraBrandTheme.NIKON.shortModel)
        assertEquals("SX-70", CameraBrandTheme.POLAROID.shortModel)

        assertEquals(BodySkin.BLACK_LEATHER, CameraBrandTheme.LEICA.bodySkin)
        assertEquals(BodySkin.SILVER_CHROME, CameraBrandTheme.CANON.bodySkin)
        assertEquals(BodySkin.CHAMPAGNE_TITANIUM, CameraBrandTheme.CONTAX.bodySkin)
        assertEquals(BodySkin.BROWN_LEATHER, CameraBrandTheme.POLAROID.bodySkin)
        assertEquals(BodySkin.GUNMETAL_TITANIUM, CameraBrandTheme.NIKON.bodySkin)
        assertEquals(BrandStripe.CANON_RED, CameraBrandTheme.CANON.stripeStyle)
        assertEquals(BrandStripe.NIKON_YELLOW, CameraBrandTheme.NIKON.stripeStyle)
        assertEquals(BrandStripe.POLAROID_RAINBOW, CameraBrandTheme.POLAROID.stripeStyle)
        assertEquals(ShutterStyle.POLAROID_RED, CameraBrandTheme.POLAROID.shutterStyle)
        assertEquals(ShutterStyle.CANON_RED_RING, CameraBrandTheme.CANON.shutterStyle)
        assertEquals(FinderGuide.CANON_AE_SCALE, CameraBrandTheme.CANON.finderGuide)
        assertEquals(FinderGuide.NIKON_SPLIT_METER, CameraBrandTheme.NIKON.finderGuide)
        assertEquals(FinderGuide.LEICA_RANGEFINDER, CameraBrandTheme.LEICA.finderGuide)
        assertEquals(FinderGuide.HASSELBLAD_WAIST_LEVEL, CameraBrandTheme.HASSELBLAD.finderGuide)

        assertTrue(CameraBrandTheme.LEICA.bodySkin.usesLeatherTexture)
        assertTrue(CameraBrandTheme.POLAROID.bodySkin.usesLeatherTexture)
        assertTrue(CameraBrandTheme.CANON.bodySkin.usesBrushedMetal)
        assertTrue(CameraBrandTheme.CONTAX.bodySkin.usesBrushedMetal)
        assertFalse(CameraBrandTheme.LEICA.bodySkin.usesBrushedMetal)
        assertTrue(CameraBrandTheme.CANON.isLightPlate)
        assertTrue(CameraBrandTheme.CONTAX.isLightPlate)
        assertFalse(CameraBrandTheme.LEICA.isLightPlate)
        assertEquals(10, CameraBrandTheme.entries.map { it.modelBadge }.distinct().size)
        assertEquals(9, CameraBrandTheme.entries.map { it.finderGuide }.distinct().size)

        // 상판/바디 토큰이 모든 테마에서 서로 다른 스킨 조합을 가진다
        assertEquals(9, CameraBrandTheme.entries.map { it.stripeStyle }.distinct().size)
        assertEquals(10, CameraBrandTheme.entries.map { it.bodySkin to it.stripeStyle }.distinct().size)

        // 바디 모드 → 모델 다이얼 / 브랜드 스킨 매핑
        assertEquals("CANON AE-1", BodyMode.CANON.dialTitle)
        assertEquals("NIKON FM2", BodyMode.NIKON.dialTitle)
        assertEquals("LEICA M6", BodyMode.LEICA.dialTitle)
        assertEquals("HB 500C/M", BodyMode.HASSELBLAD.dialTitle)
        assertEquals(CameraBrandTheme.POLAROID, BodyMode.POLAROID.brandTheme)
        assertEquals(ShutterStyle.POLAROID_RED, BodyMode.POLAROID.brandTheme.shutterStyle)
        val canonSettings = RetroSettings().apply { setBodyMode(BodyMode.CANON) }
        assertEquals("CANON AE-1", canonSettings.brandTheme.modelBadge)
        assertEquals(BodySkin.SILVER_CHROME, canonSettings.brandTheme.bodySkin)
    }

    // MARK: - Film Roll Store

    @Test
    fun filmRollStoreSaveReloadFavoriteFilterAndDelete() {
        val dir = Files.createTempDirectory("filmroll_test").toFile()
        try {
            val store = FilmRollStore(dir)
            assertTrue(store.items.isEmpty())
            val metadata = FilmRollMetadata.make(RetroSettings(bodyMode = BodyMode.CCD))
            assertEquals(FilmLook.CCD2004.raw, metadata.lookID)
            assertEquals(24, metadata.focalLengthMM)

            val first = store.addPhoto(byteArrayOf(1, 2, 3), byteArrayOf(4, 5), metadata, createdAtMillis = 1000L)
            val second = store.addPhoto(byteArrayOf(6, 7, 8), null, metadata, createdAtMillis = 2000L)
            assertEquals(2, store.items.size)
            assertEquals(second.id, store.items.first().id) // latest first
            assertEquals("24mm · F2.8 · CCD 2004", first.specCaption)
            assertTrue(store.thumbnailFile(first).exists())
            assertTrue(store.mediaFile(first).exists())

            val reopened = FilmRollStore(dir)
            assertEquals(2, reopened.items.size)
            assertEquals(second.id, reopened.items.first().id)

            assertFalse(reopened.toggleFavorite(first.id)!!.isFavorite.not())
            assertTrue(reopened.filtered(true).size == 1)
            assertEquals(first.id, reopened.filtered(true).first().id)
            assertEquals(2, reopened.filtered(false).size)

            val videoFile = File(dir, "raw.mp4").apply { writeBytes(byteArrayOf(9, 9)) }
            val video = reopened.addVideo(videoFile, byteArrayOf(1), metadata.copy(lookName = "영상"), 12.5, 3000L)
            assertEquals(video.id, reopened.items.first().id)
            assertEquals(12.5, video.durationSeconds!!, 1e-9)
            assertTrue(File(reopened.videosDirectory, video.fileName).exists())

            assertTrue(reopened.delete(first.id))
            assertFalse(reopened.delete("missing"))
            assertFalse(File(reopened.photosDirectory, first.fileName).exists())
            assertFalse(reopened.thumbnailFile(first).exists())
            assertEquals(2, FilmRollStore(dir).items.size)
        } finally {
            dir.deleteRecursively()
        }
    }

    // MARK: - Shutter sounds

    @Test
    fun shutterSoundWAVHeaderProfilesAndDialClick() {
        assertEquals(5, ShutterSoundCatalog.shutterProfiles.size)
        assertEquals("tchak", ShutterSoundCatalog.profile(CameraBrandTheme.LEICA).displayName)
        assertEquals("ka-chak", ShutterSoundCatalog.profile(CameraBrandTheme.CANON).displayName)
        assertEquals("ka-chak", ShutterSoundCatalog.profile(FilmLook.KODAK_GOLD200).displayName)
        assertEquals("klunk", ShutterSoundCatalog.profile(CameraBrandTheme.HASSELBLAD).displayName)
        assertEquals("chik-whir", ShutterSoundCatalog.profile(CameraBrandTheme.POLAROID).displayName)
        assertEquals("click", ShutterSoundCatalog.profile(CameraBrandTheme.RETRO_CCD).displayName)
        assertTrue(ShutterSoundCatalog.instantMotor.hasMotor)
        assertFalse(ShutterSoundCatalog.clothShutter.hasMotor)
        assertEquals(3, ShutterSoundCatalog.mediumFormatLeaf.impactCount)

        for (profile in ShutterSoundCatalog.shutterProfiles + ShutterSoundCatalog.dialClick) {
            val wav = ShutterSoundSynthesizer.wavData(profile)
            val info = ShutterSoundSynthesizer.inspect(wav)
            assertNotNull("WAV header for ${profile.displayName}", info)
            assertEquals(1, info!!.audioFormat)
            assertEquals(44100, info.sampleRate)
            assertEquals(1, info.channels)
            assertEquals(16, info.bitsPerSample)
            val expectedSamples = kotlin.math.round(profile.durationSeconds * 44100).toInt()
            assertEquals(expectedSamples, info.sampleCount)
            assertEquals(wav.size, 44 + info.dataByteCount)
            assertEquals(44, ShutterSoundSynthesizer.headerByteCount)
            val samples = ShutterSoundSynthesizer.samples(wav)
            assertEquals(info.sampleCount, samples.size)
            val peak = ShutterSoundSynthesizer.peakAmplitude(wav)
            assertTrue("not silent ${profile.displayName}", peak > 1000)
            assertTrue("no clipping ${profile.displayName}", peak <= 30147)
            assertTrue(ShutterSoundSynthesizer.rmsAmplitude(wav) > 0)
            // Deterministic synthesis
            assertTrue(wav.contentEquals(ShutterSoundSynthesizer.wavData(profile)))
        }
        val tick = ShutterSoundSynthesizer.wavData(ShutterSoundCatalog.dialClick)
        assertTrue(ShutterSoundSynthesizer.inspect(tick)!!.durationSeconds in 0.02..0.05)
        val wav = ShutterSoundSynthesizer.wavData(ShutterSoundCatalog.clothShutter)
        assertEquals("RIFF", String(wav, 0, 4, Charsets.US_ASCII))
        assertEquals("WAVE", String(wav, 8, 4, Charsets.US_ASCII))
        assertEquals("data", String(wav, 36, 4, Charsets.US_ASCII))
        assertNull(ShutterSoundSynthesizer.inspect(ByteArray(10)))
    }

    // MARK: - Time / Place stamp (new option)

    @Test
    fun stampFormatterBuildsTimeAndPlaceWithIndependentToggles() {
        val date = fixedDate(2026, 12, 18, 22, 35)
        assertEquals("2026.12.18 22:35", StampFormatter.dateTimeText(date, kst))
        // 둘 다 ON + 장소 → "2026.12.18 22:35 · 부산 광안리"
        assertEquals(
            "2026.12.18 22:35 · 부산 광안리",
            StampFormatter.line(date, kst, "부산 광안리", includeTime = true, includeLocation = true)
        )
        // 시간만 ON
        assertEquals(
            "2026.12.18 22:35",
            StampFormatter.line(date, kst, "부산 광안리", includeTime = true, includeLocation = false)
        )
        // 장소만 ON
        assertEquals(
            "부산 광안리",
            StampFormatter.line(date, kst, "부산 광안리", includeTime = false, includeLocation = true)
        )
        // 둘 다 OFF → 빈 문자열
        assertEquals("", StampFormatter.line(date, kst, "부산 광안리", includeTime = false, includeLocation = false))
        // 장소 미확보 시: 시간만 ON이면 시간만, 장소만 ON이면 빈 문자열
        assertEquals("2026.12.18 22:35", StampFormatter.line(date, kst, null, includeTime = true, includeLocation = true))
        assertEquals("", StampFormatter.line(date, kst, "   ", includeTime = false, includeLocation = true))
        // 장소명 정리
        assertEquals("이천시 신둔면", StampFormatter.normalizePlace("  대한민국   이천시  신둔면 "))
        assertNull(StampFormatter.normalizePlace("   "))
        assertEquals(
            "2026.12.18 · 이천시 신둔면",
            StampFormatter.combinedWithExistingDate("2026.12.18", date, kst, "이천시 신둔면", includeTime = false, includeLocation = true)
        )
    }

    @Test
    fun stampTogglesApplyToSettingsMetadataAndFrames() {
        val date = fixedDate(2026, 12, 18, 22, 35)
        // 기본값: 시간/장소 각인 모두 ON
        val s = RetroSettings(locationLabel = "이천시 신둔면")
        assertTrue(s.timeStampEnabled)
        assertTrue(s.locationStampEnabled)
        assertEquals("2026.12.18 22:35 · 이천시 신둔면", s.stampLine(date, kst))
        // Q 메뉴에서 시간만 끔
        s.timeStampEnabled = false
        assertEquals("이천시 신둔면", s.stampLine(date, kst))
        // 장소도 끔 → 각인 생략
        s.locationStampEnabled = false
        assertEquals("", s.stampLine(date, kst))
        // 다시 시간만 켬
        s.timeStampEnabled = true
        assertEquals("2026.12.18 22:35", s.stampLine(date, kst))

        // Leica 메타데이터에 각인 문구가 반영된다
        val meta = s.leicaMetadata(date, kst)
        assertEquals("LEICA LUX · 24mm f/1.48", meta.signature)
        // (L1: zoom 24mm, aperture f/1.48)
        val withStamp = LeicaFrameMetadataFactory.make(LeicaFocalLength.MM35, s.leicaPreset, date, kst, stampLine = "2026.12.18 22:35 · 부산 광안리")
        assertEquals("2026.12.18 22:35 · 부산 광안리", withStamp.stampLine)

        // Leica 프레임: 각인 줄이 있으면 하단 여백이 늘고 stampRect가 여백 안에 들어간다
        val plainLayout = LeicaFrameLayout.make(3000, 2000, hasStamp = false)
        val stampLayout = LeicaFrameLayout.make(3000, 2000, hasStamp = true)
        assertTrue(stampLayout.footerHeight > plainLayout.footerHeight)
        assertEquals(3000, stampLayout.outputWidth)
        assertTrue(stampLayout.hasStamp)
        val stampRect = stampLayout.stampRect!!
        assertTrue(stampRect.y >= 2000 && stampRect.maxY <= stampLayout.outputHeight)
        assertTrue(stampRect.x == stampLayout.secondaryRect.x)
        assertTrue(stampRect.y >= stampLayout.secondaryRect.maxY)
        assertTrue(stampLayout.stampFontSize > 0)

        // 갤러리 인화 프레임
        val galleryPlain = GalleryPrintLayout.make(3000, 2000, GalleryPrintFrameStyle.WHITE, hasCaption = false, hasStamp = false)
        val galleryStamp = GalleryPrintLayout.make(3000, 2000, GalleryPrintFrameStyle.WHITE, hasCaption = false, hasStamp = true)
        assertTrue(galleryStamp.footerHeight > galleryPlain.footerHeight)
        assertTrue(galleryStamp.stampRect!!.maxY <= galleryStamp.outputHeight)
        val gMeta = GalleryPrintMetadata.make(
            exif = PhotoEXIFMetadata(captureDate = date, locationName = "부산 광안리"),
            look = FilmLook.LEICA_STD,
            date = date,
            calendar = kst,
            stampLine = "2026.12.18 22:35 · 부산 광안리"
        )
        assertEquals("2026.12.18 22:35 · 부산 광안리", gMeta.stampLine)

        // 폴라로이드 프레임
        val polPlain = PolaroidFrameLayout.make(2000, 2000, hasStamp = false)
        val polStamp = PolaroidFrameLayout.make(2000, 2000, hasStamp = true)
        assertTrue(polStamp.bottomBorder > polPlain.bottomBorder)
        assertTrue(polStamp.stampRect!!.maxY <= polStamp.outputHeight)
        val pMeta = PolaroidFrameMetadata.make(date = date, calendar = kst, stampLine = "2026.12.18 22:35 · 부산 광안리")
        assertEquals("2026.12.18 22:35 · 부산 광안리", pMeta.stampLine)

        // 4컷 포토부스
        val boothPlain = PhotoBoothLayout.make(PhotoBoothLayoutMode.GRID_2X2, PhotoBoothFrameStyle.WHITE, 1080, 1350, hasCaption = false, hasStamp = false)
        val boothStamp = PhotoBoothLayout.make(PhotoBoothLayoutMode.GRID_2X2, PhotoBoothFrameStyle.WHITE, 1080, 1350, hasCaption = false, hasStamp = true)
        assertTrue(boothStamp.footerHeight > boothPlain.footerHeight)
        assertTrue(boothStamp.stampRect!!.maxY <= boothStamp.outputHeight)
        assertTrue(boothStamp.stampRect!!.y >= boothStamp.dateRect.maxY)
        val bMeta = PhotoBoothMetadata.make(date = date, look = FilmLook.LEICA_STD, calendar = kst, stampLine = "2026.12.18 22:35 · 부산 광안리")
        assertEquals("2026.12.18 22:35 · 부산 광안리", bMeta.stampLine)
    }

    // helpers
    private fun PixelRect.overlaps(other: PixelRect): Boolean =
        x < other.maxX && other.x < maxX && y < other.maxY && other.y < maxY

    private fun PixelRect.isNotEmptyRect(): Boolean = width > 0 && height > 0
}
