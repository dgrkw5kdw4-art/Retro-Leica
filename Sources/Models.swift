import Foundation

// MARK: - Body Mode

/// 두 가지 바디 모드: 라이카 M/Q 계열 레인지파인더 감성과 2000년대 CCD 디카 감성.
public enum BodyMode: String, CaseIterable, Identifiable, Codable {
    case leica
    case ccd

    public var id: String { rawValue }

    /// 상단 LCD 바/바디 스위치에 표시되는 이름
    public var displayTitle: String {
        switch self {
        case .leica: return "LEICA M"
        case .ccd: return "CCD 2004"
        }
    }

    public var shortTitle: String {
        switch self {
        case .leica: return "LEICA"
        case .ccd: return "CCD"
        }
    }

    public var tagline: String {
        switch self {
        case .leica: return "RANGEFINDER · BRIGHT FRAME LINES"
        case .ccd: return "DIGITAL COMPACT · 4:3"
        }
    }

    /// 모드 전환 시 기본으로 잡히는 화면 비율
    public var defaultAspectRatio: AspectRatio {
        switch self {
        case .leica: return .r3x2
        case .ccd: return .r4x3
        }
    }
}

// MARK: - Leica Presets

public enum LeicaPreset: String, CaseIterable, Identifiable, Codable {
    case std = "STD"
    case viv = "VIV"
    case chr = "CHR"
    case mono = "MONO"

    public var id: String { rawValue }

    public var fullName: String {
        switch self {
        case .std: return "Natural Standard"
        case .viv: return "Vivid Color"
        case .chr: return "Classic Film"
        case .mono: return "Leica Monochrom"
        }
    }

    public var shortKorean: String {
        switch self {
        case .std: return "자연 표준"
        case .viv: return "선명 컬러"
        case .chr: return "클래식 필름"
        case .mono: return "모노크롬"
        }
    }
}

// MARK: - CCD Presets

public enum CCDPreset: String, CaseIterable, Identifiable, Codable {
    case ccd2004
    case softGlow
    case cool

    public var id: String { rawValue }

    public var displayTitle: String {
        switch self {
        case .ccd2004: return "CCD 2004"
        case .softGlow: return "SOFT GLOW"
        case .cool: return "COOL"
        }
    }

    /// 하단 프리셋 휠에 새겨지는 짧은 이름
    public var wheelTitle: String {
        switch self {
        case .ccd2004: return "CCD '04"
        case .softGlow: return "GLOW"
        case .cool: return "COOL"
        }
    }

    public var shortKorean: String {
        switch self {
        case .ccd2004: return "바랜 시안·그린"
        case .softGlow: return "은은한 블룸"
        case .cool: return "싸이월드 쿨톤"
        }
    }
}

// MARK: - Aspect Ratio & Crop

public enum AspectRatio: String, CaseIterable, Identifiable, Codable {
    case r4x3 = "4:3"
    case r3x2 = "3:2"
    case r1x1 = "1:1"
    case r16x9 = "16:9"

    public var id: String { rawValue }

    /// 가로 사진 기준 가로/세로 비율
    public var landscapeWidthToHeight: Double {
        switch self {
        case .r4x3: return 4.0 / 3.0
        case .r3x2: return 3.0 / 2.0
        case .r1x1: return 1.0
        case .r16x9: return 16.0 / 9.0
        }
    }

    /// 세로(Portrait) 뷰파인더 기준 가로/세로 비율
    public var portraitWidthToHeight: Double {
        1.0 / landscapeWidthToHeight
    }

    /// 화면 방향에 따른 뷰파인더 가로/세로 비율
    public func displayAspect(isLandscape: Bool) -> Double {
        isLandscape ? landscapeWidthToHeight : portraitWidthToHeight
    }

    /// 주어진 이미지 방향(가로/세로)에 대해 적용할 가로/세로 비율
    public func effectiveWidthToHeight(imageWidth: Int, imageHeight: Int) -> Double {
        if imageWidth >= imageHeight {
            return landscapeWidthToHeight
        }
        return 1.0 / landscapeWidthToHeight
    }

    public var next: AspectRatio {
        let all = AspectRatio.allCases
        guard let index = all.firstIndex(of: self) else { return .r4x3 }
        return all[(index + 1) % all.count]
    }
}

public struct PixelRect: Equatable, Hashable, Codable {
    public let x: Int
    public let y: Int
    public let width: Int
    public let height: Int

    public init(x: Int, y: Int, width: Int, height: Int) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    public var maxX: Int { x + width }
    public var maxY: Int { y + height }
    public var area: Int { max(0, width) * max(0, height) }

    public func contains(x px: Int, y py: Int) -> Bool {
        px >= x && px < maxX && py >= y && py < maxY
    }
}

public enum CropCalculator {
    /// 이미지 중앙에서 목표 비율에 맞춰 잘라낼 픽셀 영역을 계산한다.
    public static func centeredCropRect(imageWidth: Int, imageHeight: Int, aspect: AspectRatio) -> PixelRect {
        guard imageWidth > 0, imageHeight > 0 else {
            return PixelRect(x: 0, y: 0, width: max(0, imageWidth), height: max(0, imageHeight))
        }
        let target = aspect.effectiveWidthToHeight(imageWidth: imageWidth, imageHeight: imageHeight)
        let current = Double(imageWidth) / Double(imageHeight)
        if abs(current - target) < 0.0001 {
            return PixelRect(x: 0, y: 0, width: imageWidth, height: imageHeight)
        }
        if current > target {
            // 이미지가 목표보다 가로로 김 → 좌우를 크롭
            let newWidth = max(1, Int((Double(imageHeight) * target).rounded()))
            let newWidthClamped = min(imageWidth, newWidth)
            let x = (imageWidth - newWidthClamped) / 2
            return PixelRect(x: x, y: 0, width: newWidthClamped, height: imageHeight)
        } else {
            // 이미지가 목표보다 세로로 김 → 위아래를 크롭
            let newHeight = max(1, Int((Double(imageWidth) / target).rounded()))
            let newHeightClamped = min(imageHeight, newHeight)
            let y = (imageHeight - newHeightClamped) / 2
            return PixelRect(x: 0, y: y, width: imageWidth, height: newHeightClamped)
        }
    }
}

// MARK: - Leica Focal Length

public enum LeicaFocalLength: Int, CaseIterable, Identifiable, Codable {
    case mm28 = 28
    case mm35 = 35
    case mm50 = 50

    public var id: Int { rawValue }

    public var label: String { "\(rawValue)mm" }

    public var aperture: String {
        switch self {
        case .mm28: return "f/2.0"
        case .mm35: return "f/1.4"
        case .mm50: return "f/2.0"
        }
    }

    /// 상단 LCD 조리개 표기 (예: "F1.4")
    public var apertureLCDText: String {
        aperture.replacingOccurrences(of: "f/", with: "F")
    }

    public var lensName: String {
        switch self {
        case .mm28: return "SUMMICRON 28 f/2 ASPH."
        case .mm35: return "SUMMILUX 35 f/1.4 ASPH."
        case .mm50: return "APO-SUMMICRON 50 f/2 ASPH."
        }
    }

    /// 브라이트 프레임라인 여백 비율(짧은 변 대비). 28mm가 가장 넓다.
    public var frameLineInsetFraction: Double {
        switch self {
        case .mm28: return 0.055
        case .mm35: return 0.115
        case .mm50: return 0.185
        }
    }

    public var next: LeicaFocalLength {
        let all = LeicaFocalLength.allCases
        guard let index = all.firstIndex(of: self) else { return .mm35 }
        return all[(index + 1) % all.count]
    }
}

// MARK: - Flash / Timer / Camera / Date Style

public enum FlashMode: String, CaseIterable, Identifiable, Codable {
    case auto
    case on
    case off

    public var id: String { rawValue }

    public var displayTitle: String {
        switch self {
        case .auto: return "자동"
        case .on: return "켜기"
        case .off: return "끄기"
        }
    }

    public var lcdText: String {
        switch self {
        case .auto: return "AUTO"
        case .on: return "ON"
        case .off: return "OFF"
        }
    }

    public var symbolName: String {
        switch self {
        case .auto: return "bolt.circle"
        case .on: return "bolt.fill"
        case .off: return "bolt.slash.fill"
        }
    }

    public var next: FlashMode {
        let all = FlashMode.allCases
        guard let index = all.firstIndex(of: self) else { return .auto }
        return all[(index + 1) % all.count]
    }
}

public enum ShutterTimer: String, CaseIterable, Identifiable, Codable {
    case off
    case three
    case ten

    public var id: String { rawValue }

    public var seconds: Int {
        switch self {
        case .off: return 0
        case .three: return 3
        case .ten: return 10
        }
    }

    public var displayTitle: String {
        switch self {
        case .off: return "끔"
        case .three: return "3초"
        case .ten: return "10초"
        }
    }

    public var lcdText: String {
        switch self {
        case .off: return "OFF"
        case .three: return "3s"
        case .ten: return "10s"
        }
    }

    public var next: ShutterTimer {
        let all = ShutterTimer.allCases
        guard let index = all.firstIndex(of: self) else { return .off }
        return all[(index + 1) % all.count]
    }
}

public enum CameraPosition: String, CaseIterable, Codable {
    case back
    case front
}

// MARK: - Interface Orientation & Rotation Mapping

/// 지원하는 화면 방향(세로 + 좌/우 가로).
public enum InterfaceOrientation: String, CaseIterable, Codable {
    case portrait
    case landscapeLeft
    case landscapeRight

    public var isLandscape: Bool {
        self != .portrait
    }

    /// iOS 17+ `AVCaptureConnection.videoRotationAngle` 값(도).
    /// 후면 카메라 센서 기준: 세로 90°, 홈버튼 오른쪽 가로(landscapeLeft) 0°, 홈버튼 왼쪽 가로(landscapeRight) 180°.
    public var videoRotationAngle: Double {
        switch self {
        case .portrait: return 90
        case .landscapeLeft: return 0
        case .landscapeRight: return 180
        }
    }

    /// iOS 16 이하 `AVCaptureVideoOrientation` rawValue (1=portrait, 3=landscapeRight, 4=landscapeLeft).
    public var captureVideoOrientationRawValue: Int {
        switch self {
        case .portrait: return 1
        case .landscapeLeft: return 4
        case .landscapeRight: return 3
        }
    }

    /// 가로 촬영 시 저장 사진이 16:9 같은 가로 비율을 쓰는지 여부와 무관하게,
    /// 화면 방향에 맞춰 뷰파인더 비율이 가로/세로로 뒤집혀야 하는지 판단할 때 쓴다.
    public var isLandscapeOrientation: Bool { isLandscape }
}

// MARK: - Tap-to-Focus Coordinate Mapping

public struct NormalizedPoint: Equatable, Codable {
    public let x: Double
    public let y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }

    public var clamped: NormalizedPoint {
        NormalizedPoint(x: min(1.0, max(0.0, x)), y: min(1.0, max(0.0, y)))
    }
}

/// 뷰 정규화 좌표(좌상단 원점)를 AVCaptureDevice 의 `focusPointOfInterest` 센서 좌표계로 변환한다.
public enum FocusPointMapper {
    public static func devicePoint(
        fromViewPoint point: NormalizedPoint,
        orientation: InterfaceOrientation,
        position: CameraPosition
    ) -> NormalizedPoint {
        let viewX = min(1.0, max(0.0, point.x))
        let viewY = min(1.0, max(0.0, point.y))
        // 전면 카메라는 미러링된 뷰를 보여주므로 좌우를 뒤집은 좌표를 센서 좌표계로 넘긴다.
        let sensorX = position == .front ? 1.0 - viewX : viewX
        let sensorY = viewY
        let mapped: NormalizedPoint
        switch orientation {
        case .portrait:
            mapped = NormalizedPoint(x: sensorY, y: 1.0 - sensorX)
        case .landscapeLeft:
            mapped = NormalizedPoint(x: sensorX, y: sensorY)
        case .landscapeRight:
            mapped = NormalizedPoint(x: 1.0 - sensorX, y: 1.0 - sensorY)
        }
        return mapped.clamped
    }
}

public enum DateStampYearStyle: String, CaseIterable, Identifiable, Codable {
    case current
    case retro2004

    public var id: String { rawValue }

    public var displayTitle: String {
        switch self {
        case .current: return "올해"
        case .retro2004: return "2004"
        }
    }

    public var next: DateStampYearStyle {
        self == .current ? .retro2004 : .current
    }
}

// MARK: - Exposure Dial (1/3 stop, -2.0 ... +2.0)

public enum ExposureDial {
    public static let minimumEV: Double = -2.0
    public static let maximumEV: Double = 2.0
    public static let thirdStop: Double = 1.0 / 3.0

    /// 1/3 스톱 단위 13단계 (-2.0 ... +2.0), 소수 둘째 자리까지 반올림
    public static let stops: [Double] = (-6...6).map { step in
        let raw = Double(step) / 3.0
        return (raw * 100.0).rounded() / 100.0
    }

    public static func clamped(_ ev: Double) -> Double {
        min(maximumEV, max(minimumEV, ev))
    }

    public static func snapped(_ ev: Double) -> Double {
        let clampedValue = clamped(ev)
        return stops.min(by: { abs($0 - clampedValue) < abs($1 - clampedValue) }) ?? 0.0
    }

    /// 노출 보정 EV → 밝기 이득(스톱). +1EV = 2배, -1EV = 0.5배
    public static func gain(for ev: Double) -> Double {
        pow(2.0, clamped(ev))
    }

    public static func label(for ev: Double) -> String {
        let value = clamped(ev)
        if abs(value) < 0.005 { return "EV 0.0" }
        let sign = value > 0 ? "+" : "-"
        return String(format: "EV %@%.1f", sign, abs(value))
    }

    public static func step(from ev: Double, by direction: Int) -> Double {
        let current = snapped(ev)
        guard let index = stops.firstIndex(where: { abs($0 - current) < 0.0001 }) else { return current }
        let nextIndex = min(stops.count - 1, max(0, index + direction))
        return stops[nextIndex]
    }

    /// -2.0 ... +2.0 범위에서 눈금자 위치(0...1)로 변환
    public static func normalizedPosition(for ev: Double) -> Double {
        (clamped(ev) - minimumEV) / (maximumEV - minimumEV)
    }

    /// 눈금자 위치(0...1)에서 EV 1/3 스톱 값으로 변환
    public static func ev(forNormalizedPosition position: Double) -> Double {
        let clampedPosition = min(1.0, max(0.0, position))
        let raw = minimumEV + clampedPosition * (maximumEV - minimumEV)
        return snapped(raw)
    }
}

// MARK: - Simulated DSLR Exposure Readout (top LCD)

public struct DslrExposureReadout: Equatable {
    public let bodyBadgeText: String
    public let shutterText: String
    public let apertureText: String
    public let isoText: String
    public let evText: String
    public let ratioText: String
    public let filterText: String

    public init(bodyBadgeText: String, shutterText: String, apertureText: String, isoText: String, evText: String, ratioText: String, filterText: String) {
        self.bodyBadgeText = bodyBadgeText
        self.shutterText = shutterText
        self.apertureText = apertureText
        self.isoText = isoText
        self.evText = evText
        self.ratioText = ratioText
        self.filterText = filterText
    }
}

/// 실제 노출계 연동 전까지 상단 LCD 바에 표시할 시뮬레이션 셔터스피드/조리개/ISO 값.
public enum FakeExposureMeter {
    /// 느린 셔터 → 빠른 셔터 순
    public static let shutterStops: [String] = [
        "1/2000s", "1/1000s", "1/500s", "1/250s", "1/125s",
        "1/60s", "1/30s", "1/15s", "1/8s", "1/4s", "1/2s", "1s"
    ]
    public static let baseShutterIndex = 4 // 1/125s

    public static func shutterText(for ev: Double) -> String {
        let offset = Int((clampedEV(ev) * 2.0).rounded())
        let index = min(shutterStops.count - 1, max(0, baseShutterIndex + offset))
        return shutterStops[index]
    }

    public static func apertureText(for settings: RetroSettings) -> String {
        switch settings.bodyMode {
        case .leica:
            return settings.focalLength.apertureLCDText
        case .ccd:
            return "F2.8"
        }
    }

    public static func isoText(for settings: RetroSettings) -> String {
        switch settings.bodyMode {
        case .leica:
            return settings.focalLength == .mm35 && settings.exposureEV >= 1.0 ? "ISO 100" : "ISO 200"
        case .ccd:
            return "ISO 100"
        }
    }

    public static func readout(for settings: RetroSettings) -> DslrExposureReadout {
        DslrExposureReadout(
            bodyBadgeText: settings.bodyMode.displayTitle,
            shutterText: shutterText(for: settings.exposureEV),
            apertureText: apertureText(for: settings),
            isoText: isoText(for: settings),
            evText: ExposureDial.label(for: settings.exposureEV),
            ratioText: settings.aspectRatio.rawValue,
            filterText: settings.activePresetTitle
        )
    }

    private static func clampedEV(_ ev: Double) -> Double {
        ExposureDial.clamped(ev)
    }
}

// MARK: - Color Math

public struct RGBTriple: Equatable, Hashable, Codable {
    public var r: Double
    public var g: Double
    public var b: Double

    public init(r: Double, g: Double, b: Double) {
        self.r = r
        self.g = g
        self.b = b
    }

    public static let zero = RGBTriple(r: 0, g: 0, b: 0)
}

public struct ColorMatrix3x4: Equatable, Hashable, Codable {
    /// 각 출력 채널별 (R, G, B) 계수
    public var red: RGBTriple
    public var green: RGBTriple
    public var blue: RGBTriple
    public var offset: RGBTriple

    public init(red: RGBTriple, green: RGBTriple, blue: RGBTriple, offset: RGBTriple = .zero) {
        self.red = red
        self.green = green
        self.blue = blue
        self.offset = offset
    }

    public static let identity = ColorMatrix3x4(
        red: RGBTriple(r: 1, g: 0, b: 0),
        green: RGBTriple(r: 0, g: 1, b: 0),
        blue: RGBTriple(r: 0, g: 0, b: 1)
    )

    public func apply(r: Double, g: Double, b: Double) -> RGBTriple {
        RGBTriple(
            r: red.r * r + red.g * g + red.b * b + offset.r,
            g: green.r * r + green.g * g + green.b * b + offset.g,
            b: blue.r * r + blue.g * g + blue.b * b + offset.b
        )
    }

    /// 모든 출력 채널이 같은 가중치(흑백)인지 여부
    public var isGrayscale: Bool {
        let eps = 1e-9
        return abs(red.r - green.r) < eps
            && abs(red.r - blue.r) < eps
            && abs(red.g - green.g) < eps
            && abs(red.g - blue.g) < eps
            && abs(red.b - green.b) < eps
            && abs(red.b - blue.b) < eps
            && abs(offset.r - offset.g) < eps
            && abs(offset.r - offset.b) < eps
    }

    public func scaled(by scalar: Double) -> ColorMatrix3x4 {
        ColorMatrix3x4(
            red: RGBTriple(r: red.r * scalar, g: red.g * scalar, b: red.b * scalar),
            green: RGBTriple(r: green.r * scalar, g: green.g * scalar, b: green.b * scalar),
            blue: RGBTriple(r: blue.r * scalar, g: blue.g * scalar, b: blue.b * scalar),
            offset: RGBTriple(r: offset.r * scalar, g: offset.g * scalar, b: offset.b * scalar)
        )
    }
}

// MARK: - Filter Parameters

public struct FilterParameters: Equatable, Hashable, Codable {
    /// 프리셋 식별자 (예: "LEICA-STD", "CCD-ccd2004")
    public let id: String
    public let displayName: String
    public let matrix: ColorMatrix3x4
    public let saturation: Double
    public let contrast: Double
    public let brightnessOffset: Double
    public let shadowTint: RGBTriple
    public let shadowTintStrength: Double
    public let highlightTint: RGBTriple
    public let highlightTintStrength: Double
    /// 0...~1 (CIBloom intensity)
    public let bloomIntensity: Double
    /// 짧은 변 대비 블룸 반경 (%)
    public let bloomRadiusPercent: Double
    public let halationIntensity: Double
    public let vignetteIntensity: Double
    public let grainStrength: Double
    public let exposureEV: Double
    public let isMonochrome: Bool

    public init(
        id: String,
        displayName: String,
        matrix: ColorMatrix3x4,
        saturation: Double = 1.0,
        contrast: Double = 1.0,
        brightnessOffset: Double = 0.0,
        shadowTint: RGBTriple = .zero,
        shadowTintStrength: Double = 0.0,
        highlightTint: RGBTriple = .zero,
        highlightTintStrength: Double = 0.0,
        bloomIntensity: Double = 0.0,
        bloomRadiusPercent: Double = 0.0,
        halationIntensity: Double = 0.0,
        vignetteIntensity: Double = 0.0,
        grainStrength: Double = 0.0,
        exposureEV: Double = 0.0,
        isMonochrome: Bool = false
    ) {
        self.id = id
        self.displayName = displayName
        self.matrix = matrix
        self.saturation = saturation
        self.contrast = contrast
        self.brightnessOffset = brightnessOffset
        self.shadowTint = shadowTint
        self.shadowTintStrength = shadowTintStrength
        self.highlightTint = highlightTint
        self.highlightTintStrength = highlightTintStrength
        self.bloomIntensity = bloomIntensity
        self.bloomRadiusPercent = bloomRadiusPercent
        self.halationIntensity = halationIntensity
        self.vignetteIntensity = vignetteIntensity
        self.grainStrength = grainStrength
        self.exposureEV = exposureEV
        self.isMonochrome = isMonochrome
    }

    /// Rec.601 루마
    public static func luma(r: Double, g: Double, b: Double) -> Double {
        0.299 * r + 0.587 * g + 0.114 * b
    }

    /// 픽셀 하나(0...1 sRGB 값)에 필터 파이프라인 전체를 적용한다.
    /// 순서: 노출 이득 → 컬러 매트릭스 → 채도 → 대비/밝기 → 분할 톤(섀도/하이라이트) → 클램프
    public func applyPixel(r: Double, g: Double, b: Double) -> RGBTriple {
        let gain = ExposureDial.gain(for: exposureEV)
        var color = matrix.apply(r: r * gain, g: g * gain, b: b * gain)
        color = Self.clampRGB(color)

        if abs(saturation - 1.0) > 1e-9 {
            let y = Self.luma(r: color.r, g: color.g, b: color.b)
            color = RGBTriple(
                r: y + (color.r - y) * saturation,
                g: y + (color.g - y) * saturation,
                b: y + (color.b - y) * saturation
            )
            color = Self.clampRGB(color)
        }

        if abs(contrast - 1.0) > 1e-9 || abs(brightnessOffset) > 1e-9 {
            color = RGBTriple(
                r: (color.r - 0.5) * contrast + 0.5 + brightnessOffset,
                g: (color.g - 0.5) * contrast + 0.5 + brightnessOffset,
                b: (color.b - 0.5) * contrast + 0.5 + brightnessOffset
            )
            color = Self.clampRGB(color)
        }

        if shadowTintStrength > 1e-9 || highlightTintStrength > 1e-9 {
            let y = Self.luma(r: color.r, g: color.g, b: color.b)
            let shadowWeight = (1.0 - y) * (1.0 - y) * shadowTintStrength
            let highlightWeight = y * y * highlightTintStrength
            color = RGBTriple(
                r: color.r + shadowTint.r * shadowWeight + highlightTint.r * highlightWeight,
                g: color.g + shadowTint.g * shadowWeight + highlightTint.g * highlightWeight,
                b: color.b + shadowTint.b * shadowWeight + highlightTint.b * highlightWeight
            )
        }

        return Self.clampRGB(color)
    }

    private static func clampRGB(_ c: RGBTriple) -> RGBTriple {
        RGBTriple(r: clamp01(c.r), g: clamp01(c.g), b: clamp01(c.b))
    }

    private static func clamp01(_ value: Double) -> Double {
        min(1.0, max(0.0, value))
    }
}

// MARK: - Preset Definitions

public enum RetroPresets {
    public static func leica(_ preset: LeicaPreset, exposureEV: Double = 0.0) -> FilterParameters {
        let ev = ExposureDial.clamped(exposureEV)
        switch preset {
        case .std:
            return FilterParameters(
                id: "LEICA-STD",
                displayName: "STD",
                matrix: ColorMatrix3x4(
                    red: RGBTriple(r: 1.05, g: -0.02, b: 0.00),
                    green: RGBTriple(r: -0.01, g: 1.04, b: 0.01),
                    blue: RGBTriple(r: 0.00, g: 0.01, b: 1.03),
                    offset: RGBTriple(r: -0.005, g: 0.000, b: 0.005)
                ),
                saturation: 1.03,
                contrast: 1.04,
                brightnessOffset: 0.0,
                exposureEV: ev
            )
        case .viv:
            return FilterParameters(
                id: "LEICA-VIV",
                displayName: "VIV",
                matrix: ColorMatrix3x4(
                    red: RGBTriple(r: 1.14, g: -0.07, b: -0.02),
                    green: RGBTriple(r: -0.04, g: 1.11, b: -0.03),
                    blue: RGBTriple(r: -0.02, g: -0.06, b: 1.14),
                    offset: .zero
                ),
                saturation: 1.18,
                contrast: 1.06,
                brightnessOffset: 0.0,
                exposureEV: ev
            )
        case .chr:
            return FilterParameters(
                id: "LEICA-CHR",
                displayName: "CHR",
                matrix: ColorMatrix3x4(
                    red: RGBTriple(r: 1.00, g: 0.03, b: -0.04),
                    green: RGBTriple(r: 0.00, g: 0.97, b: 0.02),
                    blue: RGBTriple(r: -0.05, g: 0.04, b: 0.90),
                    offset: RGBTriple(r: 0.005, g: 0.010, b: 0.035)
                ),
                saturation: 0.86,
                contrast: 1.12,
                brightnessOffset: -0.012,
                shadowTint: RGBTriple(r: -0.010, g: 0.018, b: 0.022),
                shadowTintStrength: 0.35,
                highlightTint: RGBTriple(r: 0.030, g: 0.018, b: -0.020),
                highlightTintStrength: 0.30,
                exposureEV: ev
            )
        case .mono:
            // Rec.601 루마 가중치 × 1.38 고대비, 중간 회색(0.5) 고정
            let contrast = 1.38
            let weights = ColorMatrix3x4(
                red: RGBTriple(r: 0.299 * contrast, g: 0.587 * contrast, b: 0.114 * contrast),
                green: RGBTriple(r: 0.299 * contrast, g: 0.587 * contrast, b: 0.114 * contrast),
                blue: RGBTriple(r: 0.299 * contrast, g: 0.587 * contrast, b: 0.114 * contrast),
                offset: RGBTriple(
                    r: 0.5 * (1.0 - contrast),
                    g: 0.5 * (1.0 - contrast),
                    b: 0.5 * (1.0 - contrast)
                )
            )
            return FilterParameters(
                id: "LEICA-MONO",
                displayName: "MONO",
                matrix: weights,
                saturation: 1.0,
                contrast: 1.0,
                brightnessOffset: 0.0,
                exposureEV: ev,
                isMonochrome: true
            )
        }
    }

    public static func ccd(
        _ preset: CCDPreset,
        grainStrength: Double,
        vignetteStrength: Double,
        exposureEV: Double = 0.0
    ) -> FilterParameters {
        let ev = ExposureDial.clamped(exposureEV)
        let grain = min(1.0, max(0.0, grainStrength))
        let vignette = min(1.0, max(0.0, vignetteStrength))

        switch preset {
        case .ccd2004:
            return FilterParameters(
                id: "CCD-ccd2004",
                displayName: "CCD 2004",
                matrix: ColorMatrix3x4(
                    red: RGBTriple(r: 1.02, g: 0.02, b: -0.03),
                    green: RGBTriple(r: 0.00, g: 1.00, b: 0.00),
                    blue: RGBTriple(r: -0.02, g: 0.03, b: 0.96),
                    offset: RGBTriple(r: 0.010, g: 0.016, b: 0.026)
                ),
                saturation: 0.92,
                contrast: 0.95,
                brightnessOffset: 0.0,
                shadowTint: RGBTriple(r: -0.032, g: 0.020, b: 0.030),
                shadowTintStrength: 1.0,
                highlightTint: RGBTriple(r: 0.042, g: 0.020, b: -0.034),
                highlightTintStrength: 1.0,
                bloomIntensity: 0.12,
                bloomRadiusPercent: 1.2,
                halationIntensity: 0.10,
                vignetteIntensity: vignette * 1.0,
                grainStrength: grain * 1.0,
                exposureEV: ev
            )
        case .softGlow:
            return FilterParameters(
                id: "CCD-softGlow",
                displayName: "SOFT GLOW",
                matrix: ColorMatrix3x4(
                    red: RGBTriple(r: 1.03, g: 0.02, b: 0.00),
                    green: RGBTriple(r: 0.01, g: 1.01, b: 0.01),
                    blue: RGBTriple(r: 0.00, g: 0.02, b: 0.98),
                    offset: RGBTriple(r: 0.020, g: 0.018, b: 0.024)
                ),
                saturation: 0.95,
                contrast: 0.92,
                brightnessOffset: 0.025,
                shadowTint: RGBTriple(r: -0.010, g: 0.014, b: 0.020),
                shadowTintStrength: 0.55,
                highlightTint: RGBTriple(r: 0.055, g: 0.022, b: -0.030),
                highlightTintStrength: 0.95,
                bloomIntensity: 0.78,
                bloomRadiusPercent: 2.6,
                halationIntensity: 0.55,
                vignetteIntensity: vignette * 0.85,
                grainStrength: grain * 0.80,
                exposureEV: ev
            )
        case .cool:
            return FilterParameters(
                id: "CCD-cool",
                displayName: "COOL",
                matrix: ColorMatrix3x4(
                    red: RGBTriple(r: 0.96, g: 0.02, b: 0.00),
                    green: RGBTriple(r: 0.00, g: 1.00, b: 0.02),
                    blue: RGBTriple(r: 0.00, g: 0.03, b: 1.08),
                    offset: RGBTriple(r: 0.000, g: 0.004, b: 0.016)
                ),
                saturation: 0.90,
                contrast: 1.02,
                brightnessOffset: 0.0,
                shadowTint: RGBTriple(r: -0.020, g: 0.012, b: 0.040),
                shadowTintStrength: 0.85,
                highlightTint: RGBTriple(r: -0.010, g: 0.008, b: 0.030),
                highlightTintStrength: 0.45,
                bloomIntensity: 0.18,
                bloomRadiusPercent: 1.4,
                halationIntensity: 0.12,
                vignetteIntensity: vignette * 0.90,
                grainStrength: grain * 0.90,
                exposureEV: ev
            )
        }
    }
}

// MARK: - Camera Settings (single source of truth)

public struct RetroSettings: Equatable, Codable {
    public var bodyMode: BodyMode = .leica
    public var leicaPreset: LeicaPreset = .std
    public var ccdPreset: CCDPreset = .ccd2004
    public var focalLength: LeicaFocalLength = .mm35
    public var aspectRatio: AspectRatio = .r3x2
    public var exposureEV: Double = 0.0
    public var flashMode: FlashMode = .auto
    public var timer: ShutterTimer = .off
    public var cameraPosition: CameraPosition = .back
    public var leicaWatermarkEnabled: Bool = true
    public var leicaFrameLinesEnabled: Bool = true
    public var leicaGridEnabled: Bool = false
    public var leicaHorizonEnabled: Bool = true
    public var ccdDateStampEnabled: Bool = true
    public var ccdDateStampYearStyle: DateStampYearStyle = .current
    public var ccdGrainStrength: Double = 0.55
    public var ccdVignetteStrength: Double = 0.45

    public init() {}

    /// 바디 모드 전환 시 해당 모드의 기본 뷰파인더 비율(LEICA 3:2 / CCD 4:3)로 맞춘다.
    public mutating func setBodyMode(_ mode: BodyMode) {
        bodyMode = mode
        aspectRatio = mode.defaultAspectRatio
    }

    public var activePresetTitle: String {
        switch bodyMode {
        case .leica: return leicaPreset.rawValue
        case .ccd: return ccdPreset.displayTitle
        }
    }

    public var activeFilterID: String {
        switch bodyMode {
        case .leica: return "LEICA-\(leicaPreset.rawValue)"
        case .ccd: return "CCD-\(ccdPreset.rawValue)"
        }
    }

    /// 두 모드 공통 토글: 워터마크(LEICA) 또는 날짜 스탬프(CCD)
    public var overlayStampEnabled: Bool {
        get { bodyMode == .leica ? leicaWatermarkEnabled : ccdDateStampEnabled }
        set {
            switch bodyMode {
            case .leica: leicaWatermarkEnabled = newValue
            case .ccd: ccdDateStampEnabled = newValue
            }
        }
    }

    public func resolvedFilterParameters() -> FilterParameters {
        switch bodyMode {
        case .leica:
            return RetroPresets.leica(leicaPreset, exposureEV: exposureEV)
        case .ccd:
            return RetroPresets.ccd(
                ccdPreset,
                grainStrength: ccdGrainStrength,
                vignetteStrength: ccdVignetteStrength,
                exposureEV: exposureEV
            )
        }
    }

    public func leicaMetadata(for date: Date, calendar: Calendar = DateStampFormatter.defaultCalendar()) -> LeicaFrameMetadata {
        LeicaFrameMetadataFactory.make(focalLength: focalLength, preset: leicaPreset, date: date, calendar: calendar)
    }

    public func ccdDateStampText(for date: Date, calendar: Calendar = DateStampFormatter.defaultCalendar()) -> String {
        DateStampFormatter.dateStampText(for: date, calendar: calendar, yearStyle: ccdDateStampYearStyle)
    }

    public func summaryText(for date: Date = Date(), calendar: Calendar = DateStampFormatter.defaultCalendar()) -> String {
        let ev = ExposureDial.label(for: exposureEV)
        switch bodyMode {
        case .leica:
            return "LEICA · \(leicaPreset.rawValue) · \(focalLength.label) · \(aspectRatio.rawValue) · \(ev)"
        case .ccd:
            return "CCD 2004 · \(ccdPreset.wheelTitle) · \(aspectRatio.rawValue) · \(ev)"
        }
    }
}

// MARK: - Date Formatting

public enum DateStampFormatter {
    public static func defaultCalendar(timeZone: TimeZone = .current) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        calendar.locale = Locale(identifier: "ko_KR")
        return calendar
    }

    /// CCD LED 날짜 스탬프: "'26 12 18" / "'04 12 18"
    public static func dateStampText(for date: Date, calendar: Calendar, yearStyle: DateStampYearStyle = .current) -> String {
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        let year = comps.year ?? 2000
        let shortYear: Int
        switch yearStyle {
        case .current:
            shortYear = ((year % 100) + 100) % 100
        case .retro2004:
            shortYear = 4
        }
        return String(format: "'%02d %02d %02d", shortYear, comps.month ?? 1, comps.day ?? 1)
    }

    /// 라이카 하단 프레임 날짜: "2026.12.18"
    public static func leicaDateText(for date: Date, calendar: Calendar) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d.%02d.%02d", c.year ?? 2000, c.month ?? 1, c.day ?? 1)
    }

    /// 라이카 하단 프레임 시간: "21:03"
    public static func leicaTimeText(for date: Date, calendar: Calendar) -> String {
        let c = calendar.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
    }

    /// 연도 뱃지: "'26"
    public static func yearBadgeTitle(for date: Date, calendar: Calendar) -> String {
        let year = calendar.component(.year, from: date)
        return String(format: "'%02d", ((year % 100) + 100) % 100)
    }
}

// MARK: - Leica Frame Metadata

public struct LeicaFrameMetadata: Equatable, Codable {
    public let cameraLabel: String
    public let focalLengthMM: Int
    public let aperture: String
    /// 예: "LEICA LUX · 35mm f/1.4"
    public let signature: String
    /// 예: "SUMMILUX 35 f/1.4 ASPH."
    public let lensName: String
    public let presetCode: String
    /// 예: "2026.12.18"
    public let dateText: String
    /// 예: "21:03"
    public let timeText: String

    public init(
        cameraLabel: String,
        focalLengthMM: Int,
        aperture: String,
        signature: String,
        lensName: String,
        presetCode: String,
        dateText: String,
        timeText: String
    ) {
        self.cameraLabel = cameraLabel
        self.focalLengthMM = focalLengthMM
        self.aperture = aperture
        self.signature = signature
        self.lensName = lensName
        self.presetCode = presetCode
        self.dateText = dateText
        self.timeText = timeText
    }

    public var focalLabel: String { "\(focalLengthMM)mm" }

    /// 하단 프레임 우측 하단 문구: "35mm · STD"
    public var rightBottomText: String { "\(focalLabel) · \(presetCode)" }

    /// 하단 프레임 좌측 하단 문구: 렌즈 이름
    public var secondaryLine: String { lensName }
}

public enum LeicaFrameMetadataFactory {
    public static let cameraLabel = "LEICA LUX"

    public static func make(
        focalLength: LeicaFocalLength,
        preset: LeicaPreset,
        date: Date,
        calendar: Calendar
    ) -> LeicaFrameMetadata {
        LeicaFrameMetadata(
            cameraLabel: cameraLabel,
            focalLengthMM: focalLength.rawValue,
            aperture: focalLength.aperture,
            signature: "\(cameraLabel) · \(focalLength.rawValue)mm \(focalLength.aperture)",
            lensName: focalLength.lensName,
            presetCode: preset.rawValue,
            dateText: DateStampFormatter.leicaDateText(for: date, calendar: calendar),
            timeText: DateStampFormatter.leicaTimeText(for: date, calendar: calendar)
        )
    }
}

// MARK: - Leica White Watermark Frame Layout

public struct LeicaFrameLayout: Equatable {
    public let photoWidth: Int
    public let photoHeight: Int
    public let footerHeight: Int
    public let outputWidth: Int
    public let outputHeight: Int
    public let horizontalPadding: Int
    public let redDotRect: PixelRect
    public let signatureRect: PixelRect
    public let secondaryRect: PixelRect
    public let dateRect: PixelRect
    public let presetRect: PixelRect
    public let signatureFontSize: Double
    public let secondaryFontSize: Double
    public let dateFontSize: Double
    public let presetFontSize: Double
    public let presetFontSizeExtra: Double
    public let footerBackgroundHex: UInt32

    /// 흰색 하단 여백 프레임의 레이아웃(픽셀 단위)을 계산한다.
    public static func make(photoWidth: Int, photoHeight: Int, footerHeight overrideFooter: Int? = nil) -> LeicaFrameLayout {
        let width = max(1, photoWidth)
        let height = max(1, photoHeight)
        let footer = overrideFooter ?? max(48, Int((Double(width) * 0.115).rounded()))
        let outputW = width
        let outputH = height + footer
        let padding = max(10, Int((Double(width) * 0.042).rounded()))
        let footerTop = height

        let dotDiameter = max(8, Int((Double(footer) * 0.20).rounded()))
        let dotX = padding
        let dotY = footerTop + (footer - dotDiameter) / 2
        let redDot = PixelRect(x: dotX, y: dotY, width: dotDiameter, height: dotDiameter)

        let gap = max(6, Int(Double(dotDiameter) * 0.5))
        let textX = dotX + dotDiameter + gap
        let rightWidth = max(20, Int(Double(width) * 0.40))
        let rightX = max(textX + 10, width - padding - rightWidth)
        let leftWidth = max(10, rightX - gap - textX)

        let signatureFont = max(10, Double(footer) * 0.24)
        let secondaryFont = max(8, Double(footer) * 0.145)
        let dateFont = max(10, Double(footer) * 0.205)
        let presetFont = max(8, Double(footer) * 0.135)

        let sigHeight = Int((signatureFont * 1.25).rounded())
        let secHeight = Int((secondaryFont * 1.25).rounded())
        let dateHeight = Int((dateFont * 1.25).rounded())
        let presetHeight = Int((presetFont * 1.25).rounded())

        let topY = footerTop + Int((Double(footer) * 0.19).rounded())
        let rowGap = max(2, Int((Double(footer) * 0.045).rounded()))

        let signatureRect = PixelRect(x: textX, y: topY, width: leftWidth, height: sigHeight)
        let secondaryRect = PixelRect(x: textX, y: topY + sigHeight + rowGap, width: leftWidth, height: secHeight)
        let dateRect = PixelRect(x: rightX, y: topY, width: rightWidth, height: dateHeight)
        let presetRect = PixelRect(x: rightX, y: topY + dateHeight + rowGap, width: rightWidth, height: presetHeight)

        return LeicaFrameLayout(
            photoWidth: width,
            photoHeight: height,
            footerHeight: footer,
            outputWidth: outputW,
            outputHeight: outputH,
            horizontalPadding: padding,
            redDotRect: redDot,
            signatureRect: signatureRect,
            secondaryRect: secondaryRect,
            dateRect: dateRect,
            presetRect: presetRect,
            signatureFontSize: signatureFont,
            secondaryFontSize: secondaryFont,
            dateFontSize: dateFont,
            presetFontSize: presetFont,
            presetFontSizeExtra: max(8, Double(footer) * 0.115),
            footerBackgroundHex: 0xF4F1EA
        )
    }
}

// MARK: - Electronic Level Math

public enum LevelMath {
    /// CoreMotion gravity 기반 롤(라디안)을 화면 방향 기준 수평 기울기(도)로 변환한다.
    /// 가로 모드에서는 기대 중력축이 90° 회전하므로 가장 가까운 90° 기준으로 보정한다.
    public static func tiltDegrees(rawRollRadians: Double, isLandscape: Bool) -> Double {
        let degrees = rawRollRadians * 180.0 / Double.pi
        var value = degrees
        if isLandscape {
            let minus = degrees - 90.0
            let plus = degrees + 90.0
            value = abs(minus) <= abs(plus) ? minus : plus
        }
        while value > 180.0 { value -= 360.0 }
        while value < -180.0 { value += 360.0 }
        return value
    }

    public static func isLevel(tiltDegrees: Double, tolerance: Double = 1.0) -> Bool {
        abs(tiltDegrees) < tolerance
    }

    public static func clamped(tiltDegrees: Double, limit: Double = 25.0) -> Double {
        min(limit, max(-limit, tiltDegrees))
    }

    /// 인디케이터 이동 비율 (-1...1)
    public static func normalizedIndicator(tiltDegrees: Double, limit: Double = 25.0) -> Double {
        clamped(tiltDegrees: tiltDegrees, limit: limit) / limit
    }
}

// MARK: - LED Dot Matrix & CCD Date Stamp Layout

public struct LedDot: Equatable, Hashable {
    public let column: Int
    public let row: Int

    public init(column: Int, row: Int) {
        self.column = column
        self.row = row
    }
}

public enum LedDotMatrix {
    public static let glyphWidth = 5
    public static let glyphHeight = 7
    public static let glyphSpacing = 1

    private static let patterns: [Character: [String]] = [
        "0": [
            "01110",
            "10001",
            "10011",
            "10101",
            "11001",
            "10001",
            "01110"
        ],
        "1": [
            "00100",
            "01100",
            "00100",
            "00100",
            "00100",
            "00100",
            "01110"
        ],
        "2": [
            "01110",
            "10001",
            "00001",
            "00010",
            "00100",
            "01000",
            "11111"
        ],
        "3": [
            "11110",
            "00001",
            "00001",
            "01110",
            "00001",
            "00001",
            "11110"
        ],
        "4": [
            "00010",
            "00110",
            "01010",
            "10010",
            "11111",
            "00010",
            "00010"
        ],
        "5": [
            "11111",
            "10000",
            "11110",
            "00001",
            "00001",
            "10001",
            "01110"
        ],
        "6": [
            "00110",
            "01000",
            "10000",
            "11110",
            "10001",
            "10001",
            "01110"
        ],
        "7": [
            "11111",
            "00001",
            "00010",
            "00100",
            "01000",
            "01000",
            "01000"
        ],
        "8": [
            "01110",
            "10001",
            "10001",
            "01110",
            "10001",
            "10001",
            "01110"
        ],
        "9": [
            "01110",
            "10001",
            "10001",
            "01111",
            "00001",
            "00010",
            "01100"
        ],
        "'": [
            "01100",
            "01000",
            "01000",
            "00000",
            "00000",
            "00000",
            "00000"
        ],
        " ": [
            "00000",
            "00000",
            "00000",
            "00000",
            "00000",
            "00000",
            "00000"
        ]
    ]

    public static func pattern(for character: Character) -> [String] {
        patterns[character] ?? patterns[" "]!
    }

    public static func columns(for text: String) -> Int {
        let count = text.count
        guard count > 0 else { return 0 }
        return count * glyphWidth + (count - 1) * glyphSpacing
    }

    public static func dots(for text: String) -> [LedDot] {
        var result: [LedDot] = []
        var xOffset = 0
        let characters = Array(text)
        for (index, character) in characters.enumerated() {
            let rows = pattern(for: character)
            for (rowIndex, rowString) in rows.enumerated() {
                for (colIndex, bit) in rowString.enumerated() where bit == "1" {
                    result.append(LedDot(column: xOffset + colIndex, row: rowIndex))
                }
            }
            xOffset += glyphWidth
            if index < characters.count - 1 {
                xOffset += glyphSpacing
            }
        }
        return result
    }
}

public struct DateStampLayout: Equatable {
    public let text: String
    public let imageWidth: Int
    public let imageHeight: Int
    public let columns: Int
    public let rows: Int
    public let pitch: Int
    public let dotSize: Int
    public let originX: Int
    public let originY: Int
    public let trailingMargin: Int
    public let bottomMargin: Int

    /// 도트 그리드 전체(패딩 포함) 영역
    public var gridRect: PixelRect {
        PixelRect(x: originX, y: originY, width: columns * pitch, height: rows * pitch)
    }

    /// 실제 잉크(도트)가 그려지는 영역
    public var inkRect: PixelRect {
        PixelRect(
            x: originX,
            y: originY,
            width: max(0, (columns - 1) * pitch + dotSize),
            height: max(0, (rows - 1) * pitch + dotSize)
        )
    }

    public func rect(for dot: LedDot) -> PixelRect {
        PixelRect(
            x: originX + dot.column * pitch,
            y: originY + dot.row * pitch,
            width: dotSize,
            height: dotSize
        )
    }

    /// 우측 하단에 LED 도트 날짜 스탬프를 각인할 레이아웃을 계산한다.
    public static func make(
        imageWidth: Int,
        imageHeight: Int,
        text: String,
        widthFraction: Double = 0.32,
        trailingMarginFraction: Double = 0.035,
        bottomMarginFraction: Double = 0.035
    ) -> DateStampLayout {
        let width = max(1, imageWidth)
        let height = max(1, imageHeight)
        let cols = max(1, LedDotMatrix.columns(for: text))
        let rows = LedDotMatrix.glyphHeight
        let targetWidth = Double(width) * widthFraction
        let pitch = max(2, Int((targetWidth / Double(cols)).rounded()))
        let dotSize = max(1, Int((Double(pitch) * 0.72).rounded()))
        let gridWidth = cols * pitch
        let gridHeight = rows * pitch
        let trailing = max(4, Int((Double(width) * trailingMarginFraction).rounded()))
        let bottom = max(4, Int((Double(height) * bottomMarginFraction).rounded()))
        let x = max(0, width - trailing - gridWidth)
        let y = max(0, height - bottom - gridHeight)
        return DateStampLayout(
            text: text,
            imageWidth: width,
            imageHeight: height,
            columns: cols,
            rows: rows,
            pitch: pitch,
            dotSize: dotSize,
            originX: x,
            originY: y,
            trailingMargin: trailing,
            bottomMargin: bottom
        )
    }
}
