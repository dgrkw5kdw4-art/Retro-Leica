import Foundation
import XCTest
@testable import RetroLeicaCam

final class RetroLeicaCamTests: XCTestCase {

    // MARK: - Helpers

    private func makeCalendar(identifier: String = "Asia/Seoul") -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: identifier) ?? TimeZone(secondsFromGMT: 9 * 3600)!
        calendar.locale = Locale(identifier: "ko_KR")
        return calendar
    }

    private func makeDate(
        year: Int,
        month: Int,
        day: Int,
        hour: Int = 21,
        minute: Int = 3,
        calendar: Calendar
    ) -> Date {
        let components = DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)
        return calendar.date(from: components)!
    }

    // MARK: - Exposure Dial

    func testExposureDialStopsClampingSnappingAndLabels() {
        XCTAssertEqual(ExposureDial.stops.count, 13)
        XCTAssertEqual(ExposureDial.stops.first!, -2.0, accuracy: 0.0001)
        XCTAssertEqual(ExposureDial.stops.last!, 2.0, accuracy: 0.0001)
        XCTAssertEqual(ExposureDial.stops[6], 0.0, accuracy: 0.0001)
        XCTAssertEqual(ExposureDial.stops[1], -1.67, accuracy: 0.0001)
        XCTAssertEqual(ExposureDial.stops[11], 1.67, accuracy: 0.0001)

        XCTAssertEqual(ExposureDial.clamped(-9), -2.0, accuracy: 0.0001)
        XCTAssertEqual(ExposureDial.clamped(9), 2.0, accuracy: 0.0001)
        XCTAssertEqual(ExposureDial.snapped(0.1), 0.0, accuracy: 0.0001)
        XCTAssertEqual(ExposureDial.snapped(1.2), 1.33, accuracy: 0.0001)
        XCTAssertEqual(ExposureDial.snapped(-0.32), -0.33, accuracy: 0.0001)
        XCTAssertEqual(ExposureDial.snapped(-2.4), -2.0, accuracy: 0.0001)

        XCTAssertEqual(ExposureDial.gain(for: 0), 1.0, accuracy: 0.0001)
        XCTAssertEqual(ExposureDial.gain(for: 1), 2.0, accuracy: 0.0001)
        XCTAssertEqual(ExposureDial.gain(for: -2), 0.25, accuracy: 0.0001)
        XCTAssertEqual(ExposureDial.gain(for: 9), 4.0, accuracy: 0.0001)

        XCTAssertEqual(ExposureDial.label(for: 0.0), "EV 0.0")
        XCTAssertEqual(ExposureDial.label(for: 0.33), "EV +0.3")
        XCTAssertEqual(ExposureDial.label(for: -1.0), "EV -1.0")
        XCTAssertEqual(ExposureDial.label(for: 2.0), "EV +2.0")
        XCTAssertEqual(ExposureDial.label(for: 99), "EV +2.0")

        XCTAssertEqual(ExposureDial.normalizedPosition(for: -2.0), 0.0, accuracy: 0.0001)
        XCTAssertEqual(ExposureDial.normalizedPosition(for: 0.0), 0.5, accuracy: 0.0001)
        XCTAssertEqual(ExposureDial.normalizedPosition(for: 2.0), 1.0, accuracy: 0.0001)

        XCTAssertEqual(ExposureDial.ev(forNormalizedPosition: 0.0), -2.0, accuracy: 0.0001)
        XCTAssertEqual(ExposureDial.ev(forNormalizedPosition: 0.5), 0.0, accuracy: 0.0001)
        XCTAssertEqual(ExposureDial.ev(forNormalizedPosition: 1.0), 2.0, accuracy: 0.0001)
        XCTAssertEqual(ExposureDial.ev(forNormalizedPosition: 2.0), 2.0, accuracy: 0.0001)
        XCTAssertEqual(ExposureDial.ev(forNormalizedPosition: -1.0), -2.0, accuracy: 0.0001)

        XCTAssertEqual(ExposureDial.step(from: 0.0, by: 1), 0.33, accuracy: 0.0001)
        XCTAssertEqual(ExposureDial.step(from: 0.0, by: -1), -0.33, accuracy: 0.0001)
        XCTAssertEqual(ExposureDial.step(from: 2.0, by: 1), 2.0, accuracy: 0.0001)
        XCTAssertEqual(ExposureDial.step(from: -2.0, by: -1), -2.0, accuracy: 0.0001)
    }

    // MARK: - Leica Presets

    func testLeicaStandardPresetKeepsNeutralGrayBalanced() {
        let params = RetroPresets.leica(.std)
        XCTAssertEqual(params.id, "LEICA-STD")
        XCTAssertFalse(params.isMonochrome)
        XCTAssertFalse(params.matrix.isGrayscale)

        let mid = params.applyPixel(r: 0.5, g: 0.5, b: 0.5)
        XCTAssertEqual(mid.r, 0.5, accuracy: 0.06)
        XCTAssertEqual(mid.g, 0.5, accuracy: 0.06)
        XCTAssertEqual(mid.b, 0.5, accuracy: 0.06)
        XCTAssertLessThan(abs(mid.r - mid.g), 0.03)
        XCTAssertLessThan(abs(mid.b - mid.g), 0.03)

        let black = params.applyPixel(r: 0, g: 0, b: 0)
        XCTAssertLessThan(black.r, 0.02)
        XCTAssertLessThan(black.g, 0.02)
        XCTAssertLessThan(black.b, 0.02)

        let white = params.applyPixel(r: 1, g: 1, b: 1)
        XCTAssertGreaterThan(white.r, 0.95)
        XCTAssertGreaterThan(white.g, 0.95)
        XCTAssertGreaterThan(white.b, 0.95)
    }

    func testLeicaVividIncreasesSaturationOverStandard() {
        let std = RetroPresets.leica(.std)
        let viv = RetroPresets.leica(.viv)
        XCTAssertEqual(viv.id, "LEICA-VIV")
        XCTAssertGreaterThan(viv.saturation, std.saturation)
        XCTAssertGreaterThan(viv.contrast, std.contrast)

        let stdRed = std.applyPixel(r: 0.8, g: 0.2, b: 0.2)
        let vivRed = viv.applyPixel(r: 0.8, g: 0.2, b: 0.2)
        XCTAssertGreaterThan(vivRed.r, stdRed.r)
        XCTAssertLessThan(vivRed.g, stdRed.g)
        XCTAssertLessThan(vivRed.b, stdRed.b)
        XCTAssertGreaterThan(vivRed.r - vivRed.g, stdRed.r - stdRed.g)

        let stdGreen = std.applyPixel(r: 0.2, g: 0.8, b: 0.2)
        let vivGreen = viv.applyPixel(r: 0.2, g: 0.8, b: 0.2)
        XCTAssertGreaterThan(vivGreen.g, stdGreen.g)
        XCTAssertLessThan(vivGreen.r, stdGreen.r)

        let stdBlue = std.applyPixel(r: 0.2, g: 0.2, b: 0.8)
        let vivBlue = viv.applyPixel(r: 0.2, g: 0.2, b: 0.8)
        XCTAssertGreaterThan(vivBlue.b, stdBlue.b)
    }

    func testLeicaClassicFilmDeepensShadowsAndLowersSaturation() {
        let std = RetroPresets.leica(.std)
        let chr = RetroPresets.leica(.chr)
        XCTAssertEqual(chr.id, "LEICA-CHR")
        XCTAssertLessThan(chr.saturation, std.saturation)
        XCTAssertGreaterThan(chr.contrast, std.contrast)
        XCTAssertGreaterThan(chr.shadowTintStrength, 0)
        XCTAssertGreaterThan(chr.highlightTintStrength, 0)

        let stdDark = std.applyPixel(r: 0.1, g: 0.1, b: 0.1)
        let chrDark = chr.applyPixel(r: 0.1, g: 0.1, b: 0.1)
        XCTAssertLessThan(chrDark.r, stdDark.r)

        let stdColor = std.applyPixel(r: 0.75, g: 0.35, b: 0.30)
        let chrColor = chr.applyPixel(r: 0.75, g: 0.35, b: 0.30)
        let stdRange = max(stdColor.r, stdColor.g, stdColor.b) - min(stdColor.r, stdColor.g, stdColor.b)
        let chrRange = max(chrColor.r, chrColor.g, chrColor.b) - min(chrColor.r, chrColor.g, chrColor.b)
        XCTAssertLessThan(chrRange, stdRange)
    }

    func testLeicaMonoIsGrayscaleAndHighContrast() {
        let mono = RetroPresets.leica(.mono)
        XCTAssertEqual(mono.id, "LEICA-MONO")
        XCTAssertTrue(mono.isMonochrome)
        XCTAssertTrue(mono.matrix.isGrayscale)

        let samples: [(Double, Double, Double)] = [
            (0.2, 0.5, 0.8),
            (0.9, 0.1, 0.3),
            (0.05, 0.05, 0.05),
            (0.95, 0.95, 0.95),
            (0.33, 0.66, 0.12)
        ]
        for sample in samples {
            let out = mono.applyPixel(r: sample.0, g: sample.1, b: sample.2)
            XCTAssertEqual(out.r, out.g, accuracy: 1e-9)
            XCTAssertEqual(out.g, out.b, accuracy: 1e-9)
            XCTAssertEqual(out.r, out.b, accuracy: 1e-9)
        }

        let mid = mono.applyPixel(r: 0.5, g: 0.5, b: 0.5)
        XCTAssertEqual(mid.r, 0.5, accuracy: 0.03)

        let dark = mono.applyPixel(r: 0.15, g: 0.15, b: 0.15)
        XCTAssertLessThan(dark.r, 0.15)

        let bright = mono.applyPixel(r: 0.8, g: 0.8, b: 0.8)
        XCTAssertGreaterThan(bright.r, 0.8)
    }

    // MARK: - CCD Presets

    func testCCD2004HasCyanGreenShadowsAndWarmHighlights() {
        let params = RetroPresets.ccd(.ccd2004, grainStrength: 0.55, vignetteStrength: 0.45)
        XCTAssertEqual(params.id, "CCD-ccd2004")
        XCTAssertFalse(params.isMonochrome)

        let dark = params.applyPixel(r: 0.2, g: 0.2, b: 0.2)
        XCTAssertGreaterThan(dark.g, dark.r)
        XCTAssertGreaterThan(dark.b, dark.r)
        XCTAssertGreaterThan(dark.g - dark.r, 0.02)
        // CCD 2004는 바랜 필름처럼 암부가 살짝 들려 있다
        XCTAssertGreaterThan(dark.r, 0.2)

        let bright = params.applyPixel(r: 0.85, g: 0.85, b: 0.85)
        XCTAssertGreaterThan(bright.r, bright.b)
        XCTAssertGreaterThan(bright.r - bright.b, 0.02)

        XCTAssertGreaterThan(params.bloomIntensity, 0)
        XCTAssertGreaterThan(params.halationIntensity, 0)
        XCTAssertEqual(params.vignetteIntensity, 0.45, accuracy: 0.0001)
        XCTAssertEqual(params.grainStrength, 0.55, accuracy: 0.0001)
    }

    func testSoftGlowHasStrongerBloomAndLiftedHighlights() {
        let base = RetroPresets.ccd(.ccd2004, grainStrength: 0.55, vignetteStrength: 0.45)
        let glow = RetroPresets.ccd(.softGlow, grainStrength: 0.55, vignetteStrength: 0.45)
        XCTAssertEqual(glow.id, "CCD-softGlow")
        XCTAssertGreaterThan(glow.bloomIntensity, base.bloomIntensity)
        XCTAssertGreaterThan(glow.bloomRadiusPercent, base.bloomRadiusPercent)
        XCTAssertGreaterThan(glow.halationIntensity, base.halationIntensity)
        XCTAssertGreaterThan(glow.bloomIntensity, 0.7)
        XCTAssertGreaterThan(glow.brightnessOffset, 0)
        XCTAssertLessThan(glow.contrast, 1.0)

        let glowBright = glow.applyPixel(r: 0.8, g: 0.8, b: 0.8)
        let baseBright = base.applyPixel(r: 0.8, g: 0.8, b: 0.8)
        XCTAssertGreaterThan(glowBright.r, 0.8)
        XCTAssertGreaterThan(glowBright.r, baseBright.r)

        XCTAssertEqual(glow.vignetteIntensity, 0.45 * 0.85, accuracy: 0.0001)
        XCTAssertEqual(glow.grainStrength, 0.55 * 0.80, accuracy: 0.0001)
    }

    func testCoolPresetShiftsToneBlue() {
        let cool = RetroPresets.ccd(.cool, grainStrength: 0.55, vignetteStrength: 0.45)
        let std = RetroPresets.leica(.std)
        XCTAssertEqual(cool.id, "CCD-cool")
        XCTAssertGreaterThan(cool.highlightTint.b, 0)

        let mid = cool.applyPixel(r: 0.5, g: 0.5, b: 0.5)
        XCTAssertGreaterThan(mid.b, mid.r)
        XCTAssertGreaterThan(mid.b - mid.r, 0.05)

        let coolBlue = cool.applyPixel(r: 0.3, g: 0.3, b: 0.5)
        let stdBlue = std.applyPixel(r: 0.3, g: 0.3, b: 0.5)
        XCTAssertGreaterThan(coolBlue.b, stdBlue.b)
        XCTAssertGreaterThan(coolBlue.b - coolBlue.r, stdBlue.b - stdBlue.r)

        XCTAssertEqual(cool.vignetteIntensity, 0.45 * 0.90, accuracy: 0.0001)
        XCTAssertEqual(cool.grainStrength, 0.55 * 0.90, accuracy: 0.0001)
    }

    func testCCDGrainAndVignetteStrengthAreClamped() {
        let maxed = RetroPresets.ccd(.ccd2004, grainStrength: 3.0, vignetteStrength: 2.0)
        XCTAssertEqual(maxed.grainStrength, 1.0, accuracy: 0.0001)
        XCTAssertEqual(maxed.vignetteIntensity, 1.0, accuracy: 0.0001)

        let zeroed = RetroPresets.ccd(.ccd2004, grainStrength: -1.0, vignetteStrength: -2.0)
        XCTAssertEqual(zeroed.grainStrength, 0.0, accuracy: 0.0001)
        XCTAssertEqual(zeroed.vignetteIntensity, 0.0, accuracy: 0.0001)
    }

    // MARK: - Exposure Compensation

    func testExposureCompensationBrightensAndDarkensPixels() {
        let base = RetroPresets.leica(.std, exposureEV: 0.0)
        let plus = RetroPresets.leica(.std, exposureEV: 1.0)
        let minus = RetroPresets.leica(.std, exposureEV: -1.0)

        let basePixel = base.applyPixel(r: 0.3, g: 0.3, b: 0.3)
        let plusPixel = plus.applyPixel(r: 0.3, g: 0.3, b: 0.3)
        let minusPixel = minus.applyPixel(r: 0.3, g: 0.3, b: 0.3)
        XCTAssertGreaterThan(plusPixel.r, basePixel.r)
        XCTAssertGreaterThan(plusPixel.g, basePixel.g)
        XCTAssertGreaterThan(plusPixel.b, basePixel.b)
        XCTAssertLessThan(minusPixel.r, basePixel.r)
        XCTAssertLessThan(minusPixel.g, basePixel.g)

        let lowBase = base.applyPixel(r: 0.05, g: 0.05, b: 0.05)
        let lowPlus = plus.applyPixel(r: 0.05, g: 0.05, b: 0.05)
        XCTAssertGreaterThan(lowPlus.r, lowBase.r * 1.5)

        XCTAssertEqual(RetroPresets.leica(.std, exposureEV: 99).exposureEV, 2.0, accuracy: 0.0001)
        XCTAssertEqual(RetroPresets.ccd(.cool, grainStrength: 0.5, vignetteStrength: 0.5, exposureEV: -99).exposureEV, -2.0, accuracy: 0.0001)
    }

    // MARK: - Aspect Ratio & Crop

    func testCropLandscapeImageForAllRatios() {
        let full = CropCalculator.centeredCropRect(imageWidth: 4032, imageHeight: 3024, aspect: .r4x3)
        XCTAssertEqual(full, PixelRect(x: 0, y: 0, width: 4032, height: 3024))

        let threeTwo = CropCalculator.centeredCropRect(imageWidth: 4032, imageHeight: 3024, aspect: .r3x2)
        XCTAssertEqual(threeTwo, PixelRect(x: 0, y: 168, width: 4032, height: 2688))
        XCTAssertEqual(Double(threeTwo.width) / Double(threeTwo.height), 1.5, accuracy: 0.001)
        XCTAssertEqual(threeTwo.y * 2 + threeTwo.height, 3024)

        let square = CropCalculator.centeredCropRect(imageWidth: 4032, imageHeight: 3024, aspect: .r1x1)
        XCTAssertEqual(square, PixelRect(x: 504, y: 0, width: 3024, height: 3024))
        XCTAssertEqual(square.x * 2 + square.width, 4032)

        let wide = CropCalculator.centeredCropRect(imageWidth: 4032, imageHeight: 3024, aspect: .r16x9)
        XCTAssertEqual(wide, PixelRect(x: 0, y: 378, width: 4032, height: 2268))
        XCTAssertEqual(Double(wide.width) / Double(wide.height), 16.0 / 9.0, accuracy: 0.01)
    }

    func testCropPortraitImageForAllRatios() {
        let full = CropCalculator.centeredCropRect(imageWidth: 3024, imageHeight: 4032, aspect: .r4x3)
        XCTAssertEqual(full, PixelRect(x: 0, y: 0, width: 3024, height: 4032))
        XCTAssertEqual(Double(full.width) / Double(full.height), 0.75, accuracy: 0.001)

        let threeTwo = CropCalculator.centeredCropRect(imageWidth: 3024, imageHeight: 4032, aspect: .r3x2)
        XCTAssertEqual(threeTwo, PixelRect(x: 168, y: 0, width: 2688, height: 4032))
        XCTAssertEqual(Double(threeTwo.width) / Double(threeTwo.height), 2.0 / 3.0, accuracy: 0.001)
        XCTAssertEqual(threeTwo.x * 2 + threeTwo.width, 3024)

        let square = CropCalculator.centeredCropRect(imageWidth: 3024, imageHeight: 4032, aspect: .r1x1)
        XCTAssertEqual(square, PixelRect(x: 0, y: 504, width: 3024, height: 3024))
        XCTAssertEqual(square.y * 2 + square.height, 4032)

        let wide = CropCalculator.centeredCropRect(imageWidth: 3024, imageHeight: 4032, aspect: .r16x9)
        XCTAssertEqual(wide, PixelRect(x: 378, y: 0, width: 2268, height: 4032))
        XCTAssertEqual(Double(wide.width) / Double(wide.height), 9.0 / 16.0, accuracy: 0.01)

        // 0 크기 이미지 방어
        let zero = CropCalculator.centeredCropRect(imageWidth: 0, imageHeight: 0, aspect: .r4x3)
        XCTAssertEqual(zero, PixelRect(x: 0, y: 0, width: 0, height: 0))
    }

    func testBodyModeDefaultsAndSwitchingResetsAspect() {
        XCTAssertEqual(BodyMode.leica.displayTitle, "LEICA M")
        XCTAssertEqual(BodyMode.ccd.displayTitle, "CCD 2004")
        XCTAssertEqual(BodyMode.leica.defaultAspectRatio, .r3x2)
        XCTAssertEqual(BodyMode.ccd.defaultAspectRatio, .r4x3)

        var settings = RetroSettings()
        XCTAssertEqual(settings.bodyMode, .leica)
        XCTAssertEqual(settings.aspectRatio, .r3x2)

        settings.aspectRatio = .r1x1
        settings.setBodyMode(.ccd)
        XCTAssertEqual(settings.bodyMode, .ccd)
        XCTAssertEqual(settings.aspectRatio, .r4x3)

        settings.aspectRatio = .r16x9
        settings.setBodyMode(.leica)
        XCTAssertEqual(settings.aspectRatio, .r3x2)

        XCTAssertEqual(AspectRatio.r3x2.displayAspect(isLandscape: true), 1.5, accuracy: 0.0001)
        XCTAssertEqual(AspectRatio.r3x2.displayAspect(isLandscape: false), 2.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(AspectRatio.r4x3.portraitWidthToHeight, 0.75, accuracy: 0.0001)
        XCTAssertEqual(AspectRatio.r16x9.portraitWidthToHeight, 0.5625, accuracy: 0.0001)
        XCTAssertEqual(AspectRatio.r1x1.displayAspect(isLandscape: true), 1.0, accuracy: 0.0001)
    }

    // MARK: - Landscape / Rotation

    func testInterfaceOrientationRotationMapping() {
        XCTAssertEqual(InterfaceOrientation.portrait.videoRotationAngle, 90)
        XCTAssertEqual(InterfaceOrientation.landscapeLeft.videoRotationAngle, 0)
        XCTAssertEqual(InterfaceOrientation.landscapeRight.videoRotationAngle, 180)

        XCTAssertEqual(InterfaceOrientation.portrait.captureVideoOrientationRawValue, 1)
        XCTAssertEqual(InterfaceOrientation.landscapeLeft.captureVideoOrientationRawValue, 4)
        XCTAssertEqual(InterfaceOrientation.landscapeRight.captureVideoOrientationRawValue, 3)

        XCTAssertFalse(InterfaceOrientation.portrait.isLandscape)
        XCTAssertTrue(InterfaceOrientation.landscapeLeft.isLandscape)
        XCTAssertTrue(InterfaceOrientation.landscapeRight.isLandscape)

        // iOS 16 rawValue ↔ iOS 17 각도 매핑이 서로 같은 방향을 가리켜야 한다.
        let all = InterfaceOrientation.allCases
        XCTAssertEqual(Set(all.map { $0.videoRotationAngle }).count, 3)
        XCTAssertEqual(Set(all.map { $0.captureVideoOrientationRawValue }).count, 3)
    }

    func testTapToFocusCoordinateMapping() {
        let center = NormalizedPoint(x: 0.5, y: 0.5)
        for orientation in InterfaceOrientation.allCases {
            for position in CameraPosition.allCases {
                let mapped = FocusPointMapper.devicePoint(fromViewPoint: center, orientation: orientation, position: position)
                XCTAssertEqual(mapped.x, 0.5, accuracy: 1e-9)
                XCTAssertEqual(mapped.y, 0.5, accuracy: 1e-9)
            }
        }

        let portraitBack = FocusPointMapper.devicePoint(
            fromViewPoint: NormalizedPoint(x: 0.25, y: 0.75),
            orientation: .portrait,
            position: .back
        )
        XCTAssertEqual(portraitBack.x, 0.75, accuracy: 1e-9)
        XCTAssertEqual(portraitBack.y, 0.75, accuracy: 1e-9)

        let portraitFront = FocusPointMapper.devicePoint(
            fromViewPoint: NormalizedPoint(x: 0.25, y: 0.75),
            orientation: .portrait,
            position: .front
        )
        XCTAssertEqual(portraitFront.x, 0.75, accuracy: 1e-9)
        XCTAssertEqual(portraitFront.y, 0.25, accuracy: 1e-9)

        let landscapeLeft = FocusPointMapper.devicePoint(
            fromViewPoint: NormalizedPoint(x: 0.25, y: 0.75),
            orientation: .landscapeLeft,
            position: .back
        )
        XCTAssertEqual(landscapeLeft.x, 0.25, accuracy: 1e-9)
        XCTAssertEqual(landscapeLeft.y, 0.75, accuracy: 1e-9)

        let landscapeRight = FocusPointMapper.devicePoint(
            fromViewPoint: NormalizedPoint(x: 0.25, y: 0.75),
            orientation: .landscapeRight,
            position: .back
        )
        XCTAssertEqual(landscapeRight.x, 0.75, accuracy: 1e-9)
        XCTAssertEqual(landscapeRight.y, 0.25, accuracy: 1e-9)

        let frontLandscapeRight = FocusPointMapper.devicePoint(
            fromViewPoint: NormalizedPoint(x: 0.25, y: 0.75),
            orientation: .landscapeRight,
            position: .front
        )
        XCTAssertEqual(frontLandscapeRight.x, 0.25, accuracy: 1e-9)
        XCTAssertEqual(frontLandscapeRight.y, 0.25, accuracy: 1e-9)

        let clamped = FocusPointMapper.devicePoint(
            fromViewPoint: NormalizedPoint(x: -3.0, y: 4.0),
            orientation: .portrait,
            position: .back
        )
        XCTAssertTrue(clamped.x >= 0 && clamped.x <= 1)
        XCTAssertTrue(clamped.y >= 0 && clamped.y <= 1)
    }

    func testLevelMathPortraitAndLandscape() {
        let rad = { (degrees: Double) in degrees * Double.pi / 180.0 }

        XCTAssertEqual(LevelMath.tiltDegrees(rawRollRadians: 0, isLandscape: false), 0, accuracy: 0.0001)
        XCTAssertEqual(LevelMath.tiltDegrees(rawRollRadians: rad(5), isLandscape: false), 5, accuracy: 0.0001)
        XCTAssertEqual(LevelMath.tiltDegrees(rawRollRadians: rad(-7), isLandscape: false), -7, accuracy: 0.0001)

        XCTAssertEqual(LevelMath.tiltDegrees(rawRollRadians: rad(90), isLandscape: true), 0, accuracy: 0.0001)
        XCTAssertEqual(LevelMath.tiltDegrees(rawRollRadians: rad(-90), isLandscape: true), 0, accuracy: 0.0001)
        XCTAssertEqual(LevelMath.tiltDegrees(rawRollRadians: rad(86), isLandscape: true), -4, accuracy: 0.0001)
        XCTAssertEqual(LevelMath.tiltDegrees(rawRollRadians: rad(94), isLandscape: true), 4, accuracy: 0.0001)
        XCTAssertEqual(LevelMath.tiltDegrees(rawRollRadians: rad(-94), isLandscape: true), -4, accuracy: 0.0001)

        XCTAssertTrue(LevelMath.isLevel(tiltDegrees: 0.4))
        XCTAssertFalse(LevelMath.isLevel(tiltDegrees: 1.5))
        XCTAssertEqual(LevelMath.normalizedIndicator(tiltDegrees: 0), 0, accuracy: 0.0001)
        XCTAssertEqual(LevelMath.normalizedIndicator(tiltDegrees: 40), 1, accuracy: 0.0001)
        XCTAssertEqual(LevelMath.normalizedIndicator(tiltDegrees: -40), -1, accuracy: 0.0001)
        XCTAssertEqual(LevelMath.normalizedIndicator(tiltDegrees: 12.5), 0.5, accuracy: 0.0001)
    }

    // MARK: - Leica Focal Length & Frame Metadata

    func testFocalLengthDataAndFrameLineInsets() {
        XCTAssertEqual(LeicaFocalLength.mm28.aperture, "f/2.0")
        XCTAssertEqual(LeicaFocalLength.mm28.apertureLCDText, "F2.0")
        XCTAssertEqual(LeicaFocalLength.mm35.aperture, "f/1.4")
        XCTAssertEqual(LeicaFocalLength.mm35.apertureLCDText, "F1.4")
        XCTAssertEqual(LeicaFocalLength.mm50.apertureLCDText, "F2.0")
        XCTAssertEqual(LeicaFocalLength.mm35.lensName, "SUMMILUX 35 f/1.4 ASPH.")
        XCTAssertTrue(LeicaFocalLength.mm28.lensName.contains("SUMMICRON 28"))
        XCTAssertTrue(LeicaFocalLength.mm50.lensName.contains("APO-SUMMICRON 50"))

        XCTAssertLessThan(LeicaFocalLength.mm28.frameLineInsetFraction, LeicaFocalLength.mm35.frameLineInsetFraction)
        XCTAssertLessThan(LeicaFocalLength.mm35.frameLineInsetFraction, LeicaFocalLength.mm50.frameLineInsetFraction)
        for focal in LeicaFocalLength.allCases {
            XCTAssertGreaterThan(focal.frameLineInsetFraction, 0.01)
            XCTAssertLessThan(focal.frameLineInsetFraction, 0.3)
        }

        XCTAssertEqual(LeicaFocalLength.mm28.next, .mm35)
        XCTAssertEqual(LeicaFocalLength.mm35.next, .mm50)
        XCTAssertEqual(LeicaFocalLength.mm50.next, .mm28)
    }

    func testLeicaFrameMetadataForFixedDate() {
        let calendar = makeCalendar()
        let date = makeDate(year: 2026, month: 12, day: 18, hour: 21, minute: 3, calendar: calendar)

        // 기본(1x 광학 줌 · 24mm Fusion Main · 물리 조리개 AUTO) → f/1.48
        let settings = RetroSettings()
        let metadata = settings.leicaMetadata(for: date, calendar: calendar)
        XCTAssertEqual(metadata.cameraLabel, "LEICA LUX")
        XCTAssertEqual(metadata.focalLengthMM, 24)
        XCTAssertEqual(metadata.aperture, "f/1.48")
        XCTAssertEqual(metadata.signature, "LEICA LUX · 24mm f/1.48")
        XCTAssertEqual(metadata.lensName, "FUSION MAIN 24 f/1.48")
        XCTAssertEqual(metadata.secondaryLine, "FUSION MAIN 24 f/1.48")
        XCTAssertEqual(metadata.presetCode, "STD")
        XCTAssertEqual(metadata.dateText, "2026.12.18")
        XCTAssertEqual(metadata.timeText, "21:03")
        XCTAssertEqual(metadata.focalLabel, "24mm")
        XCTAssertEqual(metadata.rightBottomText, "24mm · STD")

        // 광학 줌에 따른 실제 초점거리 자동 반영 (0.5x 13mm ~ 8x 200mm)
        var wide = settings
        wide.zoomLevel = .x05
        wide.leicaPreset = .chr
        let wideMeta = wide.leicaMetadata(for: date, calendar: calendar)
        XCTAssertEqual(wideMeta.focalLengthMM, 13)
        XCTAssertEqual(wideMeta.signature, "LEICA LUX · 13mm f/2.2")
        XCTAssertEqual(wideMeta.rightBottomText, "13mm · CHR")
        XCTAssertEqual(wideMeta.presetCode, "CHR")

        var twoX = settings
        twoX.zoomLevel = .x2
        XCTAssertEqual(twoX.leicaMetadata(for: date, calendar: calendar).signature, "LEICA LUX · 48mm f/1.48")

        var tele = settings
        tele.zoomLevel = .x4
        tele.leicaPreset = .mono
        let teleMeta = tele.leicaMetadata(for: date, calendar: calendar)
        XCTAssertEqual(teleMeta.focalLengthMM, 100)
        XCTAssertEqual(teleMeta.signature, "LEICA LUX · 100mm f/2.8")
        XCTAssertEqual(teleMeta.lensName, "TELEPHOTO 100 f/2.8")
        XCTAssertEqual(teleMeta.rightBottomText, "100mm · MONO")

        var superTele = settings
        superTele.zoomLevel = .x8
        let superTeleMeta = superTele.leicaMetadata(for: date, calendar: calendar)
        XCTAssertEqual(superTeleMeta.focalLengthMM, 200)
        XCTAssertEqual(superTeleMeta.signature, "LEICA LUX · 200mm f/2.8")
        XCTAssertEqual(superTeleMeta.rightBottomText, "200mm · STD")

        // 물리/소프트웨어 조리개 선택도 워터마크에 반영된다 (물리 조리개 우선).
        var physical = settings
        physical.physicalAperture = .f280
        XCTAssertEqual(physical.leicaMetadata(for: date, calendar: calendar).signature, "LEICA LUX · 24mm f/2.8")
        physical.apertureBlur = .f14
        XCTAssertEqual(physical.leicaMetadata(for: date, calendar: calendar).signature, "LEICA LUX · 24mm f/2.8")
        physical.physicalAperture = .auto
        XCTAssertEqual(physical.leicaMetadata(for: date, calendar: calendar).signature, "LEICA LUX · 24mm f/1.4")
    }

    func testLeicaFrameLayoutOutputSizeAndRects() {
        let layout = LeicaFrameLayout.make(photoWidth: 3024, photoHeight: 4032)
        XCTAssertEqual(layout.footerHeight, 348)
        XCTAssertEqual(layout.outputWidth, 3024)
        XCTAssertEqual(layout.outputHeight, 4380)
        XCTAssertEqual(layout.horizontalPadding, 127)
        XCTAssertEqual(layout.footerBackgroundHex, 0xF4F1EA)

        let allRects: [PixelRect] = [
            layout.redDotRect,
            layout.signatureRect,
            layout.secondaryRect,
            layout.dateRect,
            layout.presetRect
        ]
        for rect in allRects {
            XCTAssertGreaterThan(rect.width, 0)
            XCTAssertGreaterThan(rect.height, 0)
            XCTAssertGreaterThanOrEqual(rect.x, 0)
            XCTAssertGreaterThanOrEqual(rect.y, layout.photoHeight)
            XCTAssertLessThanOrEqual(rect.maxX, layout.outputWidth)
            XCTAssertLessThanOrEqual(rect.maxY, layout.outputHeight)
        }

        // 날짜 / 프리셋은 우측 패딩에 맞춰 오른쪽 정렬
        XCTAssertEqual(layout.dateRect.maxX, layout.outputWidth - layout.horizontalPadding)
        XCTAssertEqual(layout.presetRect.maxX, layout.outputWidth - layout.horizontalPadding)

        // 좌측 시그니처 블록과 우측 날짜 블록이 겹치지 않음
        XCTAssertLessThan(layout.signatureRect.maxX, layout.dateRect.x)
        XCTAssertLessThan(layout.secondaryRect.maxX, layout.presetRect.x)
        XCTAssertLessThan(layout.signatureRect.maxY, layout.secondaryRect.y)
        XCTAssertLessThan(layout.dateRect.maxY, layout.presetRect.y)

        // 레드닷은 하단 여백 안에 있는 원
        XCTAssertEqual(layout.redDotRect.width, layout.redDotRect.height)
        XCTAssertGreaterThanOrEqual(layout.redDotRect.y, layout.photoHeight)
        XCTAssertLessThanOrEqual(layout.redDotRect.maxY, layout.outputHeight)
        XCTAssertLessThanOrEqual(layout.redDotRect.height, layout.footerHeight)
        XCTAssertEqual(layout.redDotRect.x, layout.horizontalPadding)

        XCTAssertGreaterThan(layout.signatureFontSize, layout.secondaryFontSize)
        XCTAssertGreaterThan(layout.signatureFontSize, 0)
        XCTAssertGreaterThan(layout.dateFontSize, layout.presetFontSize)
        XCTAssertGreaterThan(layout.presetFontSize, 0)
    }

    func testLeicaFrameLayoutSmallImageAndFooterOverride() {
        let small = LeicaFrameLayout.make(photoWidth: 640, photoHeight: 480)
        XCTAssertGreaterThanOrEqual(small.footerHeight, 48)
        XCTAssertEqual(small.outputWidth, 640)
        XCTAssertEqual(small.outputHeight, 480 + small.footerHeight)
        XCTAssertLessThanOrEqual(small.signatureRect.maxX, 640)
        XCTAssertLessThanOrEqual(small.secondaryRect.maxY, small.outputHeight)
        XCTAssertLessThanOrEqual(small.presetRect.maxY, small.outputHeight)
        XCTAssertGreaterThan(small.signatureRect.width, 0)
        XCTAssertGreaterThan(small.secondaryRect.width, 0)

        let override = LeicaFrameLayout.make(photoWidth: 1000, photoHeight: 1000, footerHeight: 80)
        XCTAssertEqual(override.footerHeight, 80)
        XCTAssertEqual(override.outputHeight, 1080)
        XCTAssertLessThanOrEqual(override.dateRect.maxY, override.outputHeight)
    }

    // MARK: - CCD Date Stamp

    func testCCDDateStampTextFormatting() {
        let calendar = makeCalendar()
        let date2026 = makeDate(year: 2026, month: 12, day: 18, calendar: calendar)
        XCTAssertEqual(DateStampFormatter.dateStampText(for: date2026, calendar: calendar, yearStyle: .current), "'26 12 18")
        XCTAssertEqual(DateStampFormatter.dateStampText(for: date2026, calendar: calendar, yearStyle: .retro2004), "'04 12 18")

        let date2004 = makeDate(year: 2004, month: 12, day: 18, calendar: calendar)
        XCTAssertEqual(DateStampFormatter.dateStampText(for: date2004, calendar: calendar, yearStyle: .current), "'04 12 18")

        let dateJanuary = makeDate(year: 2026, month: 1, day: 5, calendar: calendar)
        XCTAssertEqual(DateStampFormatter.dateStampText(for: dateJanuary, calendar: calendar, yearStyle: .current), "'26 01 05")

        XCTAssertEqual(DateStampFormatter.yearBadgeTitle(for: date2026, calendar: calendar), "'26")

        var settings = RetroSettings()
        settings.setBodyMode(.ccd)
        XCTAssertEqual(settings.ccdDateStampText(for: date2026, calendar: calendar), "'26 12 18")
        settings.ccdDateStampYearStyle = .retro2004
        XCTAssertEqual(settings.ccdDateStampText(for: date2026, calendar: calendar), "'04 12 18")

        // 다른 시간대에서도 지정한 캘린더 기준 날짜를 사용
        let utc = makeCalendar(identifier: "UTC")
        let lateNightKST = makeDate(year: 2026, month: 12, day: 18, hour: 23, minute: 30, calendar: calendar)
        XCTAssertEqual(DateStampFormatter.dateStampText(for: lateNightKST, calendar: calendar, yearStyle: .current), "'26 12 18")
        XCTAssertEqual(DateStampFormatter.dateStampText(for: lateNightKST, calendar: utc, yearStyle: .current), "'26 12 18")
    }

    func testLedDotMatrixGlyphsColumnsAndDots() {
        let stamp = "'26 12 18"
        XCTAssertEqual(LedDotMatrix.columns(for: stamp), 53)
        XCTAssertEqual(LedDotMatrix.glyphWidth, 5)
        XCTAssertEqual(LedDotMatrix.glyphHeight, 7)
        XCTAssertEqual(LedDotMatrix.glyphSpacing, 1)
        XCTAssertEqual(LedDotMatrix.columns(for: "0"), 5)
        XCTAssertEqual(LedDotMatrix.columns(for: ""), 0)

        for character in "0123456789" {
            let rows = LedDotMatrix.pattern(for: character)
            XCTAssertEqual(rows.count, 7, "digit \(character) rows")
            for row in rows {
                XCTAssertEqual(row.count, 5, "digit \(character) row width")
                XCTAssertTrue(row.allSatisfy { $0 == "0" || $0 == "1" })
            }
            let dotCount = rows.joined().filter { $0 == "1" }.count
            XCTAssertGreaterThanOrEqual(dotCount, 10)
            XCTAssertLessThanOrEqual(dotCount, 25)
        }

        XCTAssertEqual(LedDotMatrix.dots(for: "0").count, 19)
        XCTAssertTrue(LedDotMatrix.dots(for: " ").isEmpty)
        XCTAssertFalse(LedDotMatrix.dots(for: "'").isEmpty)
        XCTAssertEqual(LedDotMatrix.pattern(for: "?"), LedDotMatrix.pattern(for: " "))

        let dots = LedDotMatrix.dots(for: stamp)
        XCTAssertFalse(dots.isEmpty)
        XCTAssertTrue(dots.allSatisfy { $0.column >= 0 && $0.column < 53 && $0.row >= 0 && $0.row < 7 })
        XCTAssertEqual(Set(dots).count, dots.count)

        let expected = stamp.reduce(0) { sum, character in
            sum + LedDotMatrix.pattern(for: character).joined().filter { $0 == "1" }.count
        }
        XCTAssertEqual(dots.count, expected)

        // 공백 문자는 도트를 하나도 만들지 않는다
        let withoutSpaces = LedDotMatrix.dots(for: "'261218").count
        XCTAssertEqual(dots.count, withoutSpaces)
    }

    func testDateStampLayoutBottomRightAndWithinBounds() {
        let text = "'26 12 18"
        let layout = DateStampLayout.make(imageWidth: 3024, imageHeight: 4032, text: text)
        XCTAssertEqual(layout.columns, 53)
        XCTAssertEqual(layout.rows, 7)
        XCTAssertEqual(layout.pitch, 18)
        XCTAssertEqual(layout.dotSize, 13)
        XCTAssertLessThan(layout.dotSize, layout.pitch)
        XCTAssertEqual(layout.trailingMargin, 106)
        XCTAssertEqual(layout.bottomMargin, 141)

        let grid = layout.gridRect
        XCTAssertEqual(grid.maxX, 3024 - 106)
        XCTAssertEqual(grid.maxY, 4032 - 141)
        XCTAssertGreaterThan(grid.x, 0)
        XCTAssertGreaterThan(grid.y, 0)
        XCTAssertGreaterThanOrEqual(grid.x, 0)
        XCTAssertLessThanOrEqual(grid.maxY, 4032)

        // 스탬프 폭은 이미지 폭의 약 32%
        let widthRatio = Double(grid.width) / 3024.0
        XCTAssertEqual(widthRatio, 0.32, accuracy: 0.02)

        let dots = LedDotMatrix.dots(for: text)
        for dot in dots {
            let rect = layout.rect(for: dot)
            XCTAssertGreaterThanOrEqual(rect.x, grid.x)
            XCTAssertGreaterThanOrEqual(rect.y, grid.y)
            XCTAssertLessThanOrEqual(rect.maxX, grid.maxX + layout.pitch)
            XCTAssertLessThanOrEqual(rect.maxY, grid.maxY + layout.pitch)
            XCTAssertEqual(rect.width, layout.dotSize)
            XCTAssertLessThanOrEqual(rect.maxX, 3024)
            XCTAssertLessThanOrEqual(rect.maxY, 4032)
        }

        let ink = layout.inkRect
        XCTAssertLessThanOrEqual(ink.maxX, grid.maxX)
        XCTAssertLessThanOrEqual(ink.maxY, grid.maxY)

        // 2004 스타일도 같은 레이아웃 크기
        let retro = DateStampLayout.make(imageWidth: 3024, imageHeight: 4032, text: "'04 12 18")
        XCTAssertEqual(retro.gridRect, layout.gridRect)

        // 작은 이미지에서도 최소 크기 보장 + 경계 이탈 없음
        let small = DateStampLayout.make(imageWidth: 320, imageHeight: 240, text: text)
        XCTAssertGreaterThan(small.pitch, 0)
        XCTAssertGreaterThan(small.dotSize, 0)
        XCTAssertGreaterThanOrEqual(small.originX, 0)
        XCTAssertGreaterThanOrEqual(small.originY, 0)
        XCTAssertLessThanOrEqual(small.gridRect.maxX, 320)
        XCTAssertLessThanOrEqual(small.gridRect.maxY, 240)
    }

    // MARK: - Settings & Presets

    func testFilterParametersIdentityHashableAndResolution() {
        var settings = RetroSettings()
        XCTAssertEqual(settings.activePresetTitle, "STD")
        XCTAssertEqual(settings.activeFilterID, "LEICA-STD")
        XCTAssertEqual(settings.resolvedFilterParameters().id, "LEICA-STD")

        settings.leicaPreset = .mono
        XCTAssertEqual(settings.resolvedFilterParameters().id, "LEICA-MONO")
        XCTAssertTrue(settings.resolvedFilterParameters().isMonochrome)

        settings.setBodyMode(.ccd)
        XCTAssertEqual(settings.activePresetTitle, "CCD 2004")
        XCTAssertEqual(settings.activeFilterID, "CCD-ccd2004")
        XCTAssertEqual(settings.resolvedFilterParameters().id, "CCD-ccd2004")

        settings.ccdPreset = .softGlow
        XCTAssertEqual(settings.resolvedFilterParameters().id, "CCD-softGlow")
        settings.ccdPreset = .cool
        XCTAssertEqual(settings.resolvedFilterParameters().id, "CCD-cool")

        let a = RetroPresets.leica(.chr, exposureEV: 0.33)
        let b = RetroPresets.leica(.chr, exposureEV: 0.33)
        let c = RetroPresets.leica(.chr, exposureEV: 0.67)
        XCTAssertEqual(a, b)
        XCTAssertEqual(a.hashValue, b.hashValue)
        XCTAssertNotEqual(a, c)
        XCTAssertEqual(Set([a, b, c]).count, 2)

        let grainA = RetroPresets.ccd(.ccd2004, grainStrength: 0.5, vignetteStrength: 0.4)
        let grainB = RetroPresets.ccd(.ccd2004, grainStrength: 0.6, vignetteStrength: 0.4)
        XCTAssertNotEqual(grainA, grainB)
    }

    func testFlashTimerAndAspectCycles() {
        XCTAssertEqual(FlashMode.auto.next, .on)
        XCTAssertEqual(FlashMode.on.next, .off)
        XCTAssertEqual(FlashMode.off.next, .auto)
        XCTAssertEqual(FlashMode.auto.displayTitle, "자동")
        XCTAssertEqual(FlashMode.on.displayTitle, "켜기")
        XCTAssertEqual(FlashMode.off.displayTitle, "끄기")
        XCTAssertEqual(FlashMode.auto.lcdText, "AUTO")
        XCTAssertFalse(FlashMode.auto.symbolName.isEmpty)

        XCTAssertEqual(ShutterTimer.off.next, .three)
        XCTAssertEqual(ShutterTimer.three.next, .ten)
        XCTAssertEqual(ShutterTimer.ten.next, .off)
        XCTAssertEqual(ShutterTimer.off.seconds, 0)
        XCTAssertEqual(ShutterTimer.three.seconds, 3)
        XCTAssertEqual(ShutterTimer.ten.seconds, 10)
        XCTAssertEqual(ShutterTimer.off.displayTitle, "끔")
        XCTAssertEqual(ShutterTimer.three.displayTitle, "3초")
        XCTAssertEqual(ShutterTimer.ten.displayTitle, "10초")

        XCTAssertEqual(AspectRatio.r4x3.next, .r3x2)
        XCTAssertEqual(AspectRatio.r3x2.next, .r1x1)
        XCTAssertEqual(AspectRatio.r1x1.next, .r16x9)
        XCTAssertEqual(AspectRatio.r16x9.next, .r4x3)

        XCTAssertEqual(DateStampYearStyle.current.next, .retro2004)
        XCTAssertEqual(DateStampYearStyle.retro2004.next, .current)
    }

    func testFakeExposureMeterReadout() {
        var settings = RetroSettings()
        let leicaBase = FakeExposureMeter.readout(for: settings)
        XCTAssertEqual(leicaBase.bodyBadgeText, "LEICA M")
        XCTAssertEqual(leicaBase.shutterText, "1/125s")
        XCTAssertEqual(leicaBase.apertureText, "F1.4")
        XCTAssertEqual(leicaBase.isoText, "ISO 200")
        XCTAssertEqual(leicaBase.evText, "EV 0.0")
        XCTAssertEqual(leicaBase.ratioText, "3:2")
        XCTAssertEqual(leicaBase.filterText, "STD")

        settings.exposureEV = 1.0
        let plusOne = FakeExposureMeter.readout(for: settings)
        XCTAssertEqual(plusOne.shutterText, "1/30s")
        XCTAssertEqual(plusOne.evText, "EV +1.0")
        XCTAssertEqual(plusOne.isoText, "ISO 100")

        settings.exposureEV = -2.0
        XCTAssertEqual(FakeExposureMeter.readout(for: settings).shutterText, "1/2000s")

        settings.exposureEV = 2.0
        XCTAssertEqual(FakeExposureMeter.readout(for: settings).shutterText, "1/8s")

        settings.exposureEV = 5.0
        XCTAssertEqual(FakeExposureMeter.readout(for: settings).shutterText, "1/8s")
        XCTAssertEqual(FakeExposureMeter.readout(for: settings).evText, "EV +2.0")

        settings.exposureEV = 0.0
        settings.focalLength = .mm28
        XCTAssertEqual(FakeExposureMeter.readout(for: settings).apertureText, "F2.0")
        settings.focalLength = .mm50
        XCTAssertEqual(FakeExposureMeter.readout(for: settings).apertureText, "F2.0")

        settings.setBodyMode(.ccd)
        settings.ccdPreset = .softGlow
        let ccd = FakeExposureMeter.readout(for: settings)
        XCTAssertEqual(ccd.bodyBadgeText, "CCD 2004")
        XCTAssertEqual(ccd.apertureText, "F2.8")
        XCTAssertEqual(ccd.isoText, "ISO 100")
        XCTAssertEqual(ccd.ratioText, "4:3")
        XCTAssertEqual(ccd.filterText, "SOFT GLOW")
        XCTAssertEqual(ccd.shutterText, "1/125s")
    }

    func testSettingsSummaryTextAndOverlayToggleMapping() {
        var settings = RetroSettings()
        XCTAssertEqual(settings.summaryText(), "LEICA · STD · 24mm · 3:2 · EV 0.0")

        settings.leicaPreset = .mono
        settings.exposureEV = 0.33
        XCTAssertEqual(settings.summaryText(), "LEICA · MONO · 24mm · 3:2 · EV +0.3")

        settings.zoomLevel = .x4
        XCTAssertEqual(settings.summaryText(), "LEICA · MONO · 100mm · 3:2 · EV +0.3")
        settings.zoomLevel = .x1

        settings.setBodyMode(.ccd)
        XCTAssertEqual(settings.summaryText(), "CCD 2004 · CCD '04 · 4:3 · EV +0.3")

        settings.ccdPreset = .cool
        XCTAssertEqual(settings.summaryText(), "CCD 2004 · COOL · 4:3 · EV +0.3")

        // 공통 토글은 바디 모드에 따라 워터마크/날짜 스탬프로 각각 매핑된다.
        var toggleSettings = RetroSettings()
        XCTAssertTrue(toggleSettings.leicaWatermarkEnabled)
        XCTAssertTrue(toggleSettings.ccdDateStampEnabled)
        XCTAssertTrue(toggleSettings.overlayStampEnabled)
        toggleSettings.overlayStampEnabled = false
        XCTAssertFalse(toggleSettings.leicaWatermarkEnabled)
        XCTAssertTrue(toggleSettings.ccdDateStampEnabled)
        XCTAssertFalse(toggleSettings.overlayStampEnabled)

        toggleSettings.setBodyMode(.ccd)
        XCTAssertTrue(toggleSettings.overlayStampEnabled)
        toggleSettings.overlayStampEnabled = false
        XCTAssertFalse(toggleSettings.ccdDateStampEnabled)
        XCTAssertFalse(toggleSettings.leicaWatermarkEnabled)
    }

    // MARK: - Aperture Blur (Simulated Out-of-Focus)

    func testApertureBlurOptionsLabelsAndMonotonicBlurRadiusDecrease() {
        XCTAssertEqual(ApertureBlur.allCases, [.off, .f14, .f20, .f28, .f40, .f80])
        XCTAssertEqual(ApertureBlur.f14.lcdText, "F1.4")
        XCTAssertEqual(ApertureBlur.f20.lcdText, "F2.0")
        XCTAssertEqual(ApertureBlur.f28.lcdText, "F2.8")
        XCTAssertEqual(ApertureBlur.f40.lcdText, "F4.0")
        XCTAssertEqual(ApertureBlur.f80.lcdText, "F8.0")
        XCTAssertEqual(ApertureBlur.off.shortTitle, "OFF")
        XCTAssertEqual(ApertureBlur.f14.shortTitle, "F1.4")
        XCTAssertEqual(ApertureBlur.f14.apertureLabel, "f/1.4")
        XCTAssertEqual(ApertureBlur.f20.apertureLabel, "f/2.0")
        XCTAssertEqual(ApertureBlur.f40.apertureLabel, "f/4.0")
        XCTAssertEqual(ApertureBlur.f80.apertureLabel, "f/8.0")
        XCTAssertEqual(ApertureBlur.off.apertureLabel, "OFF")
        XCTAssertNil(ApertureBlur.off.fNumber)
        XCTAssertEqual(ApertureBlur.f14.fNumber!, 1.4, accuracy: 0.0001)
        XCTAssertEqual(ApertureBlur.f80.fNumber!, 8.0, accuracy: 0.0001)

        // OFF·F8.0은 블러 0, F1.4가 최대이며 F값이 커질수록 단조 감소한다.
        XCTAssertEqual(ApertureBlur.off.blurStrength, 0.0, accuracy: 0.0001)
        XCTAssertEqual(ApertureBlur.f80.blurStrength, 0.0, accuracy: 0.0001)
        XCTAssertEqual(ApertureBlur.f14.blurStrength, 1.0, accuracy: 0.0001)
        XCTAssertGreaterThan(ApertureBlur.f14.blurStrength, ApertureBlur.f20.blurStrength)
        XCTAssertGreaterThan(ApertureBlur.f20.blurStrength, ApertureBlur.f28.blurStrength)
        XCTAssertGreaterThan(ApertureBlur.f28.blurStrength, ApertureBlur.f40.blurStrength)
        XCTAssertGreaterThan(ApertureBlur.f40.blurStrength, ApertureBlur.f80.blurStrength)

        // 픽셀 반경: 짧은 변 3000px 기준 F1.4 = 72px, F8.0/OFF = 0, 단조 감소
        let minSide: CGFloat = 3000
        XCTAssertEqual(ApertureBlur.f14.blurRadius(forMinSide: minSide), 72.0, accuracy: 0.001)
        XCTAssertEqual(ApertureBlur.f80.blurRadius(forMinSide: minSide), 0.0, accuracy: 0.0001)
        XCTAssertEqual(ApertureBlur.off.blurRadius(forMinSide: minSide), 0.0, accuracy: 0.0001)
        let radii = [ApertureBlur.f14, .f20, .f28, .f40].map { $0.blurRadius(forMinSide: minSide) }
        for index in 0..<(radii.count - 1) {
            XCTAssertGreaterThan(radii[index], radii[index + 1])
        }
        XCTAssertGreaterThan(radii.last!, 0)
        XCTAssertEqual(ApertureBlur.f14.blurRadius(forMinSide: 0), 0.0, accuracy: 0.0001)

        // 별칭 및 순환
        let alias: SimulatedAperture = .f20
        XCTAssertEqual(alias, ApertureBlur.f20)
        XCTAssertEqual(ApertureBlur.off.next, .f14)
        XCTAssertEqual(ApertureBlur.f14.next, .f20)
        XCTAssertEqual(ApertureBlur.f80.next, .off)
        for blur in ApertureBlur.allCases {
            XCTAssertFalse(blur.displayTitle.isEmpty)
        }
    }

    func testApertureBlurShowsOnTopLCDReadoutInRealTime() {
        var settings = RetroSettings()
        // OFF(원본)일 때는 기존처럼 초점거리 기반 조리개 표기
        XCTAssertEqual(settings.apertureBlur, .off)
        XCTAssertEqual(FakeExposureMeter.readout(for: settings).apertureText, "F1.4")

        // 소프트웨어 보케는 상단 LCD에 SIM 접두사로 표기된다.
        settings.apertureBlur = .f20
        XCTAssertEqual(FakeExposureMeter.readout(for: settings).apertureText, "SIM F2.0")
        settings.apertureBlur = .f28
        XCTAssertEqual(FakeExposureMeter.readout(for: settings).apertureText, "SIM F2.8")
        settings.apertureBlur = .f40
        XCTAssertEqual(FakeExposureMeter.readout(for: settings).apertureText, "SIM F4.0")
        settings.apertureBlur = .f80
        XCTAssertEqual(FakeExposureMeter.readout(for: settings).apertureText, "SIM F8.0")

        // CCD 모드에서도 선택한 F값이 그대로 표기된다.
        settings.setBodyMode(.ccd)
        settings.apertureBlur = .f14
        XCTAssertEqual(FakeExposureMeter.readout(for: settings).apertureText, "SIM F1.4")

        // OFF로 되돌리면 다시 초점거리 기반(CCD는 F2.8) 표기
        settings.apertureBlur = .off
        XCTAssertEqual(FakeExposureMeter.readout(for: settings).apertureText, "F2.8")
    }

    // MARK: - Beginner Pro Guide (Scene Presets & Cheat Sheet)

    func testProGuideScenesProvideFiveValidRecommendations() {
        XCTAssertEqual(ProGuideScene.allCases.count, 5)
        XCTAssertEqual(ProGuideScene.allCases.map { $0.chipTitle }, ["인물", "거리", "풍경", "카페", "야경"])
        XCTAssertEqual(ProGuideScene.allCases.map { $0.rawValue }, ["portrait", "street", "landscape", "foodCafe", "night"])

        // 장면별 아웃포커싱 F값 연동: 인물 F1.4 · 거리 F4.0 · 풍경 F8.0 · 카페 F2.0 · 야경 F1.4
        XCTAssertEqual(ProGuideScene.portrait.suggestedAperture, .f14)
        XCTAssertEqual(ProGuideScene.street.suggestedAperture, .f40)
        XCTAssertEqual(ProGuideScene.landscape.suggestedAperture, .f80)
        XCTAssertEqual(ProGuideScene.foodCafe.suggestedAperture, .f20)
        XCTAssertEqual(ProGuideScene.night.suggestedAperture, .f14)
        XCTAssertEqual(ProGuideScene.portrait.suggestedApertureLabel, "f/1.4")
        XCTAssertEqual(ProGuideScene.street.suggestedApertureLabel, "f/4.0")
        XCTAssertEqual(ProGuideScene.landscape.suggestedApertureLabel, "f/8.0")
        XCTAssertEqual(ProGuideScene.foodCafe.suggestedApertureLabel, "f/2.0")
        XCTAssertEqual(ProGuideScene.night.suggestedApertureLabel, "f/1.4")
        XCTAssertEqual(ProGuideScene.portrait.suggestedApertureLCDText, "F1.4")
        XCTAssertEqual(ProGuideScene.street.suggestedApertureLCDText, "F4.0")

        let allowedFocal: [LeicaFocalLength] = [.mm28, .mm35, .mm50]
        for scene in ProGuideScene.allCases {
            XCTAssertTrue(allowedFocal.contains(scene.recommendedFocalLength), "\(scene)")
            XCTAssertGreaterThanOrEqual(scene.recommendedEV, ExposureDial.minimumEV)
            XCTAssertLessThanOrEqual(scene.recommendedEV, ExposureDial.maximumEV)
            XCTAssertEqual(ExposureDial.snapped(scene.recommendedEV), scene.recommendedEV, accuracy: 0.0001)
            XCTAssertFalse(scene.recommendedPresetTitle.isEmpty, "\(scene)")
            XCTAssertFalse(scene.compositionRuleTitle.isEmpty, "\(scene)")
            XCTAssertFalse(scene.tipText.isEmpty, "\(scene)")
            XCTAssertFalse(scene.apertureExplanation.isEmpty, "\(scene)")
            XCTAssertFalse(scene.displayTitle.isEmpty)
            XCTAssertFalse(scene.symbolName.isEmpty)
            XCTAssertTrue(scene.coachLine.contains(scene.compositionRuleTitle), "\(scene)")
            XCTAssertTrue(scene.coachLine.contains(scene.suggestedApertureLCDText), "\(scene)")
            XCTAssertTrue(scene.suggestedAperture.blurStrength > 0 || scene.suggestedAperture == .f80)
        }

        // 구도 가이드 종류와 장면별 대표 규칙
        XCTAssertEqual(ProGuideScene.portrait.overlayKind, .portraitEyeline)
        XCTAssertEqual(ProGuideScene.street.overlayKind, .streetDiagonal)
        XCTAssertEqual(ProGuideScene.landscape.overlayKind, .landscapeThirds)
        XCTAssertEqual(ProGuideScene.foodCafe.overlayKind, .foodCafeAngles)
        XCTAssertEqual(ProGuideScene.night.overlayKind, .nightVerticals)
        XCTAssertEqual(ProGuideScene.portrait.compositionRuleTitle, "상단 1/3 아이라인")
        XCTAssertEqual(ProGuideScene.street.compositionRuleTitle, "35mm 2/3 스냅 포인트")
        XCTAssertEqual(ProGuideScene.landscape.compositionRuleTitle, "삼분할 지평선")
        XCTAssertEqual(ProGuideScene.foodCafe.compositionRuleTitle, "45° 사광 / 탑뷰")
        XCTAssertEqual(ProGuideScene.night.compositionRuleTitle, "하이라이트 억제 -0.7 EV")
    }

    func testApplyingProGuideSceneSetsAllRecommendedSettings() {
        for scene in ProGuideScene.allCases {
            var settings = RetroSettings()
            // 장면 추천과 다른 상태에서 시작
            settings.setBodyMode(scene.recommendedBodyMode == .leica ? .ccd : .leica)
            settings.leicaPreset = .mono
            settings.ccdPreset = .cool
            settings.focalLength = scene.recommendedFocalLength == .mm28 ? .mm50 : .mm28
            settings.exposureEV = 1.33
            settings.apertureBlur = .off
            XCTAssertFalse(settings.matchesProGuideScene(scene))

            settings.applyProGuideScene(scene)

            XCTAssertEqual(settings.bodyMode, scene.recommendedBodyMode, "\(scene)")
            XCTAssertEqual(settings.aspectRatio, scene.recommendedBodyMode.defaultAspectRatio, "\(scene)")
            XCTAssertEqual(settings.focalLength, scene.recommendedFocalLength, "\(scene)")
            XCTAssertEqual(settings.exposureEV, ExposureDial.snapped(scene.recommendedEV), accuracy: 0.0001, "\(scene)")
            XCTAssertEqual(settings.apertureBlur, scene.suggestedAperture, "\(scene)")
            switch scene.recommendedBodyMode {
            case .leica:
                XCTAssertEqual(settings.leicaPreset, scene.recommendedLeicaPreset, "\(scene)")
            case .ccd:
                XCTAssertEqual(settings.ccdPreset, scene.recommendedCCDPreset, "\(scene)")
            case .canon, .nikon, .fuji, .kodak, .hasselblad, .contax, .polaroid:
                XCTFail("ProGuideScene은 LEICA/CCD 바디만 추천해야 합니다")
            }
            XCTAssertTrue(settings.matchesProGuideScene(scene), "\(scene)")

            // 상단 LCD F값도 추천 F값으로 즉시 표기된다 (소프트웨어 보케 → SIM 접두사).
            XCTAssertEqual(FakeExposureMeter.readout(for: settings).apertureText, "SIM " + scene.suggestedApertureLCDText, "\(scene)")

            // 선택한 아웃포커싱이 해석된 필터 파라미터와 연결된다.
            XCTAssertEqual(settings.resolvedFilterParameters().exposureEV, settings.exposureEV, accuracy: 0.0001)

            // F값을 수동으로 바꾸면 "적용됨" 상태가 해제된다.
            settings.apertureBlur = scene.suggestedAperture == .f14 ? .f80 : .f14
            XCTAssertFalse(settings.matchesProGuideScene(scene), "\(scene)")
        }

        // 대표 케이스 상세 확인
        var portrait = RetroSettings()
        portrait.applyProGuideScene(.portrait)
        XCTAssertEqual(portrait.bodyMode, .leica)
        XCTAssertEqual(portrait.leicaPreset, .std)
        XCTAssertEqual(portrait.focalLength, .mm50)
        XCTAssertEqual(portrait.aspectRatio, .r3x2)
        XCTAssertEqual(portrait.exposureEV, 0.0, accuracy: 0.0001)
        XCTAssertEqual(portrait.apertureBlur, .f14)
        XCTAssertEqual(portrait.activeFilterID, "LEICA-STD")

        var night = RetroSettings()
        night.applyProGuideScene(.night)
        XCTAssertEqual(night.bodyMode, .ccd)
        XCTAssertEqual(night.ccdPreset, .ccd2004)
        XCTAssertEqual(night.focalLength, .mm28)
        XCTAssertEqual(night.aspectRatio, .r4x3)
        XCTAssertEqual(night.exposureEV, -0.67, accuracy: 0.0001)
        XCTAssertEqual(ExposureDial.label(for: night.exposureEV), "EV -0.7")
        XCTAssertEqual(night.apertureBlur, .f14)

        var food = RetroSettings()
        food.applyProGuideScene(.foodCafe)
        XCTAssertEqual(food.bodyMode, .ccd)
        XCTAssertEqual(food.ccdPreset, .softGlow)
        XCTAssertEqual(food.exposureEV, 0.33, accuracy: 0.0001)
        XCTAssertEqual(food.apertureBlur, .f20)

        var street = RetroSettings()
        street.applyProGuideScene(.street)
        XCTAssertEqual(street.leicaPreset, .chr)
        XCTAssertEqual(street.focalLength, .mm35)
        XCTAssertEqual(street.apertureBlur, .f40)

        var landscape = RetroSettings()
        landscape.applyProGuideScene(.landscape)
        XCTAssertEqual(landscape.leicaPreset, .viv)
        XCTAssertEqual(landscape.focalLength, .mm28)
        XCTAssertEqual(landscape.apertureBlur, .f80)
        XCTAssertEqual(landscape.apertureBlur.blurRadius(forMinSide: 3000), 0.0, accuracy: 0.0001)
    }

    func testProGuideCheatSheetCoversApertureFocalLengthAndExposure() {
        XCTAssertEqual(ProCheatSheetCategory.allCases, [.aperture, .focalLength, .exposure])
        XCTAssertTrue(ProGuideCheatSheet.introNote.contains("고정"), "실제 조리개 고정 안내 포함")
        XCTAssertFalse(ProGuideCheatSheet.introNote.isEmpty)

        let items = ProGuideCheatSheet.items
        XCTAssertFalse(items.isEmpty)
        XCTAssertEqual(Set(items.map { $0.id }).count, items.count, "치트시트 id는 중복되지 않아야 함")

        for category in ProCheatSheetCategory.allCases {
            let categoryItems = ProGuideCheatSheet.items(for: category)
            XCTAssertFalse(categoryItems.isEmpty, "\(category)")
            XCTAssertTrue(categoryItems.allSatisfy { $0.category == category })
            XCTAssertFalse(category.title.isEmpty)
            XCTAssertFalse(category.symbolName.isEmpty)
            for item in categoryItems {
                XCTAssertFalse(item.value.isEmpty)
                XCTAssertFalse(item.title.isEmpty)
                XCTAssertFalse(item.explanation.isEmpty)
            }
        }

        let apertureValues = ProGuideCheatSheet.items(for: .aperture).map { $0.value }
        XCTAssertEqual(apertureValues, ["f/1.4", "f/2.0", "f/2.8", "f/4.0", "f/8.0"])
        let apertureValuesMatchOptions = ProGuideCheatSheet.items(for: .aperture).map { $0.value }
            == ApertureBlur.allCases.filter { $0 != .off }.map { $0.apertureLabel }
        XCTAssertTrue(apertureValuesMatchOptions)

        let focalValues = ProGuideCheatSheet.items(for: .focalLength).map { $0.value }
        XCTAssertEqual(focalValues, ["28mm", "35mm", "50mm"])
        XCTAssertEqual(focalValues, LeicaFocalLength.allCases.map { $0.label })

        let exposureValues = ProGuideCheatSheet.items(for: .exposure).map { $0.value }
        XCTAssertTrue(exposureValues.contains("-0.7 EV"))
        XCTAssertTrue(exposureValues.contains("0.0 EV"))
        XCTAssertTrue(exposureValues.contains("+0.3 EV"))
        XCTAssertTrue(exposureValues.contains("+0.7 EV"))
    }

    // MARK: - Torch (지속광 라이트)

    func testTorchSettingEffectiveModeAndFrontCameraSafety() {
        XCTAssertEqual(TorchSetting.allCases, [.off, .on])
        XCTAssertEqual(TorchSetting.off.displayTitle, "끄기")
        XCTAssertEqual(TorchSetting.on.displayTitle, "켜기")
        XCTAssertEqual(TorchSetting.off.lcdText, "OFF")
        XCTAssertEqual(TorchSetting.on.lcdText, "ON")
        XCTAssertEqual(TorchSetting.off.symbolName, "flashlight.off.fill")
        XCTAssertEqual(TorchSetting.on.symbolName, "flashlight.on.fill")
        XCTAssertEqual(TorchSetting.off.next, .on)
        XCTAssertEqual(TorchSetting.on.next, .off)

        var settings = RetroSettings()
        XCTAssertEqual(settings.torch, .off)
        XCTAssertEqual(settings.cameraPosition, .back)
        XCTAssertTrue(settings.torchAvailable)
        XCTAssertFalse(settings.isTorchActive)
        XCTAssertEqual(settings.effectiveTorchMode(hasTorch: true), .off)

        settings.torch = .on
        XCTAssertTrue(settings.torchAvailable)
        XCTAssertTrue(settings.isTorchActive)
        XCTAssertEqual(settings.effectiveTorchMode(hasTorch: true), .on)
        // 토치가 없는 기기에서는 안전하게 off
        XCTAssertEqual(settings.effectiveTorchMode(hasTorch: false), .off)

        // 전면 카메라로 전환하면 설정값이 ON이어도 실제 적용은 항상 off
        settings.cameraPosition = .front
        XCTAssertFalse(settings.torchAvailable)
        XCTAssertFalse(settings.isTorchActive)
        XCTAssertEqual(settings.effectiveTorchMode(hasTorch: true), .off)
        XCTAssertEqual(settings.effectiveTorchMode(hasTorch: false), .off)

        // 후면으로 돌아오면 유지된 ON 설정이 유효해진다.
        settings.cameraPosition = .back
        XCTAssertTrue(settings.isTorchActive)
        XCTAssertEqual(settings.effectiveTorchMode(hasTorch: true), .on)

        // 끄면 다시 off
        settings.torch = .off
        XCTAssertFalse(settings.isTorchActive)
        XCTAssertEqual(settings.effectiveTorchMode(hasTorch: true), .off)

        // 플래시 설정과 독립적이다(플래시 OFF여도 라이트 ON 가능).
        settings.flashMode = .off
        settings.torch = .on
        XCTAssertTrue(settings.isTorchActive)
        XCTAssertEqual(settings.effectiveTorchMode(hasTorch: true), .on)
    }

    // MARK: - iPhone 18 Pro Hardware (Variable Aperture · Optical Zoom · Manual Exposure · High-Res · Histogram)

    func testPhysicalApertureStopsLabelsAndBokehFallback() {
        XCTAssertEqual(PhysicalAperture.allCases, [.auto, .f148, .f180, .f280, .f400])
        XCTAssertEqual(PhysicalAperture.iPhone18ProStops, [.f148, .f180, .f280, .f400])
        XCTAssertNil(PhysicalAperture.auto.fNumber)
        XCTAssertTrue(PhysicalAperture.auto.isAuto)

        let expected: [(PhysicalAperture, Double, String)] = [
            (.f148, 1.48, "f/1.48"),
            (.f180, 1.8, "f/1.8"),
            (.f280, 2.8, "f/2.8"),
            (.f400, 4.0, "f/4.0")
        ]
        for (stop, f, label) in expected {
            XCTAssertEqual(stop.fNumber!, f, accuracy: 0.0001)
            XCTAssertEqual(stop.lcdText, label)
            XCTAssertEqual(stop.shortTitle, label)
            XCTAssertEqual(stop.apertureLabel, label)
            XCTAssertFalse(stop.displayTitle.isEmpty)
            XCTAssertFalse(stop.isAuto)
        }
        XCTAssertEqual(PhysicalAperture.auto.lcdText, "AUTO")
        XCTAssertTrue(PhysicalAperture.f148.displayTitle.contains("최대 개방"))

        // 소프트웨어 보케 폴백 매핑: f/1.48→F1.4, f/1.8→F2.0, f/2.8→F2.8, f/4.0→F4.0, AUTO→OFF
        XCTAssertEqual(PhysicalAperture.auto.suggestedBokehFallback, .off)
        XCTAssertEqual(PhysicalAperture.f148.suggestedBokehFallback, .f14)
        XCTAssertEqual(PhysicalAperture.f180.suggestedBokehFallback, .f20)
        XCTAssertEqual(PhysicalAperture.f280.suggestedBokehFallback, .f28)
        XCTAssertEqual(PhysicalAperture.f400.suggestedBokehFallback, .f40)

        // 순환
        XCTAssertEqual(PhysicalAperture.auto.next, .f148)
        XCTAssertEqual(PhysicalAperture.f148.next, .f180)
        XCTAssertEqual(PhysicalAperture.f400.next, .auto)

        // KVC 스톱 매칭
        XCTAssertEqual(PhysicalAperture.matching(fNumbers: [1.48, 1.8, 2.8, 4.0]), [.f148, .f180, .f280, .f400])
        XCTAssertEqual(PhysicalAperture.matching(fNumbers: [1.8]), [.f180])
        XCTAssertEqual(PhysicalAperture.matching(fNumbers: [9.0]), [])
    }

    func testPhysicalApertureLCDPriorityAndWatermarkAperture() {
        var settings = RetroSettings()
        XCTAssertEqual(settings.physicalAperture, .auto)
        XCTAssertEqual(settings.zoomLevel, .x1)
        XCTAssertEqual(FakeExposureMeter.readout(for: settings).apertureText, "F1.4")

        // 물리 조리개 선택 시 PHYS 표기
        settings.physicalAperture = .f148
        XCTAssertEqual(FakeExposureMeter.readout(for: settings).apertureText, "PHYS f/1.48")
        settings.physicalAperture = .f280
        XCTAssertEqual(FakeExposureMeter.readout(for: settings).apertureText, "PHYS f/2.8")

        // 물리 + 소프트웨어 보케 동시 선택 → 물리 우선 표기
        settings.physicalAperture = .f180
        settings.apertureBlur = .f14
        XCTAssertEqual(FakeExposureMeter.readout(for: settings).apertureText, "PHYS f/1.8")

        // 물리 조리개 미지원 기기 → SIM 폴백 표기
        XCTAssertEqual(
            FakeExposureMeter.readout(for: settings, physicalApertureSupported: false).apertureText,
            "SIM F1.4"
        )
        settings.apertureBlur = .off
        XCTAssertEqual(
            FakeExposureMeter.readout(for: settings, physicalApertureSupported: false).apertureText,
            "SIM F2.0"
        )

        // 1x 외 줌에서는 물리 가변 조리개 미지원(소프트웨어 폴백)
        settings.zoomLevel = .x4
        settings.apertureBlur = .off
        XCTAssertEqual(FakeExposureMeter.readout(for: settings).apertureText, "SIM F2.0")
        settings.zoomLevel = .x1

        // 라이카 워터마크 조리개에도 반영
        settings.apertureBlur = .off
        settings.physicalAperture = .f280
        let calendar = makeCalendar()
        let date = makeDate(year: 2026, month: 12, day: 18, hour: 21, minute: 3, calendar: calendar)
        let meta = settings.leicaMetadata(for: date, calendar: calendar)
        XCTAssertEqual(meta.aperture, "f/2.8")
        XCTAssertEqual(meta.signature, "LEICA LUX · 24mm f/2.8")
    }

    func testOpticalZoomLevelMappingSwitchOverAndFocalReflection() {
        XCTAssertEqual(OpticalZoomLevel.allCases.map { $0.rawValue }, ["0.5x", "1x", "2x", "4x", "8x"])
        XCTAssertEqual(OpticalZoomLevel.allCases.map { $0.zoomFactor }, [0.5, 1.0, 2.0, 4.0, 8.0])
        XCTAssertEqual(OpticalZoomLevel.allCases.map { $0.focalLengthMM }, [13, 24, 48, 100, 200])
        XCTAssertEqual(OpticalZoomLevel.allCases.map { $0.focalLabel }, ["13mm", "24mm", "48mm", "100mm", "200mm"])
        XCTAssertTrue(OpticalZoomLevel.x05.usesUltraWide)
        XCTAssertTrue(OpticalZoomLevel.x4.usesTelephoto)
        XCTAssertTrue(OpticalZoomLevel.x8.usesTelephoto)
        XCTAssertTrue(OpticalZoomLevel.x1.supportsPhysicalVariableAperture)
        XCTAssertFalse(OpticalZoomLevel.x2.supportsPhysicalVariableAperture)
        XCTAssertFalse(OpticalZoomLevel.x05.supportsPhysicalVariableAperture)
        XCTAssertEqual(OpticalZoomLevel.x05.next, .x1)
        XCTAssertEqual(OpticalZoomLevel.x8.next, .x05)
        for level in OpticalZoomLevel.allCases {
            XCTAssertFalse(level.lensName.isEmpty)
            XCTAssertFalse(level.defaultApertureLabel.isEmpty)
        }

        XCTAssertEqual(OpticalZoomLevel.nearest(toZoomFactor: 0.52), .x05)
        XCTAssertEqual(OpticalZoomLevel.nearest(toZoomFactor: 1.05), .x1)
        XCTAssertEqual(OpticalZoomLevel.nearest(toZoomFactor: 3.8), .x4)
        XCTAssertEqual(OpticalZoomLevel.nearest(toZoomFactor: 10.0), .x8)

        XCTAssertEqual(OpticalZoomLevel.availableLevels(minZoom: 0.5, maxZoom: 15.0), OpticalZoomLevel.allCases)
        XCTAssertEqual(OpticalZoomLevel.availableLevels(minZoom: 1.0, maxZoom: 5.0), [.x1, .x2, .x4])
        XCTAssertEqual(OpticalZoomLevel.availableLevels(minZoom: 1.0, maxZoom: 1.0), [.x1])

        // 광학 전환 지점 스냅 & 클램프
        XCTAssertEqual(OpticalZoomMapping.resolvedZoomFactor(for: .x2, switchOverFactors: [2.0, 4.0], minZoom: 0.5, maxZoom: 15.0), 2.0, accuracy: 0.0001)
        XCTAssertEqual(OpticalZoomMapping.resolvedZoomFactor(for: .x4, switchOverFactors: [3.9], minZoom: 0.5, maxZoom: 15.0), 3.9, accuracy: 0.0001)
        XCTAssertEqual(OpticalZoomMapping.resolvedZoomFactor(for: .x8, switchOverFactors: [2.0, 4.0], minZoom: 0.5, maxZoom: 6.0), 6.0, accuracy: 0.0001)
        XCTAssertEqual(OpticalZoomMapping.resolvedZoomFactor(for: .x05, switchOverFactors: [2.0], minZoom: 1.0, maxZoom: 15.0), 1.0, accuracy: 0.0001)
        XCTAssertEqual(OpticalZoomMapping.resolvedZoomFactor(for: .x4, switchOverFactors: [2.5], minZoom: 0.5, maxZoom: 15.0), 4.0, accuracy: 0.0001)

        // 상단 LCD · 요약 · 워터마크 초점거리 자동 반영
        var settings = RetroSettings()
        settings.zoomLevel = .x4
        settings.leicaPreset = .chr
        let readout = FakeExposureMeter.readout(for: settings)
        XCTAssertEqual(readout.focalText, "100mm")
        XCTAssertEqual(settings.summaryText(), "LEICA · CHR · 100mm · 3:2 · EV 0.0")
        let calendar = makeCalendar()
        let date = makeDate(year: 2026, month: 12, day: 18, hour: 21, minute: 3, calendar: calendar)
        let meta = settings.leicaMetadata(for: date, calendar: calendar)
        XCTAssertEqual(meta.focalLengthMM, 100)
        XCTAssertEqual(meta.focalLabel, "100mm")
        XCTAssertEqual(meta.signature, "LEICA LUX · 100mm f/2.8")
        XCTAssertEqual(meta.rightBottomText, "100mm · CHR")
        XCTAssertEqual(meta.lensName, "TELEPHOTO 100 f/2.8")
    }

    func testManualExposureClampingSteppingAndLCDReadout() {
        XCTAssertEqual(ManualExposure.minimumShutterSeconds, 1.0 / 4000.0, accuracy: 1e-9)
        XCTAssertEqual(ManualExposure.maximumShutterSeconds, 0.5, accuracy: 1e-9)
        XCTAssertEqual(ManualExposure.minimumISO, 50)
        XCTAssertEqual(ManualExposure.maximumISO, 3200)

        XCTAssertEqual(ManualExposure.clampedShutter(0.00001), 1.0 / 4000.0, accuracy: 1e-9)
        XCTAssertEqual(ManualExposure.clampedShutter(9.0), 0.5, accuracy: 1e-9)
        XCTAssertEqual(ManualExposure.clampedShutter(1.0 / 125.0), 1.0 / 125.0, accuracy: 1e-9)
        XCTAssertEqual(ManualExposure.clampedShutter(-1.0), 1.0 / 125.0, accuracy: 1e-9)
        XCTAssertEqual(ManualExposure.clampedISO(1), 50, accuracy: 0.0001)
        XCTAssertEqual(ManualExposure.clampedISO(99999), 3200, accuracy: 0.0001)
        XCTAssertEqual(ManualExposure.clampedISO(800), 800, accuracy: 0.0001)

        // 스톱 스냅 & 스텝
        XCTAssertEqual(ManualExposure.snappedShutter(0.008), 1.0 / 125.0, accuracy: 1e-6)
        XCTAssertEqual(ManualExposure.snappedISO(210), 200, accuracy: 0.001)
        XCTAssertEqual(ManualExposure.steppedShutter(1.0 / 125.0, by: 1), 1.0 / 60.0, accuracy: 1e-6)
        XCTAssertEqual(ManualExposure.steppedShutter(1.0 / 125.0, by: -1), 1.0 / 250.0, accuracy: 1e-6)
        XCTAssertEqual(ManualExposure.steppedShutter(1.0 / 4000.0, by: -1), 1.0 / 4000.0, accuracy: 1e-9)
        XCTAssertEqual(ManualExposure.steppedShutter(0.5, by: 1), 0.5, accuracy: 1e-9)
        XCTAssertEqual(ManualExposure.steppedISO(200, by: 1), 250, accuracy: 0.001)
        XCTAssertEqual(ManualExposure.steppedISO(200, by: -1), 160, accuracy: 0.001)
        XCTAssertEqual(ManualExposure.steppedISO(50, by: -1), 50, accuracy: 0.001)
        XCTAssertEqual(ManualExposure.steppedISO(3200, by: 1), 3200, accuracy: 0.001)

        // 라벨
        XCTAssertEqual(ManualExposure.shutterLabel(1.0 / 4000.0), "1/4000s")
        XCTAssertEqual(ManualExposure.shutterLabel(1.0 / 125.0), "1/125s")
        XCTAssertEqual(ManualExposure.shutterLabel(0.5), "1/2s")
        XCTAssertEqual(ManualExposure.shutterLabel(0.0082), "1/125s")
        XCTAssertEqual(ManualExposure.isoLabel(200), "ISO 200")
        XCTAssertEqual(ManualExposure.isoLabel(3200), "ISO 3200")

        // 수동 모드 readout (실시간 판독 없음 → 설정값)
        var settings = RetroSettings()
        settings.exposureMode = .manual
        settings.manualShutterSeconds = 1.0 / 250.0
        settings.manualISO = 800
        let manualReadout = FakeExposureMeter.readout(for: settings)
        XCTAssertEqual(manualReadout.shutterText, "1/250s")
        XCTAssertEqual(manualReadout.isoText, "ISO 800")

        // 실시간 센서 판독값이 있으면 우선 표시
        let live = LiveExposureReading(iso: 640, shutterSeconds: 1.0 / 250.0, isManual: true)
        let liveReadout = FakeExposureMeter.readout(for: settings, liveExposure: live)
        XCTAssertEqual(liveReadout.shutterText, "1/250s")
        XCTAssertEqual(liveReadout.isoText, "ISO 640")
        XCTAssertEqual(live.shutterText, "1/250s")
        XCTAssertEqual(live.isoText, "ISO 640")
        XCTAssertEqual(ExposureControlMode.auto.next, .manual)
        XCTAssertEqual(ExposureControlMode.manual.next, .auto)
        XCTAssertEqual(ExposureControlMode.manual.lcdText, "M")
    }

    func testPhotoResolutionClampingAndDimensionSelection() {
        XCTAssertEqual(PhotoResolution.allCases.map { $0.shortTitle }, ["12MP", "24MP", "48MP"])
        XCTAssertEqual(PhotoResolution.mp12.megapixels, 12, accuracy: 0.001)
        XCTAssertEqual(PhotoResolution.mp24.megapixels, 24, accuracy: 0.001)
        XCTAssertEqual(PhotoResolution.mp48.megapixels, 48, accuracy: 0.001)

        // 지원 범위 클램프
        XCTAssertEqual(PhotoResolutionPolicy.clamped(.mp48, maxSupportedMegapixels: 48.8), .mp48)
        XCTAssertEqual(PhotoResolutionPolicy.clamped(.mp48, maxSupportedMegapixels: 24), .mp24)
        XCTAssertEqual(PhotoResolutionPolicy.clamped(.mp48, maxSupportedMegapixels: 12.2), .mp12)
        XCTAssertEqual(PhotoResolutionPolicy.clamped(.mp24, maxSupportedMegapixels: 12), .mp12)
        XCTAssertEqual(PhotoResolutionPolicy.clamped(.mp12, maxSupportedMegapixels: 48), .mp12)

        let dims12 = PhotoDimensions(width: 4032, height: 3024)
        let dims24 = PhotoDimensions(width: 5712, height: 4284)
        let dims48 = PhotoDimensions(width: 8064, height: 6048)
        let all = [dims12, dims24, dims48]
        XCTAssertEqual(dims12.megapixels, 12.19, accuracy: 0.05)
        XCTAssertEqual(dims48.megapixels, 48.77, accuracy: 0.1)

        XCTAssertEqual(PhotoResolutionPolicy.selectDimensions(.mp12, from: all), dims12)
        XCTAssertEqual(PhotoResolutionPolicy.selectDimensions(.mp24, from: all), dims24)
        XCTAssertEqual(PhotoResolutionPolicy.selectDimensions(.mp48, from: all), dims48)
        // 24MP가 없는 기기에서 24MP 요청 → 지원 목록에서 12MP 선택
        XCTAssertEqual(PhotoResolutionPolicy.selectDimensions(.mp24, from: [dims12, dims48]), dims12)
        // 12MP만 지원하는 기기
        XCTAssertEqual(PhotoResolutionPolicy.selectDimensions(.mp48, from: [dims12]), dims12)
        XCTAssertNil(PhotoResolutionPolicy.selectDimensions(.mp48, from: []))
        XCTAssertNil(PhotoResolutionPolicy.selectDimensions(.mp48, from: [PhotoDimensions(width: 0, height: 0)]))

        // 지원 범위 내 순환
        XCTAssertEqual(PhotoResolution.mp12.nextClamped(maxMegapixels: 48), .mp24)
        XCTAssertEqual(PhotoResolution.mp24.nextClamped(maxMegapixels: 48), .mp48)
        XCTAssertEqual(PhotoResolution.mp48.nextClamped(maxMegapixels: 48), .mp12)
        XCTAssertEqual(PhotoResolution.mp12.nextClamped(maxMegapixels: 24), .mp24)
        XCTAssertEqual(PhotoResolution.mp24.nextClamped(maxMegapixels: 24), .mp12)
        XCTAssertEqual(PhotoResolution.mp12.nextClamped(maxMegapixels: 12), .mp12)
    }

    func testHistogramBinCalculationAndNormalization() {
        XCTAssertEqual(LuminanceHistogram.binCount, 32)
        XCTAssertEqual(HistogramCalculator.binCount, 32)
        XCTAssertEqual(HistogramCalculator.binIndex(forLuminance: 0.0), 0)
        XCTAssertEqual(HistogramCalculator.binIndex(forLuminance: 0.5), 16)
        XCTAssertEqual(HistogramCalculator.binIndex(forLuminance: 1.0), 31)
        XCTAssertEqual(HistogramCalculator.binIndex(forLuminance: 1.5), 31)
        XCTAssertEqual(HistogramCalculator.binIndex(forLuminance: -0.5), 0)
        XCTAssertEqual(HistogramCalculator.binIndex(forLuminance: 0.99), 31)

        let hist = HistogramCalculator.compute(fromLuminances: [0.0, 0.0, 0.5, 1.0])
        XCTAssertEqual(hist.sampleCount, 4)
        XCTAssertEqual(hist.bins.count, 32)
        XCTAssertEqual(hist.bins[0], 0.5, accuracy: 0.0001)
        XCTAssertEqual(hist.bins[16], 0.25, accuracy: 0.0001)
        XCTAssertEqual(hist.bins[31], 0.25, accuracy: 0.0001)
        XCTAssertEqual(hist.bins.reduce(0, +), 1.0, accuracy: 0.0001)
        XCTAssertEqual(hist.peak, 0.5, accuracy: 0.0001)
        XCTAssertEqual(hist.peakBinIndex, 0)
        XCTAssertEqual(hist.displayHeights[0], 1.0, accuracy: 0.0001)
        XCTAssertEqual(hist.displayHeights[1], 0.0, accuracy: 0.0001)

        let empty = HistogramCalculator.compute(fromLuminances: [])
        XCTAssertEqual(empty, LuminanceHistogram.empty)
        XCTAssertEqual(empty.sampleCount, 0)
        XCTAssertEqual(empty.peak, 0)
        XCTAssertNil(empty.peakBinIndex)
        XCTAssertEqual(empty.displayHeights, [Double](repeating: 0, count: 32))

        // 32BGRA 픽셀 버퍼(2x2): 검정 2픽셀 + 흰색 2픽셀
        let black: [UInt8] = [0, 0, 0, 255]
        let white: [UInt8] = [255, 255, 255, 255]
        var pixels: [UInt8] = []
        pixels += black + white
        pixels += white + black
        let bgraHist = pixels.withUnsafeBufferPointer { buffer in
            HistogramCalculator.compute(
                fromBGRA: buffer.baseAddress!,
                width: 2,
                height: 2,
                bytesPerRow: 8,
                sampleStride: 1
            )
        }
        XCTAssertEqual(bgraHist.sampleCount, 4)
        XCTAssertEqual(bgraHist.bins[0], 0.5, accuracy: 0.0001)
        XCTAssertEqual(bgraHist.bins[31], 0.5, accuracy: 0.0001)
        XCTAssertEqual(bgraHist.bins.reduce(0, +), 1.0, accuracy: 0.0001)

        // stride 샘플링: 4x4 중 2x2만 샘플
        var grid = [UInt8](repeating: 0, count: 4 * 4 * 4)
        for i in stride(from: 3, to: grid.count, by: 4) { grid[i] = 255 }
        let strided = grid.withUnsafeBufferPointer { buffer in
            HistogramCalculator.compute(
                fromBGRA: buffer.baseAddress!,
                width: 4,
                height: 4,
                bytesPerRow: 16,
                sampleStride: 2
            )
        }
        XCTAssertEqual(strided.sampleCount, 4)
        XCTAssertEqual(strided.bins[0], 1.0, accuracy: 0.0001)

        // 잘못된 버퍼 방어
        let invalid = pixels.withUnsafeBufferPointer { buffer in
            HistogramCalculator.compute(fromBGRA: buffer.baseAddress!, width: 0, height: 2, bytesPerRow: 8)
        }
        XCTAssertEqual(invalid, LuminanceHistogram.empty)
    }

    func testHardwareSettingsDefaultsAndPersistenceCodable() throws {
        var settings = RetroSettings()
        XCTAssertEqual(settings.physicalAperture, .auto)
        XCTAssertEqual(settings.zoomLevel, .x1)
        XCTAssertEqual(settings.photoResolution, .mp12)
        XCTAssertEqual(settings.exposureMode, .auto)
        XCTAssertEqual(settings.manualShutterSeconds, 1.0 / 125.0, accuracy: 1e-6)
        XCTAssertEqual(settings.manualISO, 200, accuracy: 0.001)
        XCTAssertTrue(settings.histogramEnabled)

        settings.physicalAperture = .f180
        settings.zoomLevel = .x8
        settings.photoResolution = .mp48
        settings.exposureMode = .manual
        settings.manualShutterSeconds = 1.0 / 1000.0
        settings.manualISO = 1600
        settings.histogramEnabled = false

        let data = try JSONEncoder().encode(settings)
        let decoded = try JSONDecoder().decode(RetroSettings.self, from: data)
        XCTAssertEqual(decoded, settings)
        XCTAssertEqual(decoded.physicalAperture, .f180)
        XCTAssertEqual(decoded.zoomLevel, .x8)
        XCTAssertEqual(decoded.photoResolution, .mp48)
        XCTAssertEqual(decoded.exposureMode, .manual)
        XCTAssertEqual(decoded.manualISO, 1600, accuracy: 0.001)
        XCTAssertFalse(decoded.histogramEnabled)
    }

    // MARK: - FilmLook · Canon / Nikon / Fuji / Kodak / 개성 카메라

    private func makeExactDate(
        year: Int,
        month: Int,
        day: Int,
        hour: Int,
        minute: Int,
        second: Int = 0,
        calendar: Calendar
    ) -> Date {
        let components = DateComponents(year: year, month: month, day: day, hour: hour, minute: minute, second: second)
        return calendar.date(from: components)!
    }

    func testFilmLookCatalogCountsLabelsAndBrandThemeMapping() {
        XCTAssertEqual(FilmLook.allCases.count, 17)
        XCTAssertEqual(Set(FilmLook.allCases.map { $0.rawValue }).count, 17)
        XCTAssertEqual(FilmLook.groupedLooks.flatMap { $0 }, FilmLook.allCases)

        // 신규 캐논·니콘·후지·코닥·개성 카메라 룩이 모두 포함되어야 한다.
        let expectedNew: [FilmLook] = [
            .canonPortrait, .canonIXY, .nikonClassic, .nikonVivid,
            .fujiClassicChrome, .fujiX100, .kodakGold200,
            .hasselblad500, .contaxT2, .polaroidSX70
        ]
        for look in expectedNew {
            XCTAssertTrue(FilmLook.allCases.contains(look), "\(look)")
            XCTAssertFalse(look.displayName.isEmpty)
            XCTAssertFalse(look.englishName.isEmpty)
            XCTAssertFalse(look.captionText.isEmpty)
        }
        XCTAssertEqual(FilmLook.canonPortrait.displayName, "캐논 웜")
        XCTAssertEqual(FilmLook.canonIXY.displayName, "캐논 IXY")
        XCTAssertEqual(FilmLook.nikonClassic.displayName, "니콘 클래식")
        XCTAssertEqual(FilmLook.nikonVivid.displayName, "니콘 비비드")
        XCTAssertTrue(FilmLook.fujiClassicChrome.displayName.contains("후지"))
        XCTAssertTrue(FilmLook.fujiX100.displayName.contains("X100"))
        XCTAssertTrue(FilmLook.kodakGold200.displayName.contains("코닥"))
        XCTAssertTrue(FilmLook.hasselblad500.displayName.contains("하셀블라드"))
        XCTAssertTrue(FilmLook.contaxT2.displayName.contains("콘탁스"))
        XCTAssertTrue(FilmLook.polaroidSX70.displayName.contains("폴라로이드"))

        // 룩마다 id(rawValue)·FilterParameters.id·브랜드 테마가 일치
        for look in FilmLook.allCases {
            let params = look.filterParameters()
            XCTAssertEqual(params.id, look.rawValue, "\(look)")
            XCTAssertEqual(look.id, look.rawValue)
            XCTAssertTrue(CameraBrandTheme.allCases.contains(look.brandTheme), "\(look)")
        }
        XCTAssertEqual(FilmLook.leicaSTD.rawValue, "LEICA-STD")
        XCTAssertEqual(FilmLook.ccd2004.rawValue, "CCD-ccd2004")
        XCTAssertEqual(FilmLook.canonPortrait.brandTheme, .canon)
        XCTAssertEqual(FilmLook.canonIXY.brandTheme, .canon)
        XCTAssertEqual(FilmLook.nikonClassic.brandTheme, .nikon)
        XCTAssertEqual(FilmLook.nikonVivid.brandTheme, .nikon)
        XCTAssertEqual(FilmLook.fujiClassicChrome.brandTheme, .fuji)
        XCTAssertEqual(FilmLook.fujiX100.brandTheme, .fujiX100)
        XCTAssertEqual(FilmLook.kodakGold200.brandTheme, .kodak)
        XCTAssertEqual(FilmLook.hasselblad500.brandTheme, .hasselblad)
        XCTAssertEqual(FilmLook.contaxT2.brandTheme, .contax)
        XCTAssertEqual(FilmLook.polaroidSX70.brandTheme, .polaroid)

        // 모든 룩을 RetroSettings에 적용하면 resolvedFilmLook·bodyMode·brandTheme·activeFilterID가 연동된다.
        for look in FilmLook.allCases {
            var settings = RetroSettings()
            settings.apply(filmLook: look)
            XCTAssertEqual(settings.resolvedFilmLook, look, "\(look)")
            XCTAssertEqual(settings.bodyMode, look.bodyMode, "\(look)")
            XCTAssertEqual(settings.bodyMode.brandTheme, look.bodyMode.brandTheme)
            XCTAssertEqual(settings.brandTheme, look.brandTheme, "\(look)")
            XCTAssertEqual(settings.activeFilterID, look.rawValue, "\(look)")
            XCTAssertEqual(settings.resolvedFilterParameters().id, look.rawValue, "\(look)")
            XCTAssertEqual(settings.aspectRatio, look.bodyMode.defaultAspectRatio, "\(look)")
        }

        // 신규 설정 기본값
        let defaults = RetroSettings()
        XCTAssertEqual(defaults.canonPreset, .portrait)
        XCTAssertEqual(defaults.nikonPreset, .classic)
        XCTAssertEqual(defaults.fujiPreset, .classicChrome)
        XCTAssertEqual(defaults.captureMode, .photo)
        XCTAssertTrue(defaults.camcorderOverlayEnabled)
        XCTAssertTrue(defaults.polaroidFrameEnabled)
        XCTAssertEqual(defaults.resolvedFilmLook, .leicaSTD)
        XCTAssertEqual(defaults.brandTheme, .leica)
    }

    func testCanonAndNikonLookParameters() {
        let std = RetroPresets.leica(.std)

        // 캐논 웜: 화사한 피부톤 · 미세한 핑크·웜 · 부드러운 하이라이트 · 살짝 높은 명도
        let warm = RetroPresets.canon(.portrait, grainStrength: 0.5, vignetteStrength: 0.5)
        XCTAssertEqual(warm.id, "CANON-portrait")
        XCTAssertEqual(warm.displayName, "캐논 웜")
        XCTAssertGreaterThan(warm.brightnessOffset, 0)
        XCTAssertGreaterThan(warm.contrast, 1.0)
        XCTAssertGreaterThan(warm.highlightTintStrength, 0.3)
        XCTAssertGreaterThan(warm.bloomIntensity, 0.05)
        XCTAssertEqual(warm.grainStrength, 0.5 * 0.30, accuracy: 0.0001)
        XCTAssertEqual(warm.vignetteIntensity, 0.5 * 0.35, accuracy: 0.0001)

        let warmGray = warm.applyPixel(r: 0.5, g: 0.5, b: 0.5)
        let stdGray = std.applyPixel(r: 0.5, g: 0.5, b: 0.5)
        XCTAssertGreaterThan(warmGray.r, warmGray.b)
        XCTAssertGreaterThan(warmGray.r + warmGray.g + warmGray.b, stdGray.r + stdGray.g + stdGray.b)
        let skin = (0.85, 0.62, 0.52)
        let warmSkin = warm.applyPixel(r: skin.0, g: skin.1, b: skin.2)
        let stdSkin = std.applyPixel(r: skin.0, g: skin.1, b: skin.2)
        XCTAssertGreaterThan(warmSkin.r, stdSkin.r)
        XCTAssertGreaterThan(warmSkin.r, warmSkin.g)
        XCTAssertGreaterThan(warmSkin.r, warmSkin.b)

        // 캐논 IXY: 2000년대 캐논 디카의 핑크·마젠타 하이라이트와 더 강한 글로우
        let ixy = RetroPresets.canon(.ixy, grainStrength: 0.5, vignetteStrength: 0.5)
        XCTAssertEqual(ixy.id, "CANON-ixy")
        XCTAssertEqual(ixy.displayName, "캐논 IXY")
        XCTAssertGreaterThan(ixy.saturation, warm.saturation)
        XCTAssertGreaterThan(ixy.bloomIntensity, warm.bloomIntensity)
        XCTAssertGreaterThan(ixy.highlightTintStrength, warm.highlightTintStrength)
        XCTAssertGreaterThan(ixy.brightnessOffset, 0)
        let ixyGray = ixy.applyPixel(r: 0.5, g: 0.5, b: 0.5)
        XCTAssertGreaterThan(ixyGray.r, ixyGray.g)
        XCTAssertGreaterThan(ixyGray.b, ixyGray.g)
        XCTAssertGreaterThan(ixyGray.r, ixyGray.b)
        XCTAssertGreaterThan(ixy.halationIntensity, 0)

        // 니콘 클래식: 깊은 하늘 블루 · 선명한 그린 · 또렷한 암부 디테일 · 차가운 색
        let classic = RetroPresets.nikon(.classic, grainStrength: 0.5, vignetteStrength: 0.5)
        XCTAssertEqual(classic.id, "NIKON-classic")
        XCTAssertEqual(classic.displayName, "니콘 클래식")
        XCTAssertGreaterThan(classic.contrast, std.contrast)
        XCTAssertGreaterThan(classic.contrast, 1.1)
        XCTAssertGreaterThan(classic.shadowTintStrength, 0)
        XCTAssertLessThan(classic.bloomIntensity, 0.1)
        let classicGray = classic.applyPixel(r: 0.5, g: 0.5, b: 0.5)
        XCTAssertGreaterThan(classicGray.b, classicGray.r)
        let sky = (0.25, 0.45, 0.85)
        XCTAssertGreaterThan(
            classic.applyPixel(r: sky.0, g: sky.1, b: sky.2).b,
            std.applyPixel(r: sky.0, g: sky.1, b: sky.2).b
        )
        let leaf = (0.2, 0.75, 0.25)
        XCTAssertGreaterThan(
            classic.applyPixel(r: leaf.0, g: leaf.1, b: leaf.2).g,
            std.applyPixel(r: leaf.0, g: leaf.1, b: leaf.2).g
        )
        // 캐논 웜(따뜻함)과 니콘 클래식(차가움)의 대비
        XCTAssertGreaterThan(warmGray.r - warmGray.b, 0)
        XCTAssertLessThan(classicGray.r - classicGray.b, 0)

        // 니콘 비비드: 더 높은 채도와 선명한 그린, 샤프한 콘트라스트
        let vivid = RetroPresets.nikon(.vivid, grainStrength: 0.5, vignetteStrength: 0.5)
        XCTAssertEqual(vivid.id, "NIKON-vivid")
        XCTAssertEqual(vivid.displayName, "니콘 비비드")
        XCTAssertGreaterThan(vivid.saturation, classic.saturation)
        XCTAssertGreaterThan(vivid.saturation, std.saturation)
        XCTAssertGreaterThan(vivid.contrast, std.contrast)
        XCTAssertGreaterThan(classic.contrast, vivid.contrast)
        let vividLeaf = vivid.applyPixel(r: leaf.0, g: leaf.1, b: leaf.2)
        let stdLeaf = std.applyPixel(r: leaf.0, g: leaf.1, b: leaf.2)
        XCTAssertGreaterThan(vividLeaf.g, stdLeaf.g)
        XCTAssertGreaterThan(vividLeaf.g - vividLeaf.r, stdLeaf.g - stdLeaf.r)
        let vividGray = vivid.applyPixel(r: 0.5, g: 0.5, b: 0.5)
        XCTAssertGreaterThan(vividGray.b, vividGray.r)
        XCTAssertGreaterThan(vivid.contrast, 1.05)

        // RetroSettings 경로에서도 같은 파라미터가 나온다.
        var settings = RetroSettings()
        settings.apply(filmLook: .nikonVivid)
        XCTAssertEqual(settings.resolvedFilterParameters().id, "NIKON-vivid")
        XCTAssertEqual(settings.resolvedFilterParameters().saturation, 1.24, accuracy: 0.0001)
        XCTAssertEqual(settings.resolvedFilterParameters().contrast, 1.10, accuracy: 0.0001)
        settings.apply(filmLook: .canonPortrait)
        XCTAssertEqual(settings.resolvedFilterParameters().id, "CANON-portrait")
        XCTAssertEqual(settings.resolvedFilterParameters().brightnessOffset, 0.018, accuracy: 0.0001)
    }

    func testFujiKodakAndSpecialtyCameraLookParameters() {
        let std = RetroPresets.leica(.std)
        let dark = (0.2, 0.2, 0.2)
        let bright = (0.85, 0.85, 0.85)

        // 후지 클래식 크롬: 낮은 채도 · 높은 콘트라스트 · 에메랄드 섀도
        let chrome = RetroPresets.fuji(.classicChrome, grainStrength: 0.5, vignetteStrength: 0.5)
        XCTAssertEqual(chrome.id, "FUJI-classicChrome")
        XCTAssertLessThan(chrome.saturation, std.saturation)
        XCTAssertGreaterThan(chrome.contrast, std.contrast)
        XCTAssertGreaterThan(chrome.shadowTintStrength, 0.5)
        let chromeDark = chrome.applyPixel(r: dark.0, g: dark.1, b: dark.2)
        XCTAssertGreaterThan(chromeDark.g, chromeDark.r)
        XCTAssertGreaterThan(chromeDark.b, chromeDark.r)

        // 후지 X100: 청량한 시안·에메랄드 스냅 색감 (클래식 크롬보다 높은 채도)
        let x100 = RetroPresets.fuji(.x100, grainStrength: 0.5, vignetteStrength: 0.5)
        XCTAssertEqual(x100.id, "FUJI-X100")
        XCTAssertGreaterThan(x100.saturation, chrome.saturation)
        XCTAssertGreaterThan(x100.brightnessOffset, 0)
        let x100Dark = x100.applyPixel(r: dark.0, g: dark.1, b: dark.2)
        XCTAssertGreaterThan(x100Dark.g, x100Dark.r)
        XCTAssertGreaterThan(x100Dark.b, x100Dark.r)
        let cyan = (0.35, 0.55, 0.65)
        XCTAssertGreaterThan(x100.applyPixel(r: cyan.0, g: cyan.1, b: cyan.2).b, std.applyPixel(r: cyan.0, g: cyan.1, b: cyan.2).b)

        // 코닥 골드 200: 골드 옐로우 하이라이트 · 따뜻한 필름
        let gold = RetroPresets.kodak(.gold200, grainStrength: 0.5, vignetteStrength: 0.5)
        XCTAssertEqual(gold.id, "KODAK-gold200")
        XCTAssertGreaterThan(gold.brightnessOffset, 0)
        XCTAssertGreaterThan(gold.highlightTintStrength, 0.5)
        let goldGray = gold.applyPixel(r: 0.5, g: 0.5, b: 0.5)
        XCTAssertGreaterThan(goldGray.r, goldGray.b)
        XCTAssertGreaterThan(goldGray.g, goldGray.b)
        let goldBright = gold.applyPixel(r: bright.0, g: bright.1, b: bright.2)
        XCTAssertGreaterThan(goldBright.r, goldBright.b)
        XCTAssertGreaterThan(goldBright.g, goldBright.b)

        // 하셀블라드 500C/M: 묵직한 계조(표준보다 깊은 암부) · 풍부한 암부 · 자연스러운 하이라이트
        let hasselblad = RetroPresets.hasselblad(.mediumFormat, grainStrength: 0.5, vignetteStrength: 0.5)
        XCTAssertEqual(hasselblad.id, "HASSELBLAD-500CM")
        XCTAssertGreaterThan(hasselblad.contrast, 1.0)
        XCTAssertGreaterThan(hasselblad.shadowTintStrength, 0)
        XCTAssertGreaterThan(hasselblad.bloomIntensity, 0)
        XCTAssertLessThan(hasselblad.bloomIntensity, 0.2)
        let hassDark = hasselblad.applyPixel(r: dark.0, g: dark.1, b: dark.2)
        let stdDark = std.applyPixel(r: dark.0, g: dark.1, b: dark.2)
        XCTAssertLessThan(hassDark.r, stdDark.r)
        XCTAssertLessThan(hassDark.g, stdDark.g)
        XCTAssertGreaterThan(hassDark.g, 0.05)

        // 콘탁스 T2: 선명한 콘트라스트 · 맑은 색감 · 미세한 90s 플래시 글로우
        let contax = RetroPresets.contax(.tStar, grainStrength: 0.5, vignetteStrength: 0.5)
        XCTAssertEqual(contax.id, "CONTAX-T2")
        XCTAssertGreaterThan(contax.contrast, std.contrast)
        XCTAssertGreaterThan(contax.saturation, std.saturation)
        XCTAssertGreaterThan(contax.bloomIntensity, 0.2)
        XCTAssertLessThan(contax.bloomIntensity, 0.6)
        XCTAssertGreaterThan(contax.halationIntensity, 0.2)
        let contaxGray = contax.applyPixel(r: 0.5, g: 0.5, b: 0.5)
        XCTAssertGreaterThan(contaxGray.b, contaxGray.r)

        // 폴라로이드 SX-70: 따뜻한 크림 하이라이트 · 소프트 콘트라스트 · 바랜 즉석필름 톤
        let polaroid = RetroPresets.polaroid(.sx70, grainStrength: 0.5, vignetteStrength: 0.5)
        XCTAssertEqual(polaroid.id, "POLAROID-SX70")
        XCTAssertLessThan(polaroid.contrast, 1.0)
        XCTAssertGreaterThan(polaroid.brightnessOffset, 0)
        XCTAssertLessThan(polaroid.saturation, std.saturation)
        XCTAssertGreaterThan(polaroid.bloomIntensity, 0.3)
        let polaroidDark = polaroid.applyPixel(r: dark.0, g: dark.1, b: dark.2)
        XCTAssertGreaterThan(polaroidDark.r, dark.0)
        XCTAssertGreaterThan(polaroidDark.r, stdDark.r)
        let polaroidBright = polaroid.applyPixel(r: bright.0, g: bright.1, b: bright.2)
        XCTAssertGreaterThan(polaroidBright.r, polaroidBright.b)
        XCTAssertGreaterThan(polaroidBright.r, 0.85)
        XCTAssertTrue(FilmLook.polaroidSX70.isInstantFilm)
        XCTAssertFalse(FilmLook.leicaSTD.isInstantFilm)

        // 바디 모드 기본 비율 · 프리셋 매핑
        XCTAssertEqual(BodyMode.hasselblad.defaultAspectRatio, .r1x1)
        XCTAssertEqual(BodyMode.polaroid.defaultAspectRatio, .r1x1)
        XCTAssertEqual(BodyMode.contax.defaultAspectRatio, .r3x2)
        XCTAssertEqual(BodyMode.fuji.defaultAspectRatio, .r3x2)
        XCTAssertEqual(FujiPreset.allCases, [.classicChrome, .x100])
        XCTAssertEqual(FujiPreset.x100.filmLook, .fujiX100)
        XCTAssertEqual(FujiPreset.classicChrome.next, .x100)
        XCTAssertEqual(FujiPreset.x100.next, .classicChrome)
        XCTAssertEqual(HasselbladPreset.mediumFormat.filmLook, .hasselblad500)
        XCTAssertEqual(ContaxPreset.tStar.filmLook, .contaxT2)
        XCTAssertEqual(PolaroidPreset.sx70.filmLook, .polaroidSX70)
    }

    func testFilterIntensityBlendingZeroToHundredPercent() {
        XCTAssertEqual(FilterIntensity.clamped(-1.0), 0.0, accuracy: 0.0001)
        XCTAssertEqual(FilterIntensity.clamped(0.0), 0.0, accuracy: 0.0001)
        XCTAssertEqual(FilterIntensity.clamped(0.37), 0.37, accuracy: 0.0001)
        XCTAssertEqual(FilterIntensity.clamped(1.0), 1.0, accuracy: 0.0001)
        XCTAssertEqual(FilterIntensity.clamped(3.0), 1.0, accuracy: 0.0001)
        XCTAssertEqual(FilterIntensity.clamped(.nan), 1.0, accuracy: 0.0001)
        XCTAssertEqual(FilterIntensity.clamped(.infinity), 1.0, accuracy: 0.0001)

        let original = RGBTriple(r: 0.2, g: 0.4, b: 0.6)
        let filtered = RGBTriple(r: 0.8, g: 0.6, b: 0.4)
        XCTAssertEqual(FilterIntensity.blend(original: original, filtered: filtered, intensity: 0.0), original)
        XCTAssertEqual(FilterIntensity.blend(original: original, filtered: filtered, intensity: 1.0), filtered)
        let half = FilterIntensity.blend(original: original, filtered: filtered, intensity: 0.5)
        XCTAssertEqual(half.r, 0.5, accuracy: 0.0001)
        XCTAssertEqual(half.g, 0.5, accuracy: 0.0001)
        XCTAssertEqual(half.b, 0.5, accuracy: 0.0001)
        let quarter = FilterIntensity.blend(original: original, filtered: filtered, intensity: 0.25)
        XCTAssertEqual(quarter.r, 0.35, accuracy: 0.0001)
        XCTAssertEqual(quarter.g, 0.45, accuracy: 0.0001)
        XCTAssertEqual(quarter.b, 0.55, accuracy: 0.0001)
        XCTAssertEqual(FilterIntensity.blend(original: original, filtered: filtered, intensity: 99), filtered)
        XCTAssertEqual(FilterIntensity.blend(original: original, filtered: filtered, intensity: -5), original)

        let mono = FilmLook.leicaMONO.filterParameters()
        let px = (0.8, 0.3, 0.2)
        let monoFull = mono.applyPixel(r: px.0, g: px.1, b: px.2, intensity: 1.0)
        XCTAssertEqual(monoFull.r, monoFull.g, accuracy: 1e-9)
        XCTAssertEqual(monoFull.g, monoFull.b, accuracy: 1e-9)
        let monoZero = mono.applyPixel(r: px.0, g: px.1, b: px.2, intensity: 0.0)
        XCTAssertEqual(monoZero.r, px.0, accuracy: 1e-9)
        XCTAssertEqual(monoZero.g, px.1, accuracy: 1e-9)
        XCTAssertEqual(monoZero.b, px.2, accuracy: 1e-9)
        let monoHalf = mono.applyPixel(r: px.0, g: px.1, b: px.2, intensity: 0.5)
        XCTAssertGreaterThan(monoHalf.r, monoHalf.b)
        XCTAssertLessThan(monoHalf.r - monoHalf.b, px.0 - px.2)
        let monoBase = mono.applyPixel(r: px.0, g: px.1, b: px.2)
        XCTAssertEqual(monoHalf.r, (px.0 + monoBase.r) / 2.0, accuracy: 1e-9)
        XCTAssertEqual(monoHalf.g, (px.1 + monoBase.g) / 2.0, accuracy: 1e-9)
        XCTAssertEqual(monoHalf.b, (px.2 + monoBase.b) / 2.0, accuracy: 1e-9)

        // 신규 룩(캐논·니콘)도 0~100% 강도로 블렌딩된다.
        let nikon = FilmLook.nikonVivid.filterParameters()
        let nikonZero = nikon.applyPixel(r: 0.4, g: 0.5, b: 0.6, intensity: 0.0)
        XCTAssertEqual(nikonZero.r, 0.4, accuracy: 1e-9)
        XCTAssertEqual(nikonZero.g, 0.5, accuracy: 1e-9)
        XCTAssertEqual(nikonZero.b, 0.6, accuracy: 1e-9)
        let nikonFull = nikon.applyPixel(r: 0.4, g: 0.5, b: 0.6, intensity: 1.0)
        let nikonHalf = nikon.applyPixel(r: 0.4, g: 0.5, b: 0.6, intensity: 0.5)
        XCTAssertEqual(nikonHalf.r, (0.4 + nikonFull.r) / 2.0, accuracy: 1e-9)
        XCTAssertEqual(nikonHalf.g, (0.5 + nikonFull.g) / 2.0, accuracy: 1e-9)
        XCTAssertEqual(nikonHalf.b, (0.6 + nikonFull.b) / 2.0, accuracy: 1e-9)
    }

    func testPhotoEXIFMetadataParsingFormattingAndMerge() {
        let calendar = makeCalendar()
        let date = makeExactDate(year: 2026, month: 12, day: 18, hour: 21, minute: 3, second: 0, calendar: calendar)

        let full = PhotoEXIFMetadata(
            focalLengthMM: 50,
            aperture: 1.8,
            exposureSeconds: 1.0 / 125.0,
            iso: 400,
            captureDate: date
        )
        XCTAssertFalse(full.isEmpty)
        XCTAssertTrue(full.isComplete)
        XCTAssertEqual(full.focalText, "50mm")
        XCTAssertEqual(full.apertureText, "f/1.8")
        XCTAssertEqual(full.shutterText, "1/125s")
        XCTAssertEqual(full.isoText, "ISO 400")
        XCTAssertEqual(full.specLine, "50mm · f/1.8 · 1/125s · ISO 400")
        XCTAssertEqual(full.specComponents.count, 4)
        XCTAssertEqual(full.dateText(calendar: calendar), "2026.12.18")

        XCTAssertEqual(PhotoEXIFMetadata(focalLengthMM: 35.5).focalText, "35.5mm")
        XCTAssertEqual(PhotoEXIFMetadata(aperture: 2.0).apertureText, "f/2.0")
        XCTAssertEqual(PhotoEXIFMetadata(aperture: 1.48).apertureText, "f/1.48")
        XCTAssertEqual(PhotoEXIFMetadata(aperture: 2.8).apertureText, "f/2.8")
        XCTAssertEqual(PhotoEXIFMetadata(aperture: 4.0).apertureText, "f/4.0")
        XCTAssertNil(PhotoEXIFMetadata(focalLengthMM: 0).focalText)
        XCTAssertNil(PhotoEXIFMetadata(aperture: -1).apertureText)
        XCTAssertNil(PhotoEXIFMetadata(exposureSeconds: 0).shutterText)
        XCTAssertNil(PhotoEXIFMetadata(iso: 0).isoText)
        XCTAssertNil(PhotoEXIFMetadata.empty.dateText(calendar: calendar))
        XCTAssertTrue(PhotoEXIFMetadata.empty.isEmpty)
        XCTAssertFalse(PhotoEXIFMetadata.empty.isComplete)
        XCTAssertEqual(PhotoEXIFMetadata.empty.specLine, "")
        XCTAssertEqual(PhotoEXIFMetadata(focalLengthMM: 50, aperture: 1.8).specLine, "50mm · f/1.8")

        // EXIF에 없는 필드는 사용자가 편집한 보조 값으로 채운다.
        let partial = PhotoEXIFMetadata(focalLengthMM: 50, aperture: 1.8)
        let fallback = PhotoEXIFMetadata(focalLengthMM: 28, aperture: 2.8, exposureSeconds: 1.0 / 60.0, iso: 800, captureDate: date)
        let merged = partial.merged(with: fallback)
        XCTAssertEqual(merged.focalLengthMM, 50)
        XCTAssertEqual(merged.aperture!, 1.8, accuracy: 0.0001)
        XCTAssertEqual(merged.exposureSeconds!, 1.0 / 60.0, accuracy: 1e-6)
        XCTAssertEqual(merged.iso, 800)
        XCTAssertEqual(merged.captureDate, date)
        XCTAssertTrue(merged.isComplete)

        // 사용자 입력 문자열 파싱
        XCTAssertEqual(PhotoEXIFMetadata.parseFocalLength("50mm")!, 50, accuracy: 0.0001)
        XCTAssertEqual(PhotoEXIFMetadata.parseFocalLength("35.5")!, 35.5, accuracy: 0.0001)
        XCTAssertEqual(PhotoEXIFMetadata.parseAperture("f/2.8")!, 2.8, accuracy: 0.0001)
        XCTAssertEqual(PhotoEXIFMetadata.parseAperture("1.8")!, 1.8, accuracy: 0.0001)
        XCTAssertEqual(PhotoEXIFMetadata.parseShutter("1/125")!, 1.0 / 125.0, accuracy: 1e-6)
        XCTAssertEqual(PhotoEXIFMetadata.parseShutter("0.5s")!, 0.5, accuracy: 1e-6)
        XCTAssertEqual(PhotoEXIFMetadata.parseISO("ISO 400"), 400)
        XCTAssertNil(PhotoEXIFMetadata.parseFocalLength(""))
        XCTAssertNil(PhotoEXIFMetadata.parseAperture("abc"))
        XCTAssertNil(PhotoEXIFMetadata.parseShutter("1/0"))
        XCTAssertNil(PhotoEXIFMetadata.parseISO("없음"))

        let parsedDate = PhotoEXIFMetadata.parseExifDateString("2026:12:18 21:03:00", calendar: calendar)
        XCTAssertEqual(parsedDate, date)

        // Codable
        let data = try? JSONEncoder().encode(full)
        XCTAssertNotNil(data)
        if let data = data {
            let decoded = try? JSONDecoder().decode(PhotoEXIFMetadata.self, from: data)
            XCTAssertEqual(decoded, full)
        }
    }

    func testGalleryPrintLayoutFrameStylesAndMetadata() {
        let calendar = makeCalendar()
        let date = makeExactDate(year: 2026, month: 12, day: 18, hour: 21, minute: 3, calendar: calendar)
        let exif = PhotoEXIFMetadata(
            focalLengthMM: 50,
            aperture: 1.8,
            exposureSeconds: 1.0 / 125.0,
            iso: 400,
            captureDate: date
        )
        let metadata = GalleryPrintMetadata.make(
            exif: exif,
            look: .canonPortrait,
            caption: "  부산 겨울  ",
            date: date,
            calendar: calendar
        )
        XCTAssertEqual(metadata.brandLabel, "LEICA LUX")
        XCTAssertEqual(metadata.specLine, "50mm · f/1.8 · 1/125s · ISO 400")
        XCTAssertEqual(metadata.dateText, "2026.12.18")
        XCTAssertEqual(metadata.caption, "부산 겨울")
        XCTAssertEqual(metadata.lookTitle, "캐논 웜")
        XCTAssertEqual(metadata.dateLookText, "2026.12.18 · 캐논 웜")

        // EXIF가 비어 있으면 룩 이름으로 대체하고 날짜는 전달된 날짜를 쓴다.
        let fallbackMeta = GalleryPrintMetadata.make(exif: .empty, look: .hasselblad500, caption: "", date: date, calendar: calendar)
        XCTAssertEqual(fallbackMeta.specLine, FilmLook.hasselblad500.englishName)
        XCTAssertEqual(fallbackMeta.dateText, "2026.12.18")
        XCTAssertEqual(fallbackMeta.dateLookText, "2026.12.18 · 하셀블라드 500C/M")

        // 화이트 스타일 레이아웃 (3024×4032)
        let white = GalleryPrintLayout.make(photoWidth: 3024, photoHeight: 4032, style: .white, hasCaption: true)
        XCTAssertEqual(white.border, 136)
        XCTAssertEqual(white.footerHeight, 356)
        XCTAssertEqual(white.outputWidth, 3296)
        XCTAssertEqual(white.outputHeight, 4660)
        XCTAssertEqual(white.photoRect, PixelRect(x: 136, y: 136, width: 3024, height: 4032))
        XCTAssertEqual(white.footerRect, PixelRect(x: 136, y: 4168, width: 3024, height: 356))
        XCTAssertEqual(white.backgroundColorHex, 0xF6F3EC)
        XCTAssertEqual(white.inkColorHex, 0x17181A)
        XCTAssertEqual(white.subInkColorHex, 0x55575C)
        XCTAssertEqual(white.redDotColorHex, 0xD92B2B)

        let allRects = [white.photoRect, white.footerRect, white.redDotRect, white.brandRect, white.specRect, white.dateRect, white.captionRect]
        for rect in allRects {
            XCTAssertGreaterThanOrEqual(rect.x, 0)
            XCTAssertGreaterThanOrEqual(rect.y, 0)
            XCTAssertLessThanOrEqual(rect.maxX, white.outputWidth)
            XCTAssertLessThanOrEqual(rect.maxY, white.outputHeight)
        }
        for rect in [white.redDotRect, white.brandRect, white.specRect, white.dateRect, white.captionRect] {
            XCTAssertGreaterThan(rect.width, 0)
            XCTAssertGreaterThan(rect.height, 0)
            XCTAssertGreaterThanOrEqual(rect.y, white.footerRect.y)
            XCTAssertLessThanOrEqual(rect.maxY, white.footerRect.maxY)
        }
        XCTAssertEqual(white.dateRect.maxX, white.footerRect.maxX - 44)
        XCTAssertLessThan(white.specRect.maxX, white.dateRect.x)
        XCTAssertLessThan(white.brandRect.maxY, white.specRect.y)
        XCTAssertLessThan(white.specRect.maxY, white.captionRect.y)
        XCTAssertGreaterThan(white.captionRect.width, white.dateRect.width)

        // 매트 블랙 스타일: 크기는 같고 색상만 반전
        let matte = GalleryPrintLayout.make(photoWidth: 3024, photoHeight: 4032, style: .matteBlack, hasCaption: true)
        XCTAssertEqual(matte.outputWidth, white.outputWidth)
        XCTAssertEqual(matte.outputHeight, white.outputHeight)
        XCTAssertEqual(matte.backgroundColorHex, 0x111113)
        XCTAssertEqual(matte.inkColorHex, 0xF4F1EA)
        XCTAssertEqual(matte.subInkColorHex, 0x9A9C9F)
        XCTAssertEqual(GalleryPrintFrameStyle.white.displayTitle, "화이트")
        XCTAssertEqual(GalleryPrintFrameStyle.matteBlack.displayTitle, "매트 블랙")
        XCTAssertEqual(GalleryPrintFrameStyle.allCases, [.white, .matteBlack])

        // 문구 없음 → 하단 여백 축소 및 캡션 영역 0
        let noCaption = GalleryPrintLayout.make(photoWidth: 3024, photoHeight: 4032, style: .white, hasCaption: false)
        XCTAssertLessThan(noCaption.footerHeight, white.footerHeight)
        XCTAssertLessThan(noCaption.outputHeight, white.outputHeight)
        XCTAssertEqual(noCaption.captionRect.height, 0)
        XCTAssertFalse(noCaption.hasCaption)

        // 작은 이미지에서도 경계 이탈 없음
        let small = GalleryPrintLayout.make(photoWidth: 640, photoHeight: 480, style: .matteBlack, hasCaption: true)
        XCTAssertGreaterThanOrEqual(small.border, 18)
        XCTAssertGreaterThanOrEqual(small.footerHeight, 64)
        XCTAssertEqual(small.outputWidth, 640 + small.border * 2)
        XCTAssertEqual(small.outputHeight, small.border + 480 + small.footerHeight + small.border)
        XCTAssertGreaterThan(small.brandRect.width, 0)
        XCTAssertGreaterThan(small.specRect.width, 0)
        XCTAssertGreaterThan(small.dateRect.width, 0)
        for rect in [small.redDotRect, small.brandRect, small.specRect, small.dateRect, small.captionRect] {
            XCTAssertGreaterThanOrEqual(rect.x, 0)
            XCTAssertGreaterThanOrEqual(rect.y, small.footerRect.y)
            XCTAssertLessThanOrEqual(rect.maxX, small.outputWidth)
            XCTAssertLessThanOrEqual(rect.maxY, small.outputHeight)
            XCTAssertLessThanOrEqual(rect.maxY, small.footerRect.maxY)
        }
        XCTAssertLessThan(small.specRect.maxY, small.captionRect.y)
    }

    func testPolaroidInstantFrameLayoutAndMetadata() {
        let layout = PolaroidFrameLayout.make(photoWidth: 3000, photoHeight: 3000, hasCaption: false)
        XCTAssertEqual(layout.sideBorder, 195)
        XCTAssertEqual(layout.topBorder, 195)
        XCTAssertEqual(layout.bottomBorder, 605)
        XCTAssertEqual(layout.outputWidth, 3390)
        XCTAssertEqual(layout.outputHeight, 3800)
        XCTAssertEqual(layout.photoRect, PixelRect(x: 195, y: 195, width: 3000, height: 3000))
        XCTAssertEqual(layout.bottomRect, PixelRect(x: 195, y: 3195, width: 3000, height: 605))
        XCTAssertEqual(layout.backgroundColorHex, 0xF7F4EA)
        XCTAssertEqual(layout.captionRect.height, 0)
        XCTAssertGreaterThan(layout.bottomBorder, layout.topBorder * 2)
        for rect in [layout.brandRect, layout.dateRect, layout.captionRect] {
            XCTAssertGreaterThanOrEqual(rect.x, layout.bottomRect.x)
            XCTAssertGreaterThanOrEqual(rect.y, layout.bottomRect.y)
            XCTAssertLessThanOrEqual(rect.maxX, layout.bottomRect.maxX)
            XCTAssertLessThanOrEqual(rect.maxY, layout.bottomRect.maxY)
        }
        XCTAssertLessThanOrEqual(layout.brandRect.maxX, layout.dateRect.x)
        XCTAssertGreaterThan(layout.dateRect.width, 0)

        let captioned = PolaroidFrameLayout.make(photoWidth: 3000, photoHeight: 3000, hasCaption: true)
        XCTAssertGreaterThan(captioned.bottomBorder, layout.bottomBorder)
        XCTAssertGreaterThan(captioned.captionRect.height, 0)
        XCTAssertGreaterThan(captioned.captionRect.y, captioned.brandRect.maxY)
        XCTAssertLessThanOrEqual(captioned.captionRect.maxY, captioned.bottomRect.maxY)
        XCTAssertEqual(captioned.photoRect, layout.photoRect)

        let calendar = makeCalendar()
        let date = makeExactDate(year: 2026, month: 12, day: 18, hour: 21, minute: 3, calendar: calendar)
        let metadata = PolaroidFrameMetadata.make(caption: "  부산  ", date: date, calendar: calendar)
        XCTAssertEqual(metadata.brandLabel, "POLAROID SX-70")
        XCTAssertEqual(metadata.caption, "부산")
        XCTAssertEqual(metadata.dateText, "2026.12.18")

        // 설정의 즉석 프레임 토글과 오버레이 매핑
        var settings = RetroSettings()
        settings.apply(filmLook: .polaroidSX70)
        XCTAssertTrue(settings.polaroidFrameEnabled)
        XCTAssertTrue(settings.overlayStampEnabled)
        settings.overlayStampEnabled = false
        XCTAssertFalse(settings.polaroidFrameEnabled)
        XCTAssertTrue(settings.leicaWatermarkEnabled)
        settings.overlayStampEnabled = true
        XCTAssertTrue(settings.polaroidFrameEnabled)
    }

    func testPhotoBoothLayout2x2And1x4Coordinates() {
        XCTAssertEqual(PhotoBoothLayoutMode.allCases, [.grid2x2, .strip1x4])
        XCTAssertEqual(PhotoBoothLayoutMode.grid2x2.columns, 2)
        XCTAssertEqual(PhotoBoothLayoutMode.grid2x2.rows, 2)
        XCTAssertEqual(PhotoBoothLayoutMode.strip1x4.columns, 1)
        XCTAssertEqual(PhotoBoothLayoutMode.strip1x4.rows, 4)
        XCTAssertEqual(PhotoBoothLayoutMode.grid2x2.cellCount, 4)
        XCTAssertEqual(PhotoBoothLayoutMode.grid2x2.next, .strip1x4)
        XCTAssertEqual(PhotoBoothLayoutMode.strip1x4.next, .grid2x2)
        XCTAssertEqual(PhotoBoothLayoutMode.grid2x2.displayTitle, "2×2")
        XCTAssertEqual(PhotoBoothLayoutMode.strip1x4.displayTitle, "1×4 스트립")

        // 2×2 레이아웃 (1080×1350 셀)
        let grid = PhotoBoothLayout.make(mode: .grid2x2, style: .white, cellWidth: 1080, cellHeight: 1350, hasCaption: true)
        XCTAssertEqual(grid.outerPadding, 59)
        XCTAssertEqual(grid.gutter, 32)
        XCTAssertEqual(grid.footerHeight, 171)
        XCTAssertEqual(grid.outputWidth, 2310)
        XCTAssertEqual(grid.outputHeight, 3021)
        XCTAssertEqual(grid.cellRects.count, 4)
        XCTAssertEqual(grid.cellRects[0], PixelRect(x: 59, y: 59, width: 1080, height: 1350))
        XCTAssertEqual(grid.cellRects[1], PixelRect(x: 1171, y: 59, width: 1080, height: 1350))
        XCTAssertEqual(grid.cellRects[2], PixelRect(x: 59, y: 1441, width: 1080, height: 1350))
        XCTAssertEqual(grid.cellRects[3], PixelRect(x: 1171, y: 1441, width: 1080, height: 1350))
        XCTAssertEqual(grid.footerRect, PixelRect(x: 59, y: 2791, width: 2192, height: 171))
        XCTAssertEqual(grid.backgroundColorHex, 0xF6F3EC)
        XCTAssertEqual(grid.inkHex, 0x17181A)

        // 모든 셀이 경계 안에 있고 서로 겹치지 않는다.
        for rect in grid.cellRects {
            XCTAssertGreaterThanOrEqual(rect.x, grid.outerPadding)
            XCTAssertGreaterThanOrEqual(rect.y, grid.outerPadding)
            XCTAssertLessThanOrEqual(rect.maxX, grid.outputWidth - grid.outerPadding)
            XCTAssertLessThanOrEqual(rect.maxY, grid.footerRect.y)
        }
        for i in 0..<grid.cellRects.count {
            for j in (i + 1)..<grid.cellRects.count {
                let a = grid.cellRects[i]
                let b = grid.cellRects[j]
                let overlaps = a.x < b.maxX && b.x < a.maxX && a.y < b.maxY && b.y < a.maxY
                XCTAssertFalse(overlaps, "cell \(i) overlaps \(j)")
            }
        }
        XCTAssertGreaterThan(grid.dateRect.width, 0)
        XCTAssertGreaterThan(grid.captionRect.width, 0)
        XCTAssertGreaterThan(grid.dateRect.height, 0)
        XCTAssertGreaterThan(grid.captionRect.height, 0)
        XCTAssertGreaterThanOrEqual(grid.dateRect.y, grid.footerRect.y)
        XCTAssertLessThanOrEqual(grid.dateRect.maxY, grid.footerRect.maxY)
        XCTAssertLessThanOrEqual(grid.captionRect.maxY, grid.footerRect.maxY)
        XCTAssertLessThanOrEqual(grid.captionRect.maxX, grid.outputWidth - grid.outerPadding)
        XCTAssertGreaterThan(grid.captionRect.x, grid.dateRect.maxX)

        // 1×4 스트립 레이아웃
        let strip = PhotoBoothLayout.make(mode: .strip1x4, style: .matteBlack, cellWidth: 1080, cellHeight: 1350, hasCaption: true)
        XCTAssertEqual(strip.cellRects.count, 4)
        XCTAssertEqual(strip.outputWidth, 1198)
        XCTAssertEqual(strip.outputHeight, 5785)
        XCTAssertGreaterThan(strip.outputHeight, strip.outputWidth * 4)
        let expectedY = [59, 1441, 2823, 4205]
        for (index, rect) in strip.cellRects.enumerated() {
            XCTAssertEqual(rect.x, 59)
            XCTAssertEqual(rect.y, expectedY[index])
            XCTAssertEqual(rect.width, 1080)
            XCTAssertEqual(rect.height, 1350)
            XCTAssertLessThanOrEqual(rect.maxY, strip.footerRect.y)
        }
        for i in 0..<strip.cellRects.count - 1 {
            XCTAssertLessThan(strip.cellRects[i].maxY, strip.cellRects[i + 1].y)
        }
        XCTAssertEqual(strip.backgroundColorHex, 0x111113)
        XCTAssertEqual(strip.inkHex, 0xF4F1EA)
        XCTAssertGreaterThanOrEqual(strip.dateRect.y, strip.footerRect.y)
        XCTAssertLessThanOrEqual(strip.captionRect.maxY, strip.footerRect.maxY)
        XCTAssertGreaterThan(strip.captionRect.x, strip.dateRect.maxX)

        // 문구 없음 → 푸터 축소
        let noCaption = PhotoBoothLayout.make(mode: .grid2x2, style: .white, cellWidth: 1080, cellHeight: 1350, hasCaption: false)
        XCTAssertLessThan(noCaption.footerHeight, grid.footerHeight)
        XCTAssertEqual(noCaption.captionRect.height, 0)
        XCTAssertEqual(noCaption.cellRects, grid.cellRects)

        // 메타데이터
        let calendar = makeCalendar()
        let date = makeExactDate(year: 2026, month: 12, day: 18, hour: 21, minute: 3, calendar: calendar)
        let metadata = PhotoBoothMetadata.make(date: date, caption: "  부산  ", look: .canonPortrait, calendar: calendar)
        XCTAssertEqual(metadata.dateText, "2026.12.18")
        XCTAssertEqual(metadata.caption, "부산")
        XCTAssertEqual(metadata.lookTitle, "캐논 웜")
        XCTAssertEqual(metadata.dateLine, "2026.12.18 · 캐논 웜")
    }

    func testCamcorderTimecodeOverlayAndVideoRecipe() {
        XCTAssertEqual(CaptureMode.allCases, [.photo, .video])
        XCTAssertEqual(CaptureMode.photo.displayTitle, "PHOTO")
        XCTAssertEqual(CaptureMode.video.displayTitle, "VIDEO")
        XCTAssertEqual(CaptureMode.photo.koreanTitle, "사진")
        XCTAssertEqual(CaptureMode.video.koreanTitle, "동영상")
        XCTAssertFalse(CaptureMode.photo.symbolName.isEmpty)
        XCTAssertFalse(CaptureMode.video.symbolName.isEmpty)
        XCTAssertEqual(CaptureMode.photo.next, .video)
        XCTAssertEqual(CaptureMode.video.next, .photo)

        // REC 타임코드
        XCTAssertEqual(CamcorderTimecode.format(seconds: 0), "00:00")
        XCTAssertEqual(CamcorderTimecode.format(seconds: 0.9), "00:00")
        XCTAssertEqual(CamcorderTimecode.format(seconds: 5), "00:05")
        XCTAssertEqual(CamcorderTimecode.format(seconds: 65), "01:05")
        XCTAssertEqual(CamcorderTimecode.format(seconds: 599), "09:59")
        XCTAssertEqual(CamcorderTimecode.format(seconds: 600), "10:00")
        XCTAssertEqual(CamcorderTimecode.format(seconds: 3599), "59:59")
        XCTAssertEqual(CamcorderTimecode.format(seconds: 3600), "1:00:00")
        XCTAssertEqual(CamcorderTimecode.format(seconds: 3661), "1:01:01")
        XCTAssertEqual(CamcorderTimecode.format(seconds: -10), "00:00")
        XCTAssertEqual(CamcorderTimecode.format(seconds: .nan), "00:00")
        XCTAssertEqual(CamcorderTimecode.recLabel(seconds: 7), "REC 00:07")
        XCTAssertEqual(CamcorderTimecode.recLabel(seconds: 125), "REC 02:05")

        // 90s 캠코더 날짜/시각 오버레이
        let calendar = makeCalendar()
        let evening = makeExactDate(year: 2026, month: 12, day: 18, hour: 21, minute: 3, second: 5, calendar: calendar)
        XCTAssertEqual(CamcorderOverlayFormatter.dateText(for: evening, calendar: calendar), "DEC. 18 2026")
        XCTAssertEqual(CamcorderOverlayFormatter.clockText(for: evening, calendar: calendar), "PM 9:03:05")
        XCTAssertEqual(CamcorderOverlayFormatter.overlayLines(for: evening, calendar: calendar), ["PM 9:03:05", "DEC. 18 2026"])
        let midnight = makeExactDate(year: 2026, month: 1, day: 5, hour: 0, minute: 5, second: 0, calendar: calendar)
        XCTAssertEqual(CamcorderOverlayFormatter.dateText(for: midnight, calendar: calendar), "JAN. 05 2026")
        XCTAssertEqual(CamcorderOverlayFormatter.clockText(for: midnight, calendar: calendar), "AM 12:05:00")
        let noon = makeExactDate(year: 2026, month: 7, day: 4, hour: 12, minute: 0, second: 0, calendar: calendar)
        XCTAssertEqual(CamcorderOverlayFormatter.dateText(for: noon, calendar: calendar), "JUL. 04 2026")
        XCTAssertEqual(CamcorderOverlayFormatter.clockText(for: noon, calendar: calendar), "PM 12:00:00")

        // 동영상 후처리 레시피
        var settings = RetroSettings()
        settings.apply(filmLook: .contaxT2)
        settings.ccdGrainStrength = 0.7
        settings.ccdVignetteStrength = 0.3
        settings.exposureEV = 0.33
        settings.camcorderOverlayEnabled = true
        let recipe = VideoGradeRecipe.make(settings: settings, timestamp: evening, calendar: calendar)
        XCTAssertEqual(recipe.look, .contaxT2)
        XCTAssertEqual(recipe.filterID, "CONTAX-T2")
        XCTAssertEqual(recipe.intensity, 1.0, accuracy: 0.0001)
        XCTAssertEqual(recipe.grainStrength, 0.7, accuracy: 0.0001)
        XCTAssertEqual(recipe.vignetteStrength, 0.3, accuracy: 0.0001)
        XCTAssertEqual(recipe.exposureEV, 0.33, accuracy: 0.0001)
        XCTAssertTrue(recipe.camcorderOverlayEnabled)
        XCTAssertEqual(recipe.overlayLines, ["PM 9:03:05", "DEC. 18 2026"])
        XCTAssertEqual(recipe.filterParameters().id, "CONTAX-T2")
        XCTAssertEqual(recipe.filterParameters().exposureEV, 0.33, accuracy: 0.0001)

        settings.camcorderOverlayEnabled = false
        let noOverlay = VideoGradeRecipe.make(settings: settings, timestamp: evening, calendar: calendar)
        XCTAssertFalse(noOverlay.camcorderOverlayEnabled)
        XCTAssertTrue(noOverlay.overlayLines.isEmpty)

        // 새 설정 필드 Codable 왕복
        settings.apply(filmLook: .fujiX100)
        settings.captureMode = .video
        settings.canonPreset = .ixy
        settings.nikonPreset = .vivid
        settings.fujiPreset = .x100
        settings.polaroidFrameEnabled = false
        if let data = try? JSONEncoder().encode(settings),
           let decoded = try? JSONDecoder().decode(RetroSettings.self, from: data) {
            XCTAssertEqual(decoded, settings)
            XCTAssertEqual(decoded.captureMode, .video)
            XCTAssertEqual(decoded.canonPreset, .ixy)
            XCTAssertEqual(decoded.nikonPreset, .vivid)
            XCTAssertEqual(decoded.fujiPreset, .x100)
            XCTAssertFalse(decoded.camcorderOverlayEnabled)
            XCTAssertFalse(decoded.polaroidFrameEnabled)
        } else {
            XCTFail("RetroSettings Codable 왕복 실패")
        }
    }

    func testCameraBrandThemesAndRealtimeSettingsMapping() {
        XCTAssertEqual(CameraBrandTheme.allCases.count, 10)
        XCTAssertEqual(Set(CameraBrandTheme.allCases.map { $0.rawValue }).count, 10)
        XCTAssertEqual(Set(CameraBrandTheme.allCases.map { $0.accentHex }).count, 10)

        XCTAssertEqual(CameraBrandTheme.leica.brandName, "LEICA M")
        XCTAssertTrue(CameraBrandTheme.canon.brandName.contains("CANON"))
        XCTAssertTrue(CameraBrandTheme.nikon.brandName.contains("NIKON"))
        XCTAssertEqual(CameraBrandTheme.fuji.brandName, "FUJIFILM")
        XCTAssertEqual(CameraBrandTheme.fujiX100.brandName, "FUJIFILM X100")
        XCTAssertEqual(CameraBrandTheme.kodak.brandName, "KODAK")
        XCTAssertEqual(CameraBrandTheme.retroCCD.brandName, "CCD 2004")
        XCTAssertEqual(CameraBrandTheme.hasselblad.brandName, "HASSELBLAD 500C/M")
        XCTAssertEqual(CameraBrandTheme.contax.brandName, "CONTAX T2")
        XCTAssertEqual(CameraBrandTheme.polaroid.brandName, "POLAROID SX-70")
        for theme in CameraBrandTheme.allCases {
            XCTAssertFalse(theme.shortBadge.isEmpty, "\(theme)")
        }

        // 라이카: 매트 블랙 바디 + 앰버/오렌지 LCD + 레드 닷
        XCTAssertEqual(CameraBrandTheme.leica.bodyHex, 0x0B0B0C)
        XCTAssertEqual(CameraBrandTheme.leica.lcdAccentHex, 0xFF8A1E)
        XCTAssertEqual(CameraBrandTheme.leica.pointHex, 0xD92B2B)
        XCTAssertFalse(CameraBrandTheme.leica.isLightLCDPanel)

        // 캐논: 화이트/실버 LCD + 레드 링 포인트
        XCTAssertTrue(CameraBrandTheme.canon.isLightLCDPanel)
        XCTAssertTrue(CameraBrandTheme.canon.usesRedRingAccent)
        XCTAssertEqual(CameraBrandTheme.canon.lcdPrimaryHex, 0x1B1C1E)
        XCTAssertEqual(CameraBrandTheme.canon.accentHex, 0xE0281E)

        // 니콘: 딥 차콜 + 민트/그린 LCD + 옐로우 스트라이프
        XCTAssertTrue(CameraBrandTheme.nikon.usesYellowStripe)
        XCTAssertEqual(CameraBrandTheme.nikon.lcdPrimaryHex, 0xA8FFD7)
        XCTAssertEqual(CameraBrandTheme.nikon.accentHex, 0xFFD400)
        XCTAssertFalse(CameraBrandTheme.nikon.isLightLCDPanel)

        // 후지 / 코닥 / Y2K CCD
        XCTAssertEqual(CameraBrandTheme.fuji.accentHex, 0x2FBF8F)
        XCTAssertEqual(CameraBrandTheme.kodak.accentHex, 0xFFC928)
        XCTAssertEqual(CameraBrandTheme.retroCCD.accentHex, 0x5BC8FF)
        XCTAssertTrue(CameraBrandTheme.fujiX100.usesEmeraldFilmWindow)
        XCTAssertTrue(CameraBrandTheme.fujiX100.usesChromeBezel)

        // 개성 카메라 테마
        XCTAssertTrue(CameraBrandTheme.hasselblad.usesWaistLevelSquareFinder)
        XCTAssertTrue(CameraBrandTheme.hasselblad.usesChromeBezel)
        XCTAssertEqual(CameraBrandTheme.hasselblad.accentHex, 0x4FBF8F)
        XCTAssertEqual(CameraBrandTheme.contax.accentHex, 0x3F7BFF)
        XCTAssertTrue(CameraBrandTheme.contax.usesChromeBezel)
        XCTAssertTrue(CameraBrandTheme.polaroid.usesInstantWhiteFrame)
        XCTAssertTrue(CameraBrandTheme.polaroid.usesChromeBezel)

        // 필름 룩/바디 선택에 따라 설정의 브랜드 테마가 실시간으로 바뀐다.
        var settings = RetroSettings()
        settings.apply(filmLook: .canonPortrait)
        XCTAssertEqual(settings.brandTheme, .canon)
        XCTAssertEqual(settings.bodyMode, .canon)
        XCTAssertEqual(settings.aspectRatio, .r4x3)
        settings.apply(filmLook: .nikonClassic)
        XCTAssertEqual(settings.brandTheme, .nikon)
        XCTAssertEqual(settings.aspectRatio, .r3x2)
        settings.apply(filmLook: .fujiX100)
        XCTAssertEqual(settings.brandTheme, .fujiX100)
        XCTAssertEqual(settings.fujiPreset, .x100)
        settings.apply(filmLook: .hasselblad500)
        XCTAssertEqual(settings.brandTheme, .hasselblad)
        XCTAssertEqual(settings.aspectRatio, .r1x1)
        XCTAssertEqual(settings.summaryText(), "HASSELBLAD · 500C/M · 1:1 · EV 0.0")
        settings.apply(filmLook: .contaxT2)
        XCTAssertEqual(settings.brandTheme, .contax)
        XCTAssertEqual(settings.summaryText(), "CONTAX · T2 · 3:2 · EV 0.0")
        settings.apply(filmLook: .polaroidSX70)
        XCTAssertEqual(settings.brandTheme, .polaroid)
        XCTAssertEqual(settings.aspectRatio, .r1x1)
        XCTAssertEqual(settings.summaryText(), "POLAROID · SX-70 · 1:1 · EV 0.0")
        settings.apply(filmLook: .kodakGold200)
        XCTAssertEqual(settings.brandTheme, .kodak)
        XCTAssertEqual(settings.summaryText(), "KODAK · 골드 200 · 3:2 · EV 0.0")
        settings.apply(filmLook: .canonIXY)
        XCTAssertEqual(settings.summaryText(), "CANON · 캐논 IXY · 4:3 · EV 0.0")

        // 신규 바디의 상단 LCD 기본 조리개/ISO와 바디 표기
        settings.apply(filmLook: .canonPortrait)
        let canonReadout = FakeExposureMeter.readout(for: settings)
        XCTAssertEqual(canonReadout.bodyBadgeText, "CANON EOS")
        XCTAssertEqual(canonReadout.apertureText, "F2.8")
        XCTAssertEqual(canonReadout.isoText, "ISO 100")
        settings.apply(filmLook: .nikonVivid)
        let nikonReadout = FakeExposureMeter.readout(for: settings)
        XCTAssertEqual(nikonReadout.bodyBadgeText, "NIKON FM")
        XCTAssertEqual(nikonReadout.apertureText, "F2.0")
        XCTAssertEqual(nikonReadout.isoText, "ISO 200")
        settings.apply(filmLook: .fujiX100)
        let x100Readout = FakeExposureMeter.readout(for: settings)
        XCTAssertEqual(x100Readout.bodyBadgeText, "FUJIFILM")
        XCTAssertEqual(x100Readout.apertureText, "F2.0")
        XCTAssertEqual(x100Readout.isoText, "ISO 400")
        settings.apply(filmLook: .polaroidSX70)
        XCTAssertEqual(FakeExposureMeter.readout(for: settings).bodyBadgeText, "POLAROID SX-70")
    }

    func testBrandSkinTokensCoverEveryTheme() {
        for theme in CameraBrandTheme.allCases {
            XCTAssertFalse(theme.modelBadge.isEmpty, "\(theme)")
            XCTAssertFalse(theme.shortModel.isEmpty, "\(theme)")
            XCTAssertFalse(theme.plateSubtitle.isEmpty, "\(theme)")
        }
        XCTAssertEqual(CameraBrandTheme.leica.modelBadge, "LEICA M6")
        XCTAssertEqual(CameraBrandTheme.canon.modelBadge, "CANON AE-1")
        XCTAssertEqual(CameraBrandTheme.nikon.modelBadge, "NIKON FM2")
        XCTAssertEqual(CameraBrandTheme.hasselblad.modelBadge, "HASSELBLAD 500C/M")
        XCTAssertEqual(CameraBrandTheme.contax.modelBadge, "CONTAX T2")
        XCTAssertEqual(CameraBrandTheme.polaroid.modelBadge, "POLAROID SX-70")
        XCTAssertEqual(CameraBrandTheme.fujiX100.modelBadge, "FUJI X100")
        XCTAssertEqual(CameraBrandTheme.kodak.modelBadge, "KODAK GOLD 200")
        XCTAssertEqual(CameraBrandTheme.retroCCD.modelBadge, "CCD 2004")
        XCTAssertEqual(CameraBrandTheme.leica.shortModel, "M6")
        XCTAssertEqual(CameraBrandTheme.canon.shortModel, "AE-1")
        XCTAssertEqual(CameraBrandTheme.nikon.shortModel, "FM2")
        XCTAssertEqual(CameraBrandTheme.polaroid.shortModel, "SX-70")

        XCTAssertEqual(CameraBrandTheme.leica.bodySkin, .blackLeather)
        XCTAssertEqual(CameraBrandTheme.canon.bodySkin, .silverChrome)
        XCTAssertEqual(CameraBrandTheme.contax.bodySkin, .champagneTitanium)
        XCTAssertEqual(CameraBrandTheme.polaroid.bodySkin, .brownLeather)
        XCTAssertEqual(CameraBrandTheme.nikon.bodySkin, .gunmetalTitanium)
        XCTAssertEqual(CameraBrandTheme.canon.stripeStyle, .canonRed)
        XCTAssertEqual(CameraBrandTheme.nikon.stripeStyle, .nikonYellow)
        XCTAssertEqual(CameraBrandTheme.polaroid.stripeStyle, .polaroidRainbow)
        XCTAssertEqual(CameraBrandTheme.polaroid.shutterStyle, .polaroidRed)
        XCTAssertEqual(CameraBrandTheme.canon.shutterStyle, .canonRedRing)
        XCTAssertEqual(CameraBrandTheme.canon.finderGuide, .canonAeScale)
        XCTAssertEqual(CameraBrandTheme.nikon.finderGuide, .nikonSplitMeter)
        XCTAssertEqual(CameraBrandTheme.leica.finderGuide, .leicaRangefinder)
        XCTAssertEqual(CameraBrandTheme.hasselblad.finderGuide, .hasselbladWaistLevel)

        XCTAssertTrue(CameraBrandTheme.leica.bodySkin.usesLeatherTexture)
        XCTAssertTrue(CameraBrandTheme.polaroid.bodySkin.usesLeatherTexture)
        XCTAssertTrue(CameraBrandTheme.canon.bodySkin.usesBrushedMetal)
        XCTAssertTrue(CameraBrandTheme.contax.bodySkin.usesBrushedMetal)
        XCTAssertFalse(CameraBrandTheme.leica.bodySkin.usesBrushedMetal)
        XCTAssertTrue(CameraBrandTheme.canon.isLightPlate)
        XCTAssertTrue(CameraBrandTheme.contax.isLightPlate)
        XCTAssertFalse(CameraBrandTheme.leica.isLightPlate)
        XCTAssertEqual(Set(CameraBrandTheme.allCases.map { $0.modelBadge }).count, 10)
        XCTAssertEqual(Set(CameraBrandTheme.allCases.map { $0.finderGuide }).count, 9)
        XCTAssertEqual(Set(CameraBrandTheme.allCases.map { $0.stripeStyle }).count, 9)
        XCTAssertEqual(Set(CameraBrandTheme.allCases.map { "\($0.bodySkin.rawValue)|\($0.stripeStyle.rawValue)" }).count, 10)

        XCTAssertEqual(BodyMode.canon.dialTitle, "CANON AE-1")
        XCTAssertEqual(BodyMode.nikon.dialTitle, "NIKON FM2")
        XCTAssertEqual(BodyMode.leica.dialTitle, "LEICA M6")
        XCTAssertEqual(BodyMode.hasselblad.dialTitle, "HB 500C/M")
        XCTAssertEqual(BodyMode.polaroid.brandTheme, .polaroid)
        XCTAssertEqual(BodyMode.polaroid.brandTheme.shutterStyle, .polaroidRed)
        var s = RetroSettings()
        s.setBodyMode(.canon)
        XCTAssertEqual(s.brandTheme.modelBadge, "CANON AE-1")
        XCTAssertEqual(s.brandTheme.bodySkin, .silverChrome)
    }

    func testFilmRollStoreSaveReloadFavoriteFilterAndDelete() throws {
        let fm = FileManager.default
        let base = fm.temporaryDirectory.appendingPathComponent("RetroLeicaCamTests-\(UUID().uuidString)", isDirectory: true)
        defer { try? fm.removeItem(at: base) }

        let store = FilmRollStore(directory: base, fileManager: fm)
        XCTAssertTrue(store.items.isEmpty)
        XCTAssertTrue(store.reload().isEmpty)

        var settings = RetroSettings()
        settings.apply(filmLook: .nikonClassic)
        settings.zoomLevel = .x4
        let metadata = FilmRollMetadata.make(settings: settings, caption: "첫 컷")
        XCTAssertEqual(metadata.lookID, "NIKON-classic")
        XCTAssertEqual(metadata.lookName, "니콘 클래식")
        XCTAssertEqual(metadata.lensName, "TELEPHOTO 100 f/2.8")
        XCTAssertEqual(metadata.focalLengthMM, 100)
        XCTAssertEqual(metadata.filterName, "니콘 클래식")
        XCTAssertEqual(metadata.presetCode, "NIKON-classic")
        XCTAssertFalse(metadata.apertureLabel.isEmpty)
        XCTAssertFalse(metadata.shutterLabel.isEmpty)
        XCTAssertFalse(metadata.isoLabel.isEmpty)
        XCTAssertEqual(metadata.caption, "첫 컷")

        let calendar = makeCalendar()
        let date1 = makeExactDate(year: 2026, month: 12, day: 18, hour: 10, minute: 0, calendar: calendar)
        let date2 = makeExactDate(year: 2026, month: 12, day: 18, hour: 11, minute: 0, calendar: calendar)
        let date3 = makeExactDate(year: 2026, month: 12, day: 18, hour: 12, minute: 0, calendar: calendar)

        let photoData1 = Data([0x01, 0x02, 0x03, 0x04])
        let thumbData1 = Data([0x0A, 0x0B])
        let first = try store.addPhoto(imageData: photoData1, thumbnailData: thumbData1, metadata: metadata, createdAt: date1)
        XCTAssertEqual(first.kind, .photo)
        XCTAssertFalse(first.isFavorite)
        XCTAssertTrue(first.fileName.hasSuffix(".jpg"))
        XCTAssertTrue(first.thumbnailFileName.hasSuffix(".jpg"))
        XCTAssertEqual(store.items.count, 1)
        XCTAssertEqual(try Data(contentsOf: store.imageURL(for: first)), photoData1)
        XCTAssertEqual(try Data(contentsOf: store.thumbnailURL(for: first)), thumbData1)
        XCTAssertTrue(fm.fileExists(atPath: store.indexURL.path))
        XCTAssertEqual(store.imageData(for: first), photoData1)
        XCTAssertTrue(first.specCaption.contains("100mm"))

        let second = try store.addPhoto(imageData: Data([0x05, 0x06]), metadata: metadata, createdAt: date2)
        XCTAssertEqual(store.items.map { $0.id }, [second.id, first.id])

        // 새 인스턴스로 다시 읽어도 순서·메타데이터가 그대로 복원된다.
        let reloaded = FilmRollStore(directory: base, fileManager: fm)
        XCTAssertEqual(reloaded.items.map { $0.id }, [second.id, first.id])
        XCTAssertEqual(reloaded.item(withID: first.id), first)
        XCTAssertEqual(reloaded.item(withID: first.id)?.focalLengthMM, 100)
        XCTAssertEqual(reloaded.item(withID: first.id)?.filterName, "니콘 클래식")
        XCTAssertEqual(reloaded.item(withID: first.id)?.apertureLabel, metadata.apertureLabel)

        // 동영상 항목 추가
        let rawVideo = base.appendingPathComponent("raw.mov")
        try Data([0xAA, 0xBB, 0xCC]).write(to: rawVideo)
        let videoThumb = Data([0x11, 0x22])
        let video = try reloaded.addVideo(
            videoURL: rawVideo,
            thumbnailData: videoThumb,
            metadata: metadata,
            durationSeconds: 12.5,
            createdAt: date3
        )
        XCTAssertEqual(video.kind, .video)
        XCTAssertEqual(video.durationSeconds!, 12.5, accuracy: 0.0001)
        XCTAssertEqual(reloaded.items.first?.id, video.id)
        XCTAssertEqual(try Data(contentsOf: reloaded.imageURL(for: video)), Data([0xAA, 0xBB, 0xCC]))
        XCTAssertEqual(try Data(contentsOf: reloaded.thumbnailURL(for: video)), videoThumb)

        // ★ 베스트 토글 · 필터
        XCTAssertEqual(reloaded.filtered(favoritesOnly: true).count, 0)
        let starred = reloaded.toggleFavorite(id: first.id)
        XCTAssertTrue(starred?.isFavorite ?? false)
        XCTAssertEqual(reloaded.filtered(favoritesOnly: true).map { $0.id }, [first.id])
        XCTAssertEqual(reloaded.filtered(favoritesOnly: false).count, 3)
        XCTAssertNil(reloaded.toggleFavorite(id: UUID()))

        let reloadedAgain = FilmRollStore(directory: base, fileManager: fm)
        XCTAssertEqual(reloadedAgain.filtered(favoritesOnly: true).map { $0.id }, [first.id])
        XCTAssertTrue(reloadedAgain.item(withID: first.id)?.isFavorite ?? false)
        let unstarred = reloadedAgain.toggleFavorite(id: first.id)
        XCTAssertFalse(unstarred?.isFavorite ?? true)
        XCTAssertTrue(reloadedAgain.filtered(favoritesOnly: true).isEmpty)

        // 삭제 — 인덱스와 파일이 함께 제거된다.
        let photoFileBefore = reloadedAgain.imageURL(for: second)
        let thumbFileBefore = reloadedAgain.thumbnailURL(for: second)
        XCTAssertTrue(fm.fileExists(atPath: photoFileBefore.path))
        XCTAssertTrue(reloadedAgain.delete(id: second.id))
        XCTAssertFalse(fm.fileExists(atPath: photoFileBefore.path))
        XCTAssertFalse(fm.fileExists(atPath: thumbFileBefore.path))
        XCTAssertEqual(reloadedAgain.items.count, 2)
        XCTAssertNil(reloadedAgain.item(withID: second.id))
        XCTAssertFalse(reloadedAgain.delete(id: second.id))

        // 전체 삭제 후 빈 상태 확인
        XCTAssertTrue(reloadedAgain.delete(id: video.id))
        XCTAssertTrue(reloadedAgain.delete(id: first.id))
        XCTAssertTrue(reloadedAgain.items.isEmpty)
        XCTAssertTrue(FilmRollStore(directory: base, fileManager: fm).items.isEmpty)

        // 설정 변경 후 메타데이터 팩토리는 현재 룩/스펙을 따른다.
        var canonSettings = RetroSettings()
        canonSettings.apply(filmLook: .canonIXY)
        canonSettings.zoomLevel = .x2
        let canonMeta = FilmRollMetadata.make(settings: canonSettings)
        XCTAssertEqual(canonMeta.lookID, "CANON-ixy")
        XCTAssertEqual(canonMeta.lookName, "캐논 IXY")
        XCTAssertEqual(canonMeta.focalLengthMM, 48)
        XCTAssertEqual(canonMeta.filterName, "캐논 IXY")
    }

    func testShutterSoundWAVHeaderProfilesAndDialClick() {
        // 설정 기본값 및 Codable
        XCTAssertTrue(RetroSettings().soundEffectsEnabled)
        var settings = RetroSettings()
        settings.soundEffectsEnabled = false
        if let data = try? JSONEncoder().encode(settings),
           let decoded = try? JSONDecoder().decode(RetroSettings.self, from: data) {
            XCTAssertFalse(decoded.soundEffectsEnabled)
            XCTAssertEqual(decoded, settings)
        } else {
            XCTFail("RetroSettings soundEffectsEnabled Codable 왕복 실패")
        }

        // 브랜드별 셔터 프로파일 매핑
        let leica = ShutterSoundCatalog.profile(for: .leica)
        XCTAssertEqual(leica.style, .clothShutter)
        XCTAssertEqual(leica.displayName, "tchak")
        XCTAssertEqual(leica.impactCount, 2)
        XCTAssertFalse(leica.hasMotor)

        for theme in [CameraBrandTheme.canon, .nikon, .fuji, .fujiX100, .contax, .kodak] {
            let profile = ShutterSoundCatalog.profile(for: theme)
            XCTAssertEqual(profile.style, .metalSLR, "\(theme)")
            XCTAssertEqual(profile.displayName, "ka-chak")
            XCTAssertEqual(profile.impactCount, 2)
            XCTAssertFalse(profile.hasMotor)
        }

        let hasselblad = ShutterSoundCatalog.profile(for: .hasselblad)
        XCTAssertEqual(hasselblad.style, .mediumFormatLeaf)
        XCTAssertEqual(hasselblad.displayName, "klunk")
        XCTAssertGreaterThanOrEqual(hasselblad.impactCount, 2)
        XCTAssertFalse(hasselblad.hasMotor)
        XCTAssertGreaterThan(hasselblad.durationSeconds, leica.durationSeconds)

        let polaroid = ShutterSoundCatalog.profile(for: .polaroid)
        XCTAssertEqual(polaroid.style, .instantMotor)
        XCTAssertEqual(polaroid.displayName, "chik-whir")
        XCTAssertTrue(polaroid.hasMotor)
        XCTAssertNotNil(polaroid.motorHz)
        XCTAssertGreaterThan(polaroid.motorDurationSeconds ?? 0, 0.2)
        XCTAssertGreaterThan(polaroid.durationSeconds, hasselblad.durationSeconds)
        XCTAssertGreaterThan(polaroid.impactCount, 0)

        let ccd = ShutterSoundCatalog.profile(for: .retroCCD)
        XCTAssertEqual(ccd.style, .compactDigital)
        XCTAssertEqual(ccd.displayName, "click")
        XCTAssertEqual(ccd.impactCount, 1)

        let dial = ShutterSoundCatalog.dialClick
        XCTAssertEqual(dial.style, .dialClick)
        XCTAssertEqual(dial.impactCount, 1)
        XCTAssertLessThan(dial.durationSeconds, 0.06)
        XCTAssertEqual(ShutterSoundCatalog.profile(for: .dialClick), dial)
        XCTAssertEqual(ShutterSoundCatalog.shutterProfiles.count, 5)
        XCTAssertEqual(
            ShutterSoundCatalog.shutterProfiles.map { $0.style },
            [.clothShutter, .metalSLR, .mediumFormatLeaf, .instantMotor, .compactDigital]
        )
        XCTAssertEqual(ShutterSoundCatalog.profile(for: .canonPortrait), ShutterSoundCatalog.profile(for: .canon))
        XCTAssertEqual(ShutterSoundCatalog.profile(for: .polaroidSX70), polaroid)
        XCTAssertEqual(ShutterSoundCatalog.profile(for: .hasselblad500), hasselblad)

        // 모든 테마가 프로파일을 가지고, 임팩트 오프셋은 정렬되어 프로파일 길이 안에 있다.
        for theme in CameraBrandTheme.allCases {
            let profile = ShutterSoundCatalog.profile(for: theme)
            XCTAssertFalse(profile.displayName.isEmpty, "\(theme)")
            XCTAssertGreaterThan(profile.durationSeconds, 0, "\(theme)")
            XCTAssertGreaterThan(profile.impactCount, 0, "\(theme)")
            XCTAssertEqual(profile.impactOffsets, profile.impactOffsets.sorted(), "\(theme)")
            for offset in profile.impactOffsets {
                XCTAssertGreaterThanOrEqual(offset, 0, "\(theme)")
                XCTAssertLessThan(offset, profile.durationSeconds, "\(theme)")
            }
            XCTAssertTrue(ShutterSoundStyle.allCases.contains(profile.style))
        }

        // 16-bit PCM WAV 헤더 · 길이 · 파형 검증
        let profiles = ShutterSoundCatalog.shutterProfiles + [dial]
        var wavByStyle: [ShutterSoundStyle: Data] = [:]
        for profile in profiles {
            let wav = ShutterSoundSynthesizer.wavData(for: profile)
            wavByStyle[profile.style] = wav
            XCTAssertGreaterThan(wav.count, 44, "\(profile.style)")
            XCTAssertEqual(String(bytes: [UInt8](wav[0..<4]), encoding: .ascii), "RIFF")
            XCTAssertEqual(String(bytes: [UInt8](wav[8..<12]), encoding: .ascii), "WAVE")
            XCTAssertEqual(String(bytes: [UInt8](wav[12..<16]), encoding: .ascii), "fmt ")
            XCTAssertEqual(String(bytes: [UInt8](wav[36..<40]), encoding: .ascii), "data")
            guard let info = ShutterSoundSynthesizer.inspect(wav) else {
                XCTFail("WAV 헤더 파싱 실패: \(profile.style)")
                continue
            }
            XCTAssertEqual(info.audioFormat, 1)
            XCTAssertEqual(info.channels, 1)
            XCTAssertEqual(info.sampleRate, 44100)
            XCTAssertEqual(info.byteRate, 88200)
            XCTAssertEqual(info.blockAlign, 2)
            XCTAssertEqual(info.bitsPerSample, 16)
            XCTAssertEqual(info.dataByteCount, info.sampleCount * 2)
            XCTAssertEqual(wav.count, 44 + info.dataByteCount)
            XCTAssertEqual(info.sampleCount, Int((profile.durationSeconds * 44100.0).rounded()))
            XCTAssertEqual(info.durationSeconds, profile.durationSeconds, accuracy: 1.0 / 44100.0)
            XCTAssertEqual(ShutterSoundSynthesizer.samples(fromWAV: wav).count, info.sampleCount)
            let peak = ShutterSoundSynthesizer.peakAmplitude(inWAV: wav)
            XCTAssertGreaterThan(peak, 1500, "\(profile.style)")
            XCTAssertLessThanOrEqual(peak, 32767)
            XCTAssertGreaterThan(ShutterSoundSynthesizer.rmsAmplitude(inWAV: wav), 120, "\(profile.style)")
            // 같은 프로파일은 항상 같은 결정적 파형
            XCTAssertEqual(ShutterSoundSynthesizer.wavData(for: profile), wav)
        }

        // 스타일별 파형이 서로 다르다
        XCTAssertNotEqual(wavByStyle[.clothShutter], wavByStyle[.metalSLR])
        XCTAssertNotEqual(wavByStyle[.metalSLR], wavByStyle[.mediumFormatLeaf])
        XCTAssertNotEqual(wavByStyle[.mediumFormatLeaf], wavByStyle[.instantMotor])
        XCTAssertNotEqual(wavByStyle[.instantMotor], wavByStyle[.compactDigital])
        XCTAssertNotEqual(wavByStyle[.dialClick], wavByStyle[.clothShutter])
        XCTAssertEqual(Set(profiles.map { $0.style }).count, 6)

        // 길이 순서: 다이얼 < 콤팩트 < 천막 < 금속 SLR < 중형 리프 < 즉석 모터
        XCTAssertLessThan(dial.durationSeconds, ccd.durationSeconds)
        XCTAssertLessThan(ccd.durationSeconds, leica.durationSeconds)
        XCTAssertLessThan(leica.durationSeconds, ShutterSoundCatalog.metalSLR.durationSeconds)
        XCTAssertLessThan(ShutterSoundCatalog.metalSLR.durationSeconds, hasselblad.durationSeconds)
        XCTAssertLessThan(hasselblad.durationSeconds, polaroid.durationSeconds)

        // 잘못된 WAV 방어
        XCTAssertNil(ShutterSoundSynthesizer.inspect(Data()))
        XCTAssertNil(ShutterSoundSynthesizer.inspect(Data("RIFF".utf8)))
        XCTAssertNil(ShutterSoundSynthesizer.inspect(Data(repeating: 0, count: 64)))
        XCTAssertTrue(ShutterSoundSynthesizer.samples(fromWAV: Data()).isEmpty)
        XCTAssertEqual(ShutterSoundSynthesizer.peakAmplitude(inWAV: Data()), 0)
        XCTAssertEqual(ShutterSoundSynthesizer.rmsAmplitude(inWAV: Data()), 0)

        for style in ShutterSoundStyle.allCases {
            XCTAssertFalse(style.koreanDescription.isEmpty)
        }
    }

    // MARK: - Time / Place Stamp (new option)

    func testStampFormatterBuildsTimeAndPlaceWithIndependentToggles() {
        let calendar = makeCalendar()
        let date = makeDate(year: 2026, month: 12, day: 18, hour: 22, minute: 35, calendar: calendar)
        XCTAssertEqual(StampFormatter.dateTimeText(for: date, calendar: calendar), "2026.12.18 22:35")

        // 둘 다 ON + 장소 → "2026.12.18 22:35 · 부산 광안리"
        XCTAssertEqual(
            StampFormatter.line(date: date, calendar: calendar, place: "부산 광안리", includeTime: true, includeLocation: true),
            "2026.12.18 22:35 · 부산 광안리"
        )
        // 시간만 ON
        XCTAssertEqual(
            StampFormatter.line(date: date, calendar: calendar, place: "부산 광안리", includeTime: true, includeLocation: false),
            "2026.12.18 22:35"
        )
        // 장소만 ON
        XCTAssertEqual(
            StampFormatter.line(date: date, calendar: calendar, place: "부산 광안리", includeTime: false, includeLocation: true),
            "부산 광안리"
        )
        // 둘 다 OFF → 빈 문자열
        XCTAssertEqual(
            StampFormatter.line(date: date, calendar: calendar, place: "부산 광안리", includeTime: false, includeLocation: false),
            ""
        )
        // 장소 미확보 시: 시간만 ON이면 시간만, 장소만 ON이면 빈 문자열
        XCTAssertEqual(
            StampFormatter.line(date: date, calendar: calendar, place: nil, includeTime: true, includeLocation: true),
            "2026.12.18 22:35"
        )
        XCTAssertEqual(
            StampFormatter.line(date: date, calendar: calendar, place: "   ", includeTime: false, includeLocation: true),
            ""
        )
        // 장소명 정리
        XCTAssertEqual(StampFormatter.normalizePlace("  대한민국   이천시  신둔면 "), "이천시 신둔면")
        XCTAssertNil(StampFormatter.normalizePlace("   "))
        XCTAssertNil(StampFormatter.normalizePlace(nil))
        XCTAssertEqual(
            StampFormatter.combinedWithExistingDate(
                existingDateText: "2026.12.18",
                date: date,
                calendar: calendar,
                place: "이천시 신둔면",
                includeTime: false,
                includeLocation: true
            ),
            "2026.12.18 · 이천시 신둔면"
        )
    }

    func testStampTogglesApplyToSettingsMetadataAndFrames() {
        let calendar = makeCalendar()
        let date = makeDate(year: 2026, month: 12, day: 18, hour: 22, minute: 35, calendar: calendar)

        // 기본값: 시간/장소 각인 모두 ON
        var settings = RetroSettings()
        XCTAssertTrue(settings.timeStampEnabled)
        XCTAssertTrue(settings.locationStampEnabled)
        XCTAssertNil(settings.locationLabel)
        settings.locationLabel = "이천시 신둔면"
        XCTAssertEqual(settings.stampLine(for: date, calendar: calendar), "2026.12.18 22:35 · 이천시 신둔면")

        // Q 메뉴에서 시간만 끔
        settings.timeStampEnabled = false
        XCTAssertEqual(settings.stampLine(for: date, calendar: calendar), "이천시 신둔면")
        // 장소도 끔 → 각인 생략
        settings.locationStampEnabled = false
        XCTAssertEqual(settings.stampLine(for: date, calendar: calendar), "")
        // 다시 시간만 켬
        settings.timeStampEnabled = true
        XCTAssertEqual(settings.stampLine(for: date, calendar: calendar), "2026.12.18 22:35")

        // 설정값 Codable 저장/복원
        let encoded = try? JSONEncoder().encode(settings)
        let decoded = encoded.flatMap { try? JSONDecoder().decode(RetroSettings.self, from: $0) }
        XCTAssertEqual(decoded?.timeStampEnabled, true)
        XCTAssertEqual(decoded?.locationStampEnabled, false)
        XCTAssertEqual(decoded?.locationLabel, "이천시 신둔면")

        // Leica 메타데이터에 각인 문구가 반영된다
        var metaSettings = RetroSettings()
        metaSettings.locationLabel = "이천시 신둔면"
        let meta = metaSettings.leicaMetadata(for: date, calendar: calendar)
        XCTAssertEqual(meta.signature, "LEICA LUX · 24mm f/1.48")
        XCTAssertEqual(meta.stampLine, "2026.12.18 22:35 · 이천시 신둔면")
        let withStamp = LeicaFrameMetadataFactory.make(
            focalLength: .mm35,
            preset: metaSettings.leicaPreset,
            date: date,
            calendar: calendar,
            stampLine: "2026.12.18 22:35 · 부산 광안리"
        )
        XCTAssertEqual(withStamp.stampLine, "2026.12.18 22:35 · 부산 광안리")

        // Leica 프레임: 각인 줄이 있으면 하단 여백이 늘고 stampRect가 여백 안에 들어간다
        let plainLayout = LeicaFrameLayout.make(photoWidth: 3000, photoHeight: 2000, hasStamp: false)
        let stampLayout = LeicaFrameLayout.make(photoWidth: 3000, photoHeight: 2000, hasStamp: true)
        XCTAssertGreaterThan(stampLayout.footerHeight, plainLayout.footerHeight)
        XCTAssertEqual(stampLayout.outputWidth, 3000)
        XCTAssertTrue(stampLayout.hasStamp)
        guard let stampRect = stampLayout.stampRect else {
            XCTFail("Leica stampRect missing")
            return
        }
        XCTAssertGreaterThanOrEqual(stampRect.y, 2000)
        XCTAssertLessThanOrEqual(stampRect.maxY, stampLayout.outputHeight)
        XCTAssertEqual(stampRect.x, stampLayout.secondaryRect.x)
        XCTAssertGreaterThanOrEqual(stampRect.y, stampLayout.secondaryRect.maxY)
        XCTAssertGreaterThan(stampLayout.stampFontSize, 0)
        XCTAssertNil(plainLayout.stampRect)

        // 갤러리 인화 프레임
        let galleryPlain = GalleryPrintLayout.make(photoWidth: 3000, photoHeight: 2000, style: .white, hasCaption: false, hasStamp: false)
        let galleryStamp = GalleryPrintLayout.make(photoWidth: 3000, photoHeight: 2000, style: .white, hasCaption: false, hasStamp: true)
        XCTAssertGreaterThan(galleryStamp.footerHeight, galleryPlain.footerHeight)
        XCTAssertNotNil(galleryStamp.stampRect)
        XCTAssertLessThanOrEqual(galleryStamp.stampRect?.maxY ?? .max, galleryStamp.outputHeight)
        let gMeta = GalleryPrintMetadata.make(
            exif: PhotoEXIFMetadata(captureDate: date),
            look: .leicaSTD,
            date: date,
            calendar: calendar,
            stampLine: "2026.12.18 22:35 · 부산 광안리"
        )
        XCTAssertEqual(gMeta.stampLine, "2026.12.18 22:35 · 부산 광안리")

        // 폴라로이드 프레임
        let polPlain = PolaroidFrameLayout.make(photoWidth: 2000, photoHeight: 2000, hasStamp: false)
        let polStamp = PolaroidFrameLayout.make(photoWidth: 2000, photoHeight: 2000, hasStamp: true)
        XCTAssertGreaterThan(polStamp.bottomBorder, polPlain.bottomBorder)
        XCTAssertNotNil(polStamp.stampRect)
        XCTAssertLessThanOrEqual(polStamp.stampRect?.maxY ?? .max, polStamp.outputHeight)
        let pMeta = PolaroidFrameMetadata.make(date: date, calendar: calendar, stampLine: "2026.12.18 22:35 · 부산 광안리")
        XCTAssertEqual(pMeta.stampLine, "2026.12.18 22:35 · 부산 광안리")

        // 4컷 포토부스
        let boothPlain = PhotoBoothLayout.make(mode: .grid2x2, style: .white, cellWidth: 1080, cellHeight: 1350, hasCaption: false, hasStamp: false)
        let boothStamp = PhotoBoothLayout.make(mode: .grid2x2, style: .white, cellWidth: 1080, cellHeight: 1350, hasCaption: false, hasStamp: true)
        XCTAssertGreaterThan(boothStamp.footerHeight, boothPlain.footerHeight)
        XCTAssertNotNil(boothStamp.stampRect)
        XCTAssertLessThanOrEqual(boothStamp.stampRect?.maxY ?? .max, boothStamp.outputHeight)
        XCTAssertGreaterThanOrEqual(boothStamp.stampRect?.y ?? 0, boothStamp.dateRect.maxY)
        let bMeta = PhotoBoothMetadata.make(date: date, look: .leicaSTD, calendar: calendar, stampLine: "2026.12.18 22:35 · 부산 광안리")
        XCTAssertEqual(bMeta.stampLine, "2026.12.18 22:35 · 부산 광안리")
    }
}
