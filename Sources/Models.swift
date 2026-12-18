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

/// 지속광 라이트(토치) ON/OFF — 어두운 곳에서 구도 잡을 때 계속 켜 두는 조명.
/// 전면 카메라에서는 사용할 수 없다(후면 카메라에서만 동작).
public enum TorchSetting: String, CaseIterable, Identifiable, Codable {
    case off
    case on

    public var id: String { rawValue }

    public var isOn: Bool { self == .on }

    public var displayTitle: String {
        switch self {
        case .off: return "끄기"
        case .on: return "켜기"
        }
    }

    public var lcdText: String {
        switch self {
        case .off: return "OFF"
        case .on: return "ON"
        }
    }

    public var symbolName: String {
        switch self {
        case .off: return "flashlight.off.fill"
        case .on: return "flashlight.on.fill"
        }
    }

    public var next: TorchSetting {
        self == .on ? .off : .on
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

// MARK: - iPhone 18 Pro Hardware: Variable Physical Aperture

/// iPhone 18 Pro 48MP Fusion Main(24mm)의 6날 물리 가변 조리개 스톱.
/// `AUTO`는 기존 자동 노출/조리개, 나머지는 실제 물리 조리개 선택값이다.
public enum PhysicalAperture: String, CaseIterable, Identifiable, Codable {
    case auto = "AUTO"
    case f148 = "1.48"
    case f180 = "1.8"
    case f280 = "2.8"
    case f400 = "4.0"

    public var id: String { rawValue }

    /// iPhone 18 Pro 하드웨어가 지원하는 실제 조리개 스톱 (AUTO 제외)
    public static var iPhone18ProStops: [PhysicalAperture] { [.f148, .f180, .f280, .f400] }

    public var fNumber: Double? {
        switch self {
        case .auto: return nil
        case .f148: return 1.48
        case .f180: return 1.8
        case .f280: return 2.8
        case .f400: return 4.0
        }
    }

    public var isAuto: Bool { self == .auto }

    /// 상단 LCD/칩 표기 (예: "f/1.48")
    public var lcdText: String {
        switch self {
        case .auto: return "AUTO"
        case .f148: return "f/1.48"
        case .f180: return "f/1.8"
        case .f280: return "f/2.8"
        case .f400: return "f/4.0"
        }
    }

    public var shortTitle: String { lcdText }

    /// 워터마크/메타데이터용 표기 (예: "f/1.48")
    public var apertureLabel: String { lcdText }

    public var displayTitle: String {
        switch self {
        case .auto: return "AUTO (자동 조리개)"
        case .f148: return "f/1.48 (18 Pro 최대 개방)"
        case .f180: return "f/1.8"
        case .f280: return "f/2.8"
        case .f400: return "f/4.0"
        }
    }

    /// 물리 조리개를 지원하지 않는 렌즈/기기에서 사용할 소프트웨어 보케 폴백.
    public var suggestedBokehFallback: ApertureBlur {
        switch self {
        case .auto: return .off
        case .f148: return .f14
        case .f180: return .f20
        case .f280: return .f28
        case .f400: return .f40
        }
    }

    public var next: PhysicalAperture {
        let all = PhysicalAperture.allCases
        guard let index = all.firstIndex(of: self) else { return .auto }
        return all[(index + 1) % all.count]
    }

    /// KVC로 받은 실수 스톱 목록에서 하드웨어 스톱과 일치하는 항목만 골라낸다.
    public static func matching(fNumbers: [Double], tolerance: Double = 0.03) -> [PhysicalAperture] {
        iPhone18ProStops.filter { stop in
            guard let f = stop.fNumber else { return false }
            return fNumbers.contains { abs($0 - f) <= tolerance }
        }
    }
}

// MARK: - Optical Zoom (Multi-Lens: 0.5x ~ 8x)

/// iPhone 18 Pro 멀티 렌즈(Ultra Wide 13mm ~ Telephoto 200mm) 광학 줌 단계.
public enum OpticalZoomLevel: String, CaseIterable, Identifiable, Codable {
    case x05 = "0.5x"
    case x1 = "1x"
    case x2 = "2x"
    case x4 = "4x"
    case x8 = "8x"

    public var id: String { rawValue }

    /// 가상 멀티카메라 `videoZoomFactor` 기준 배율 (1x = 24mm 메인)
    public var zoomFactor: Double {
        switch self {
        case .x05: return 0.5
        case .x1: return 1.0
        case .x2: return 2.0
        case .x4: return 4.0
        case .x8: return 8.0
        }
    }

    /// 실제 광학 초점거리 (13mm Ultra Wide · 24mm Main · 48mm · 100mm Tele · 200mm)
    public var focalLengthMM: Int {
        switch self {
        case .x05: return 13
        case .x1: return 24
        case .x2: return 48
        case .x4: return 100
        case .x8: return 200
        }
    }

    public var focalLabel: String { "\(focalLengthMM)mm" }

    public var lensName: String {
        switch self {
        case .x05: return "ULTRA WIDE 13 f/2.2"
        case .x1: return "FUSION MAIN 24 f/1.48"
        case .x2: return "FUSION MAIN 48 f/1.48"
        case .x4: return "TELEPHOTO 100 f/2.8"
        case .x8: return "TELEPHOTO 200 f/2.8"
        }
    }

    /// 기본(물리 조리개 AUTO) 렌즈 밝기 표기
    public var defaultApertureLabel: String {
        switch self {
        case .x05: return "f/2.2"
        case .x1, .x2: return "f/1.48"
        case .x4, .x8: return "f/2.8"
        }
    }

    public var usesUltraWide: Bool { self == .x05 }
    public var usesTelephoto: Bool { self == .x4 || self == .x8 }
    /// 물리 가변 조리개는 24mm Fusion Main 렌즈(1x)에서만 지원된다.
    public var supportsPhysicalVariableAperture: Bool { self == .x1 }

    public var next: OpticalZoomLevel {
        let all = OpticalZoomLevel.allCases
        guard let index = all.firstIndex(of: self) else { return .x1 }
        return all[(index + 1) % all.count]
    }

    public static func nearest(toZoomFactor factor: Double) -> OpticalZoomLevel {
        allCases.min(by: { abs($0.zoomFactor - factor) < abs($1.zoomFactor - factor) }) ?? .x1
    }

    /// 기기의 min/max 배율 범위에서 선택 가능한 광학 줌 단계
    public static func availableLevels(minZoom: Double, maxZoom: Double) -> [OpticalZoomLevel] {
        allCases.filter { $0.zoomFactor >= minZoom - 0.001 && $0.zoomFactor <= maxZoom + 0.001 }
    }
}

public enum OpticalZoomMapping {
    /// 목표 배율을 기기 범위로 클램프하고, 가상 멀티카메라의 광학 전환 지점
    /// (`virtualDeviceSwitchOverVideoZoomFactors`)에 12% 이내로 가까우면 그 지점으로 스냅해
    /// 화질 손실 없는 광학 전환을 유도한다.
    public static func resolvedZoomFactor(
        for level: OpticalZoomLevel,
        switchOverFactors: [Double],
        minZoom: Double,
        maxZoom: Double
    ) -> Double {
        let clamped = min(maxZoom, max(minZoom, level.zoomFactor))
        guard clamped > 1.0, !switchOverFactors.isEmpty else { return clamped }
        let nearest = switchOverFactors.min(by: { abs($0 - clamped) < abs($1 - clamped) }) ?? clamped
        if abs(nearest - clamped) <= clamped * 0.12 {
            return min(maxZoom, max(minZoom, nearest))
        }
        return clamped
    }
}

// MARK: - Manual Exposure (Shutter Speed / ISO)

public enum ExposureControlMode: String, CaseIterable, Identifiable, Codable {
    case auto = "AUTO"
    case manual = "M"

    public var id: String { rawValue }
    public var displayTitle: String { self == .auto ? "AUTO" : "MANUAL" }
    public var lcdText: String { rawValue }
    public var next: ExposureControlMode { self == .auto ? .manual : .auto }
}

/// 수동 셔터스피드(1/4000s ~ 1/2s)와 ISO(50 ~ 3200) 스톱·클램프·표기 계산.
public enum ManualExposure {
    public static let minimumShutterSeconds: Double = 1.0 / 4000.0
    public static let maximumShutterSeconds: Double = 1.0 / 2.0
    public static let minimumISO: Double = 50
    public static let maximumISO: Double = 3200

    /// 빠른 셔터 → 느린 셔터 순 (1/4000s ... 1/2s)
    public static let shutterStops: [Double] = [
        1.0 / 4000.0, 1.0 / 2000.0, 1.0 / 1000.0, 1.0 / 500.0, 1.0 / 250.0, 1.0 / 125.0,
        1.0 / 60.0, 1.0 / 30.0, 1.0 / 15.0, 1.0 / 8.0, 1.0 / 4.0, 1.0 / 2.0
    ]

    /// ISO 50 → 3200 (1/3 스톱)
    public static let isoStops: [Double] = [
        50, 64, 80, 100, 125, 160, 200, 250, 320, 400, 500, 640, 800, 1000, 1250, 1600, 2000, 2500, 3200
    ]

    public static func clampedShutter(_ seconds: Double) -> Double {
        guard seconds.isFinite, seconds > 0 else { return 1.0 / 125.0 }
        return min(maximumShutterSeconds, max(minimumShutterSeconds, seconds))
    }

    public static func clampedISO(_ iso: Double) -> Double {
        guard iso.isFinite, iso > 0 else { return 200 }
        return min(maximumISO, max(minimumISO, iso))
    }

    public static func snappedShutter(_ seconds: Double) -> Double {
        let clamped = clampedShutter(seconds)
        return shutterStops.min(by: { abs($0 - clamped) < abs($1 - clamped) }) ?? clamped
    }

    public static func snappedISO(_ iso: Double) -> Double {
        let clamped = clampedISO(iso)
        return isoStops.min(by: { abs($0 - clamped) < abs($1 - clamped) }) ?? clamped
    }

    /// direction +1 = 노출을 더 길게(느린 셔터), -1 = 더 빠르게.
    public static func steppedShutter(_ seconds: Double, by direction: Int) -> Double {
        let current = snappedShutter(seconds)
        guard let index = shutterStops.firstIndex(where: { abs($0 - current) < 0.0001 }) else { return current }
        let next = min(shutterStops.count - 1, max(0, index + direction))
        return shutterStops[next]
    }

    /// direction +1 = ISO 한 단계 위(밝게), -1 = 아래.
    public static func steppedISO(_ iso: Double, by direction: Int) -> Double {
        let current = snappedISO(iso)
        guard let index = isoStops.firstIndex(where: { abs($0 - current) < 0.05 }) else { return current }
        let next = min(isoStops.count - 1, max(0, index + direction))
        return isoStops[next]
    }

    /// 표준 셔터 스톱 표기 (1/4000s ... 1/2s)
    public static func stopLabel(_ seconds: Double) -> String {
        let denominator = Int((1.0 / max(seconds, 0.0000001)).rounded())
        if denominator == 1 { return "1s" }
        return "1/\(max(1, denominator))s"
    }

    /// 실제 센서 셔터 값 표기 — 표준 스톱과 12% 이내면 표준 표기로 스냅한다.
    public static func shutterLabel(_ seconds: Double) -> String {
        let clamped = clampedShutter(seconds)
        if let nearest = shutterStops.min(by: { abs($0 - clamped) < abs($1 - clamped) }),
           abs(nearest - clamped) <= nearest * 0.12 {
            return stopLabel(nearest)
        }
        if clamped >= 0.5 {
            return String(format: "%.1fs", clamped)
        }
        let denominator = max(1, Int((1.0 / clamped).rounded()))
        return "1/\(denominator)s"
    }

    public static func isoLabel(_ iso: Double) -> String {
        "ISO \(Int(clampedISO(iso).rounded()))"
    }
}

/// 실시간 센서 판독값 (device.iso, device.exposureDuration)
public struct LiveExposureReading: Equatable {
    public let iso: Double
    public let shutterSeconds: Double
    public let isManual: Bool

    public init(iso: Double, shutterSeconds: Double, isManual: Bool = false) {
        self.iso = iso
        self.shutterSeconds = shutterSeconds
        self.isManual = isManual
    }

    public var isoText: String { ManualExposure.isoLabel(iso) }
    public var shutterText: String { ManualExposure.shutterLabel(shutterSeconds) }
}

// MARK: - High Resolution Capture (12MP / 24MP / 48MP)

public enum PhotoResolution: String, CaseIterable, Identifiable, Codable {
    case mp12 = "12MP"
    case mp24 = "24MP"
    case mp48 = "48MP"

    public var id: String { rawValue }
    public var shortTitle: String { rawValue }

    public var megapixels: Double {
        switch self {
        case .mp12: return 12
        case .mp24: return 24
        case .mp48: return 48
        }
    }

    public var next: PhotoResolution {
        let all = PhotoResolution.allCases
        guard let index = all.firstIndex(of: self) else { return .mp12 }
        return all[(index + 1) % all.count]
    }

    /// 기기가 지원하는 최대 해상도(MP) 안에서 다음 해상도로 순환한다.
    public func nextClamped(maxMegapixels: Double) -> PhotoResolution {
        let options = PhotoResolution.allCases.filter { $0.megapixels <= max(1, maxMegapixels) + 0.5 }
        guard !options.isEmpty else { return .mp12 }
        guard let currentIndex = options.firstIndex(of: self) else { return options.last ?? .mp12 }
        return options[(currentIndex + 1) % options.count]
    }
}

public struct PhotoDimensions: Equatable, Codable {
    public let width: Int
    public let height: Int

    public init(width: Int, height: Int) {
        self.width = width
        self.height = height
    }

    public var pixelCount: Int { max(0, width) * max(0, height) }
    public var megapixels: Double { Double(pixelCount) / 1_000_000.0 }
}

public enum PhotoResolutionPolicy {
    /// 요청 해상도를 지원 최대 해상도로 클램프한다 (예: 24MP 기기에서 48MP 요청 → 24MP).
    public static func clamped(_ desired: PhotoResolution, maxSupportedMegapixels: Double) -> PhotoResolution {
        let maxMP = max(1, maxSupportedMegapixels)
        if desired.megapixels <= maxMP + 0.5 { return desired }
        return PhotoResolution.allCases.last(where: { $0.megapixels <= maxMP + 0.5 }) ?? .mp12
    }

    /// 기기 포맷이 지원하는 최대 사진 크기 목록에서 목표 해상도(MP)에 가장 가까운 크기를 고른다.
    /// 목표보다 큰 크기만 있으면 가장 가까운(지원 최대) 크기로 클램프된다.
    public static func selectDimensions(_ desired: PhotoResolution, from supported: [PhotoDimensions]) -> PhotoDimensions? {
        let candidates = supported.filter { $0.width > 0 && $0.height > 0 }
        guard !candidates.isEmpty else { return nil }
        let target = desired.megapixels
        return candidates.min(by: { lhs, rhs in
            let lhsDelta = abs(lhs.megapixels - target)
            let rhsDelta = abs(rhs.megapixels - target)
            if abs(lhsDelta - rhsDelta) > 0.0001 { return lhsDelta < rhsDelta }
            return lhs.pixelCount < rhs.pixelCount
        })
    }
}

// MARK: - Real-time Luminance Histogram (32 bins)

public struct LuminanceHistogram: Equatable {
    public static let binCount = 32
    /// 정규화된 빈도 (합 = 1)
    public let bins: [Double]
    public let sampleCount: Int

    public init(bins: [Double], sampleCount: Int) {
        var normalized = bins
        if normalized.count < Self.binCount {
            normalized += [Double](repeating: 0, count: Self.binCount - normalized.count)
        } else if normalized.count > Self.binCount {
            normalized = Array(normalized.prefix(Self.binCount))
        }
        self.bins = normalized
        self.sampleCount = sampleCount
    }

    public static let empty = LuminanceHistogram(
        bins: [Double](repeating: 0, count: LuminanceHistogram.binCount),
        sampleCount: 0
    )

    public var peak: Double { bins.max() ?? 0 }

    /// 그래프 높이용 0...1 (가장 높은 빈을 1로 정규화)
    public var displayHeights: [Double] {
        let peakValue = peak
        guard peakValue > 1e-9 else { return [Double](repeating: 0, count: Self.binCount) }
        return bins.map { min(1.0, $0 / peakValue) }
    }

    public var peakBinIndex: Int? {
        guard peak > 1e-9 else { return nil }
        return bins.firstIndex(where: { abs($0 - peak) < 1e-12 })
    }
}

public enum HistogramCalculator {
    public static let binCount = LuminanceHistogram.binCount

    public static func binIndex(forLuminance luminance: Double, binCount: Int = LuminanceHistogram.binCount) -> Int {
        guard binCount > 0 else { return 0 }
        let clamped = min(1.0, max(0.0, luminance))
        return min(binCount - 1, Int(clamped * Double(binCount)))
    }

    /// Rec.709 휘도 Y' = 0.2126R + 0.7152G + 0.0722B
    public static func luminance(r: Double, g: Double, b: Double) -> Double {
        min(1.0, max(0.0, 0.2126 * r + 0.7152 * g + 0.0722 * b))
    }

    public static func compute(fromLuminances luminances: [Double]) -> LuminanceHistogram {
        guard !luminances.isEmpty else { return .empty }
        var bins = [Double](repeating: 0, count: binCount)
        for luma in luminances {
            bins[binIndex(forLuminance: luma)] += 1
        }
        let total = Double(luminances.count)
        return LuminanceHistogram(bins: bins.map { $0 / total }, sampleCount: luminances.count)
    }

    /// 프리뷰 `CVPixelBuffer`(32BGRA)에서 stride 샘플링으로 32빈 휘도 히스토그램을 계산한다.
    public static func compute(
        fromBGRA bytes: UnsafePointer<UInt8>,
        width: Int,
        height: Int,
        bytesPerRow: Int,
        sampleStride: Int = 8
    ) -> LuminanceHistogram {
        guard width > 0, height > 0, bytesPerRow >= width * 4 else { return .empty }
        let stride = max(1, sampleStride)
        var bins = [Double](repeating: 0, count: binCount)
        var sampleCount = 0
        var y = 0
        while y < height {
            let rowOffset = y * bytesPerRow
            var x = 0
            while x < width {
                let pixel = rowOffset + x * 4
                let b = Double(bytes[pixel]) / 255.0
                let g = Double(bytes[pixel + 1]) / 255.0
                let r = Double(bytes[pixel + 2]) / 255.0
                bins[binIndex(forLuminance: luminance(r: r, g: g, b: b))] += 1
                sampleCount += 1
                x += stride
            }
            y += stride
        }
        guard sampleCount > 0 else { return .empty }
        let total = Double(sampleCount)
        return LuminanceHistogram(bins: bins.map { $0 / total }, sampleCount: sampleCount)
    }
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

// MARK: - Simulated Aperture Out-of-Focus (ApertureBlur)

/// 실제 조리개(F값)를 흉내 내는 아웃포커싱(배경 흐림) 선택지.
/// iPhone 카메라의 물리 조리개는 고정이므로, 선택한 F값에 비례해 배경을 흐리는
/// 보케 강도를 CoreImage(`CIMaskedVariableBlur`)로 합성한다.
/// F값이 작을수록(밝을수록) 블러 반경이 크고, F8.0은 0(전체 또렷)이다.
public enum ApertureBlur: String, CaseIterable, Identifiable, Codable {
    case off
    case f14
    case f20
    case f28
    case f40
    case f80

    public var id: String { rawValue }

    /// 조리개 F값 (OFF = nil)
    public var fNumber: Double? {
        switch self {
        case .off: return nil
        case .f14: return 1.4
        case .f20: return 2.0
        case .f28: return 2.8
        case .f40: return 4.0
        case .f80: return 8.0
        }
    }

    /// 상단 LCD 실시간 표기 (예: "F1.4")
    public var lcdText: String {
        switch self {
        case .off: return "F--"
        case .f14: return "F1.4"
        case .f20: return "F2.0"
        case .f28: return "F2.8"
        case .f40: return "F4.0"
        case .f80: return "F8.0"
        }
    }

    /// 컨트롤 칩에 표시되는 짧은 이름
    public var shortTitle: String {
        self == .off ? "OFF" : lcdText
    }

    /// 가이드/치트시트용 표기 (예: "f/1.4")
    public var apertureLabel: String {
        guard let fNumber = fNumber else { return "OFF" }
        return String(format: "f/%.1f", fNumber)
    }

    /// 선택지 설명
    public var displayTitle: String {
        switch self {
        case .off: return "OFF (원본)"
        case .f14: return "F1.4 (강한 아웃포커싱)"
        case .f20: return "F2.0 (인물)"
        case .f28: return "F2.8 (스냅)"
        case .f40: return "F4.0 (선명)"
        case .f80: return "F8.0 (전체 또렷)"
        }
    }

    /// 0...1 블러 강도. F1.4 = 1.0(최대), F8.0/OFF = 0.
    /// `(1/F - 1/8) / (1/1.4 - 1/8)` 로 F값이 커질수록 단조 감소한다.
    public var blurStrength: Double {
        guard let f = fNumber, f < 8.0, f > 0 else { return 0.0 }
        let reference = 1.0 / 1.4 - 1.0 / 8.0
        let raw = (1.0 / f - 1.0 / 8.0) / reference
        return min(1.0, max(0.0, raw))
    }

    /// 짧은 변 대비 최대 블러 반경 비율 (F1.4에서 2.4%)
    public static let maxBlurRadiusFraction: Double = 0.024

    /// 짧은 변 대비 블러 반경 비율
    public var blurRadiusFraction: Double {
        blurStrength * Self.maxBlurRadiusFraction
    }

    /// 픽셀 단위 블러 반경 (F1.4 최대 → F8.0/OFF 0)
    public func blurRadius(forMinSide minSide: CGFloat) -> CGFloat {
        max(0, minSide) * CGFloat(blurRadiusFraction)
    }

    /// 컨트롤 칩/퀵메뉴에서 한 번에 다음 F값으로 순환
    public var next: ApertureBlur {
        let all = ApertureBlur.allCases
        guard let index = all.firstIndex(of: self) else { return .off }
        return all[(index + 1) % all.count]
    }
}

/// 이름 그대로의 별칭: 시뮬레이션 조리개.
public typealias SimulatedAperture = ApertureBlur

// MARK: - Simulated DSLR Exposure Readout (top LCD)

public struct DslrExposureReadout: Equatable {
    public let bodyBadgeText: String
    public let shutterText: String
    public let apertureText: String
    public let isoText: String
    public let evText: String
    public let ratioText: String
    public let filterText: String
    /// 현재 광학 줌 기준 실제 초점거리 표기 (예: "24mm")
    public let focalText: String

    public init(bodyBadgeText: String, shutterText: String, apertureText: String, isoText: String, evText: String, ratioText: String, filterText: String, focalText: String = "") {
        self.bodyBadgeText = bodyBadgeText
        self.shutterText = shutterText
        self.apertureText = apertureText
        self.isoText = isoText
        self.evText = evText
        self.ratioText = ratioText
        self.filterText = filterText
        self.focalText = focalText
    }
}

/// 상단 LCD 바에 표시할 셔터스피드/조리개/ISO 값.
/// 실시간 센서 판독(`LiveExposureReading`)이 있으면 실제 `device.iso`/`device.exposureDuration` 값을 우선 표시하고,
/// 없으면 시뮬레이션 값으로 폴백한다.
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

    /// 상단 LCD 조리개 표기 — 실제 물리 조리개(PHYS) > 소프트웨어 보케(SIM) > 기존 시뮬레이션 순.
    public static func apertureText(for settings: RetroSettings, physicalApertureSupported: Bool = true) -> String {
        if settings.physicalAperture != .auto {
            let effectiveSupport = physicalApertureSupported && settings.zoomLevel.supportsPhysicalVariableAperture
            if effectiveSupport {
                return "PHYS \(settings.physicalAperture.lcdText)"
            }
            // 물리 조리개 미지원 렌즈: 소프트웨어 보케 폴백을 SIM으로 표시
            if settings.apertureBlur != .off {
                return "SIM \(settings.apertureBlur.lcdText)"
            }
            return "SIM \(settings.physicalAperture.suggestedBokehFallback.lcdText)"
        }
        // 아웃포커싱 F값을 선택했으면 상단 LCD에 그 F값을 SIM으로 실시간 표기한다.
        if settings.apertureBlur != .off {
            return "SIM \(settings.apertureBlur.lcdText)"
        }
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

    /// 수동 노출 설정값/실시간 센서 판독값 표기
    public static func shutterText(seconds: Double) -> String {
        ManualExposure.shutterLabel(seconds)
    }

    public static func isoText(isoValue: Double) -> String {
        ManualExposure.isoLabel(isoValue)
    }

    public static func readout(
        for settings: RetroSettings,
        liveExposure: LiveExposureReading? = nil,
        physicalApertureSupported: Bool = true
    ) -> DslrExposureReadout {
        let shutter: String
        let iso: String
        if let live = liveExposure {
            shutter = shutterText(seconds: live.shutterSeconds)
            iso = isoText(isoValue: live.iso)
        } else if settings.exposureMode == .manual {
            shutter = shutterText(seconds: settings.manualShutterSeconds)
            iso = isoText(isoValue: settings.manualISO)
        } else {
            shutter = shutterText(for: settings.exposureEV)
            iso = isoText(for: settings)
        }
        return DslrExposureReadout(
            bodyBadgeText: settings.bodyMode.displayTitle,
            shutterText: shutter,
            apertureText: apertureText(for: settings, physicalApertureSupported: physicalApertureSupported),
            isoText: iso,
            evText: ExposureDial.label(for: settings.exposureEV),
            ratioText: settings.aspectRatio.rawValue,
            filterText: settings.activePresetTitle,
            focalText: settings.zoomLevel.focalLabel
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
    /// 선택한 시뮬레이션 조리개(F값) — 배경 흐림(아웃포커싱) 강도
    public var apertureBlur: ApertureBlur = .off
    /// 지속광 라이트(토치) ON/OFF — 후면 카메라에서만 동작
    public var torch: TorchSetting = .off
    /// iPhone 18 Pro 물리 가변 조리개 (AUTO / f/1.48 / f/1.8 / f/2.8 / f/4.0)
    public var physicalAperture: PhysicalAperture = .auto
    /// 멀티 렌즈 광학 줌 (0.5x 13mm ~ 8x 200mm)
    public var zoomLevel: OpticalZoomLevel = .x1
    /// 고해상도 촬영 (12MP / 24MP / 48MP, 기기 지원 범위로 클램프)
    public var photoResolution: PhotoResolution = .mp12
    /// 노출 모드 (AUTO / M 수동)
    public var exposureMode: ExposureControlMode = .auto
    /// 수동 셔터스피드(초) 1/4000 ~ 1/2
    public var manualShutterSeconds: Double = 1.0 / 125.0
    /// 수동 ISO 50 ~ 3200
    public var manualISO: Double = 200
    /// 실시간 노출 히스토그램 표시 여부
    public var histogramEnabled: Bool = true

    public init() {}

    /// 지속광 라이트 사용 가능 여부 (전면 카메라는 비활성/무시)
    public var torchAvailable: Bool {
        cameraPosition == .back
    }

    /// LCD 상태 표시용: 후면 카메라에서 실제로 라이트가 켜져 있는 상태인지
    public var isTorchActive: Bool {
        torch == .on && cameraPosition == .back
    }

    /// 실제 기기에 적용할 유효 토치 상태 — 전면 카메라이거나 토치가 없는 기기면 항상 off
    public func effectiveTorchMode(hasTorch: Bool) -> TorchSetting {
        (torch == .on && cameraPosition == .back && hasTorch) ? .on : .off
    }

    /// 장면 가이드(ProGuideScene)의 추천 세팅을 한 번에 적용한다.
    /// 바디 모드(비율 포함)·프리셋·초점거리·EV·아웃포커싱 F값이 함께 바뀐다.
    public mutating func applyProGuideScene(_ scene: ProGuideScene) {
        setBodyMode(scene.recommendedBodyMode)
        leicaPreset = scene.recommendedLeicaPreset
        ccdPreset = scene.recommendedCCDPreset
        focalLength = scene.recommendedFocalLength
        exposureEV = ExposureDial.snapped(scene.recommendedEV)
        apertureBlur = scene.suggestedAperture
    }

    /// 현재 세팅이 장면 가이드의 추천 세팅과 일치하는지 여부 (버튼 "적용됨" 표시용)
    public func matchesProGuideScene(_ scene: ProGuideScene) -> Bool {
        guard bodyMode == scene.recommendedBodyMode,
              focalLength == scene.recommendedFocalLength,
              abs(exposureEV - ExposureDial.snapped(scene.recommendedEV)) < 0.001,
              apertureBlur == scene.suggestedAperture else { return false }
        switch scene.recommendedBodyMode {
        case .leica: return leicaPreset == scene.recommendedLeicaPreset
        case .ccd: return ccdPreset == scene.recommendedCCDPreset
        }
    }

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

    /// 현재 설정 기준 조리개 표기 (실제 물리 조리개 > 소프트웨어 보케 > 렌즈 기본값)
    public func resolvedApertureLabel(physicalApertureSupported: Bool = true) -> String {
        if physicalAperture != .auto, physicalApertureSupported, zoomLevel.supportsPhysicalVariableAperture {
            return physicalAperture.apertureLabel
        }
        if apertureBlur != .off {
            return apertureBlur.apertureLabel
        }
        if physicalAperture != .auto {
            return physicalAperture.suggestedBokehFallback.apertureLabel
        }
        return zoomLevel.defaultApertureLabel
    }

    public func leicaMetadata(
        for date: Date,
        calendar: Calendar = DateStampFormatter.defaultCalendar(),
        physicalApertureSupported: Bool = true
    ) -> LeicaFrameMetadata {
        LeicaFrameMetadataFactory.make(
            zoomLevel: zoomLevel,
            aperture: resolvedApertureLabel(physicalApertureSupported: physicalApertureSupported),
            preset: leicaPreset,
            date: date,
            calendar: calendar
        )
    }

    public func ccdDateStampText(for date: Date, calendar: Calendar = DateStampFormatter.defaultCalendar()) -> String {
        DateStampFormatter.dateStampText(for: date, calendar: calendar, yearStyle: ccdDateStampYearStyle)
    }

    public func summaryText(for date: Date = Date(), calendar: Calendar = DateStampFormatter.defaultCalendar()) -> String {
        let ev = ExposureDial.label(for: exposureEV)
        switch bodyMode {
        case .leica:
            return "LEICA · \(leicaPreset.rawValue) · \(zoomLevel.focalLabel) · \(aspectRatio.rawValue) · \(ev)"
        case .ccd:
            return "CCD 2004 · \(ccdPreset.wheelTitle) · \(aspectRatio.rawValue) · \(ev)"
        }
    }
}

// MARK: - Beginner Pro Guide (Scene Presets & Cheat Sheet)

/// 초보자용 프로 촬영 가이드 — 뷰파인더 구도 오버레이 종류
public enum ProGuideOverlayKind: String, Codable {
    case portraitEyeline
    case streetDiagonal
    case landscapeThirds
    case foodCafeAngles
    case nightVerticals
}

/// 초보자용 프로 촬영 가이드 — 5가지 장면 프리셋
public enum ProGuideScene: String, CaseIterable, Identifiable, Codable {
    case portrait
    case street
    case landscape
    case foodCafe
    case night

    public var id: String { rawValue }

    /// 장면 선택 칩 표기 (인물 · 거리 · 풍경 · 카페 · 야경)
    public var chipTitle: String {
        switch self {
        case .portrait: return "인물"
        case .street: return "거리"
        case .landscape: return "풍경"
        case .foodCafe: return "카페"
        case .night: return "야경"
        }
    }

    public var displayTitle: String {
        switch self {
        case .portrait: return "인물"
        case .street: return "거리·스냅"
        case .landscape: return "풍경·여행"
        case .foodCafe: return "음식·카페"
        case .night: return "야경·실내"
        }
    }

    public var symbolName: String {
        switch self {
        case .portrait: return "person.crop.circle"
        case .street: return "figure.walk"
        case .landscape: return "mountain.2"
        case .foodCafe: return "cup.and.saucer"
        case .night: return "moon.stars"
        }
    }

    /// 추천 바디 모드
    public var recommendedBodyMode: BodyMode {
        switch self {
        case .portrait, .street, .landscape: return .leica
        case .foodCafe, .night: return .ccd
        }
    }

    /// 추천 LEICA 프리셋 (바디 모드가 LEICA일 때 적용)
    public var recommendedLeicaPreset: LeicaPreset {
        switch self {
        case .portrait: return .std
        case .street: return .chr
        case .landscape: return .viv
        case .foodCafe, .night: return .std
        }
    }

    /// 추천 CCD 프리셋 (바디 모드가 CCD일 때 적용)
    public var recommendedCCDPreset: CCDPreset {
        switch self {
        case .foodCafe: return .softGlow
        case .night: return .ccd2004
        case .portrait, .street, .landscape: return .ccd2004
        }
    }

    /// 추천 프리셋 이름 (예: "STD", "CHR", "SOFT GLOW")
    public var recommendedPresetTitle: String {
        switch recommendedBodyMode {
        case .leica: return recommendedLeicaPreset.rawValue
        case .ccd: return recommendedCCDPreset.displayTitle
        }
    }

    /// 추천 초점거리 (28 / 35 / 50mm)
    public var recommendedFocalLength: LeicaFocalLength {
        switch self {
        case .portrait: return .mm50
        case .street: return .mm35
        case .landscape: return .mm28
        case .foodCafe: return .mm35
        case .night: return .mm28
        }
    }

    /// 추천 노출 보정 EV (1/3 스톱 값)
    public var recommendedEV: Double {
        switch self {
        case .portrait, .street, .landscape: return 0.0
        case .foodCafe: return 0.33
        case .night: return -0.67
        }
    }

    /// 추천 아웃포커싱 F값 — 인물 F1.4 · 음식/카페 F2.0 · 거리 F4.0 · 풍경 F8.0 · 야경 F1.4
    public var suggestedAperture: ApertureBlur {
        switch self {
        case .portrait, .night: return .f14
        case .foodCafe: return .f20
        case .street: return .f40
        case .landscape: return .f80
        }
    }

    /// 추천 조리개 표기 (예: "f/1.4")
    public var suggestedApertureLabel: String {
        suggestedAperture.apertureLabel
    }

    /// 추천 조리개 LCD 표기 (예: "F1.4")
    public var suggestedApertureLCDText: String {
        suggestedAperture.lcdText
    }

    /// 구도 규칙 한 줄 제목
    public var compositionRuleTitle: String {
        switch self {
        case .portrait: return "상단 1/3 아이라인"
        case .street: return "35mm 2/3 스냅 포인트"
        case .landscape: return "삼분할 지평선"
        case .foodCafe: return "45° 사광 / 탑뷰"
        case .night: return "하이라이트 억제 -0.7 EV"
        }
    }

    /// 1~2줄 쉬운 설명
    public var tipText: String {
        switch self {
        case .portrait:
            return "얼굴을 화면 위 1/3 선에 두고, 50mm로 인물에게 한 걸음 다가가 보세요."
        case .street:
            return "35mm 화각으로 2~3걸음 거리의 사람·간판을 담아 보세요. 프레임 안 2/3만 써도 좋아요."
        case .landscape:
            return "하늘이나 땅을 가로 1/3 선에 맞추고, 수평계가 초록불일 때 셔터를 누르세요."
        case .foodCafe:
            return "창가에서 45°로 빛을 받게 두고, 접시를 위에서(탑뷰) 또는 45°로 담아 보세요."
        case .night:
            return "네온·가로등이 하얗게 날아가지 않게 노출을 낮추고, 건물 수직선에 맞춰 담아 보세요."
        }
    }

    /// 왜 이 F값을 추천하는지 1줄 설명
    public var apertureExplanation: String {
        switch self {
        case .portrait:
            return "f/1.4는 배경을 부드럽게 날려 인물을 돋보이게 합니다."
        case .street:
            return "f/4.0은 주인공은 선명하게, 배경은 살짝만 흐리게 해 거리 스냅에 잘 맞습니다."
        case .landscape:
            return "f/8.0은 먼 풍경까지 전체를 또렷하게 담는 기본값입니다."
        case .foodCafe:
            return "f/2.0은 음식 주변만 은은하게 흐려 접시를 돋보이게 합니다."
        case .night:
            return "f/1.4는 어두운 밤에 빛을 최대한 모으고 배경 불빛을 부드럽게 날립니다."
        }
    }

    /// 뷰파인더 구도 가이드 선 종류
    public var overlayKind: ProGuideOverlayKind {
        switch self {
        case .portrait: return .portraitEyeline
        case .street: return .streetDiagonal
        case .landscape: return .landscapeThirds
        case .foodCafe: return .foodCafeAngles
        case .night: return .nightVerticals
        }
    }

    /// 실시간 한 줄 코칭 배너 문구
    public var coachLine: String {
        "\(compositionRuleTitle) · \(suggestedApertureLCDText) · \(recommendedFocalLength.label) · \(ExposureDial.label(for: recommendedEV))"
    }
}

/// 초보자 치트시트 분류
public enum ProCheatSheetCategory: String, CaseIterable, Identifiable, Codable {
    case aperture
    case focalLength
    case exposure

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .aperture: return "조리개 (F값) · 아웃포커싱"
        case .focalLength: return "초점거리 (화각)"
        case .exposure: return "노출 (EV 밝기)"
        }
    }

    public var symbolName: String {
        switch self {
        case .aperture: return "camera.aperture"
        case .focalLength: return "viewfinder"
        case .exposure: return "plusminus"
        }
    }
}

/// 초보자 치트시트 1줄 항목
public struct ProCheatSheetItem: Equatable, Hashable, Identifiable, Codable {
    public let id: String
    public let category: ProCheatSheetCategory
    public let value: String
    public let title: String
    public let explanation: String

    public init(id: String, category: ProCheatSheetCategory, value: String, title: String, explanation: String) {
        self.id = id
        self.category = category
        self.value = value
        self.title = title
        self.explanation = explanation
    }
}

public enum ProGuideCheatSheet {
    /// 조리개·초점거리·노출을 어려운 용어 없이 풀어 쓴 안내
    public static let introNote = "iPhone 18 Pro의 24mm 메인 카메라는 물리 가변 조리개(f/1.48~f/4.0)를 지원하고, 그 밖의 렌즈에서는 실제 조리개가 고정되어 있어요. 이 앱은 물리 조리개(PHYS)를 우선 적용하고, 선택한 F값만큼 배경을 흐리는 소프트웨어 아웃포커싱(보케, SIM)과 초점거리(화각), 노출(EV), 색감, 구도 가이드로 프로 감성을 만들어 냅니다."

    public static let items: [ProCheatSheetItem] = [
        ProCheatSheetItem(id: "ap-f14", category: .aperture, value: "f/1.4", title: "강한 아웃포커싱", explanation: "배경이 크게 뭉개지고 인물·주인공만 또렷하게 남아요."),
        ProCheatSheetItem(id: "ap-f20", category: .aperture, value: "f/2.0", title: "인물·음식", explanation: "주인공은 선명하게, 뒤 배경은 부드럽게 흐려져요."),
        ProCheatSheetItem(id: "ap-f28", category: .aperture, value: "f/2.8", title: "스냅", explanation: "배경이 살짝 흐려지며 주인공과 주변 분위기가 함께 담겨요."),
        ProCheatSheetItem(id: "ap-f40", category: .aperture, value: "f/4.0", title: "선명", explanation: "배경 흐림이 적어 거리 풍경과 함께 인물을 담기 좋아요."),
        ProCheatSheetItem(id: "ap-f80", category: .aperture, value: "f/8.0", title: "전체 또렷", explanation: "화면 안 모든 것이 또렷해요. 풍경·건축·단체 사진에 좋아요."),
        ProCheatSheetItem(id: "fl-28", category: .focalLength, value: "28mm", title: "넓게 담기", explanation: "화각이 넓어 풍경·야경·좁은 실내를 시원하게 담아요."),
        ProCheatSheetItem(id: "fl-35", category: .focalLength, value: "35mm", title: "사람 눈 느낌", explanation: "거리 스냅·카페에서 가장 자연스러운 화각이에요."),
        ProCheatSheetItem(id: "fl-50", category: .focalLength, value: "50mm", title: "인물 클로즈업", explanation: "배경을 덜 담고 인물·디테일에 집중할 때 좋아요."),
        ProCheatSheetItem(id: "ev-m07", category: .exposure, value: "-0.7 EV", title: "어둡게 (하이라이트 보호)", explanation: "네온·가로등·밝은 하늘이 하얗게 날아가지 않게 해요."),
        ProCheatSheetItem(id: "ev-0", category: .exposure, value: "0.0 EV", title: "기본 밝기", explanation: "카메라가 계산한 기본 밝기예요. 대부분의 장면에 잘 맞아요."),
        ProCheatSheetItem(id: "ev-p03", category: .exposure, value: "+0.3 EV", title: "살짝 밝게", explanation: "카페·음식·실내처럼 조금 밝게 보여 주고 싶을 때 좋아요."),
        ProCheatSheetItem(id: "ev-p07", category: .exposure, value: "+0.7 EV", title: "밝게 (역광 보정)", explanation: "역광에서 얼굴이 어둡게 나올 때 밝기를 올려요.")
    ]

    public static func items(for category: ProCheatSheetCategory) -> [ProCheatSheetItem] {
        items.filter { $0.category == category }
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

    /// 광학 줌(13/24/48/100/200mm)과 조리개 표기를 워터마크 메타데이터에 반영한다.
    public static func make(
        zoomLevel: OpticalZoomLevel,
        aperture: String,
        preset: LeicaPreset,
        date: Date,
        calendar: Calendar
    ) -> LeicaFrameMetadata {
        let focalMM = zoomLevel.focalLengthMM
        return LeicaFrameMetadata(
            cameraLabel: cameraLabel,
            focalLengthMM: focalMM,
            aperture: aperture,
            signature: "\(cameraLabel) · \(focalMM)mm \(aperture)",
            lensName: zoomLevel.lensName,
            presetCode: preset.rawValue,
            dateText: DateStampFormatter.leicaDateText(for: date, calendar: calendar),
            timeText: DateStampFormatter.leicaTimeText(for: date, calendar: calendar)
        )
    }

    /// 기존 28/35/50 프레임라인 초점거리용 팩토리(호환용).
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
