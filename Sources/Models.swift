import Foundation

// MARK: - Body Mode

/// 두 가지 바디 모드: 라이카 M/Q 계열 레인지파인더 감성과 2000년대 CCD 디카 감성.
public enum BodyMode: String, CaseIterable, Identifiable, Codable {
    case leica
    case ccd
    case canon
    case nikon
    case fuji
    case kodak
    case hasselblad
    case contax
    case polaroid

    public var id: String { rawValue }

    /// 상단 LCD 바/바디 스위치에 표시되는 이름
    public var displayTitle: String {
        switch self {
        case .leica: return "LEICA M"
        case .ccd: return "CCD 2004"
        case .canon: return "CANON EOS"
        case .nikon: return "NIKON FM"
        case .fuji: return "FUJIFILM"
        case .kodak: return "KODAK"
        case .hasselblad: return "HASSELBLAD 500C/M"
        case .contax: return "CONTAX T2"
        case .polaroid: return "POLAROID SX-70"
        }
    }

    public var shortTitle: String {
        switch self {
        case .leica: return "LEICA"
        case .ccd: return "CCD"
        case .canon: return "CANON"
        case .nikon: return "NIKON"
        case .fuji: return "FUJI"
        case .kodak: return "KODAK"
        case .hasselblad: return "500C/M"
        case .contax: return "CONTAX"
        case .polaroid: return "SX-70"
        }
    }

    /// 브랜드 모델 다이얼에 새기는 대표 카메라 모델명 (LEICA M6 · CANON AE-1 · NIKON FM2 …).
    public var dialTitle: String {
        switch self {
        case .leica: return "LEICA M6"
        case .ccd: return "CCD 2004"
        case .canon: return "CANON AE-1"
        case .nikon: return "NIKON FM2"
        case .fuji: return "FUJI X100"
        case .kodak: return "KODAK GOLD"
        case .hasselblad: return "HB 500C/M"
        case .contax: return "CONTAX T2"
        case .polaroid: return "SX-70"
        }
    }

    public var tagline: String {
        switch self {
        case .leica: return "RANGEFINDER · BRIGHT FRAME LINES"
        case .ccd: return "DIGITAL COMPACT · 4:3"
        case .canon: return "PORTRAIT WARM · IXY COMPACT"
        case .nikon: return "CLASSIC COOL · VIVID SHARP"
        case .fuji: return "CLASSIC CHROME · X100 EMERALD"
        case .kodak: return "GOLD 200 · WARM GOLD FILM"
        case .hasselblad: return "6×6 MEDIUM FORMAT · WAIST-LEVEL"
        case .contax: return "CARL ZEISS T* · TITANIUM GOLD"
        case .polaroid: return "INSTANT FILM · WHITE FRAME"
        }
    }

    /// 모드 전환 시 기본으로 잡히는 화면 비율
    public var defaultAspectRatio: AspectRatio {
        switch self {
        case .leica: return .r3x2
        case .ccd: return .r4x3
        case .canon: return .r4x3
        case .nikon: return .r3x2
        case .fuji: return .r3x2
        case .kodak: return .r3x2
        case .hasselblad: return .r1x1
        case .contax: return .r3x2
        case .polaroid: return .r1x1
        }
    }

    /// 이 바디 모드가 사용하는 브랜드 UI 테마
    public var brandTheme: CameraBrandTheme {
        switch self {
        case .leica: return .leica
        case .ccd: return .retroCCD
        case .canon: return .canon
        case .nikon: return .nikon
        case .fuji: return .fuji
        case .kodak: return .kodak
        case .hasselblad: return .hasselblad
        case .contax: return .contax
        case .polaroid: return .polaroid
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

// MARK: - Canon / Nikon / Fuji / Kodak / Individual Camera Presets

// Canon: 화사하고 맑은 피부톤(캐논 웜)과 2000년대 캐논 디카 감성(캐논 IXY)
public enum CanonPreset: String, CaseIterable, Identifiable, Codable {
    case portrait
    case ixy

    public var id: String { rawValue }

    public var displayTitle: String {
        switch self {
        case .portrait: return "캐논 웜"
        case .ixy: return "캐논 IXY"
        }
    }

    /// 휠/칩용 짧은 영문 이름
    public var wheelTitle: String {
        switch self {
        case .portrait: return "WARM"
        case .ixy: return "IXY"
        }
    }

    public var shortKorean: String {
        switch self {
        case .portrait: return "화사한 피부톤"
        case .ixy: return "2000년대 캐논 디카"
        }
    }

    public var filmLook: FilmLook {
        switch self {
        case .portrait: return .canonPortrait
        case .ixy: return .canonIXY
        }
    }

    public var next: CanonPreset {
        let all = CanonPreset.allCases
        guard let index = all.firstIndex(of: self) else { return .portrait }
        return all[(index + 1) % all.count]
    }
}

// Nikon: 깊고 묵직한 하늘 블루·선명한 그린(니콘 클래식 / 니콘 비비드)
public enum NikonPreset: String, CaseIterable, Identifiable, Codable {
    case classic
    case vivid

    public var id: String { rawValue }

    public var displayTitle: String {
        switch self {
        case .classic: return "니콘 클래식"
        case .vivid: return "니콘 비비드"
        }
    }

    public var wheelTitle: String {
        switch self {
        case .classic: return "CLASSIC"
        case .vivid: return "VIVID"
        }
    }

    public var shortKorean: String {
        switch self {
        case .classic: return "깊은 하늘·묵직한 색"
        case .vivid: return "선명한 그린·샤프"
        }
    }

    public var filmLook: FilmLook {
        switch self {
        case .classic: return .nikonClassic
        case .vivid: return .nikonVivid
        }
    }

    public var next: NikonPreset {
        let all = NikonPreset.allCases
        guard let index = all.firstIndex(of: self) else { return .classic }
        return all[(index + 1) % all.count]
    }
}

// Fuji: 에메랄드 그린·실버 톤의 클래식 크롬 / 청량한 시안·에메랄드 X100 스냅
public enum FujiPreset: String, CaseIterable, Identifiable, Codable {
    case classicChrome
    case x100

    public var id: String { rawValue }

    public var displayTitle: String {
        switch self {
        case .classicChrome: return "클래식 크롬"
        case .x100: return "후지 X100"
        }
    }

    public var wheelTitle: String {
        switch self {
        case .classicChrome: return "CHROME"
        case .x100: return "X100"
        }
    }

    public var shortKorean: String {
        switch self {
        case .classicChrome: return "에메랄드·실버 톤"
        case .x100: return "청량한 시안·에메랄드"
        }
    }

    public var filmLook: FilmLook {
        switch self {
        case .classicChrome: return .fujiClassicChrome
        case .x100: return .fujiX100
        }
    }

    public var next: FujiPreset {
        let all = FujiPreset.allCases
        guard let index = all.firstIndex(of: self) else { return .classicChrome }
        return all[(index + 1) % all.count]
    }
}

// Hasselblad 500C/M: 6×6 중형 필름의 묵직한 계조·풍부한 암부·자연스러운 하이라이트
public enum HasselbladPreset: String, CaseIterable, Identifiable, Codable {
    case mediumFormat

    public var id: String { rawValue }

    public var displayTitle: String {
        switch self {
        case .mediumFormat: return "500C/M"
        }
    }

    public var wheelTitle: String {
        switch self {
        case .mediumFormat: return "500C/M"
        }
    }

    public var shortKorean: String {
        switch self {
        case .mediumFormat: return "6×6 중형 필름"
        }
    }

    public var filmLook: FilmLook { .hasselblad500 }

    public var next: HasselbladPreset { .mediumFormat }
}

// Contax T2: 칼자이스 T* 렌즈 감성의 선명한 콘트라스트·맑은 색감·미세한 90s 플래시 글로우
public enum ContaxPreset: String, CaseIterable, Identifiable, Codable {
    case tStar

    public var id: String { rawValue }

    public var displayTitle: String {
        switch self {
        case .tStar: return "T2 · T*"
        }
    }

    public var wheelTitle: String {
        switch self {
        case .tStar: return "T*"
        }
    }

    public var shortKorean: String {
        switch self {
        case .tStar: return "칼자이스 T* · 90s 글로우"
        }
    }

    public var filmLook: FilmLook { .contaxT2 }

    public var next: ContaxPreset { .tStar }
}

// Polaroid SX-70: 따뜻한 빈티지 크림 하이라이트·소프트 콘트라스트·바랜 즉석필름 톤
public enum PolaroidPreset: String, CaseIterable, Identifiable, Codable {
    case sx70

    public var id: String { rawValue }

    public var displayTitle: String {
        switch self {
        case .sx70: return "SX-70"
        }
    }

    public var wheelTitle: String {
        switch self {
        case .sx70: return "SX-70"
        }
    }

    public var shortKorean: String {
        switch self {
        case .sx70: return "빈티지 즉석필름"
        }
    }

    public var filmLook: FilmLook { .polaroidSX70 }

    public var next: PolaroidPreset { .sx70 }
}

// Kodak: 골드 옐로우·따뜻한 필름 감성
public enum KodakPreset: String, CaseIterable, Identifiable, Codable {
    case gold200

    public var id: String { rawValue }

    public var displayTitle: String {
        switch self {
        case .gold200: return "골드 200"
        }
    }

    public var wheelTitle: String {
        switch self {
        case .gold200: return "GOLD"
        }
    }

    public var shortKorean: String {
        switch self {
        case .gold200: return "골드 옐로우 필름"
        }
    }

    public var filmLook: FilmLook {
        switch self {
        case .gold200: return .kodakGold200
        }
    }

    public var next: KodakPreset { .gold200 }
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
        case .canon:
            return "F2.8"
        case .nikon:
            return "F2.0"
        case .fuji:
            return settings.fujiPreset == .x100 ? "F2.0" : "F2.8"
        case .kodak:
            return "F2.8"
        case .hasselblad:
            return "F2.8"
        case .contax:
            return "F2.8"
        case .polaroid:
            return "F8.0"
        }
    }

    public static func isoText(for settings: RetroSettings) -> String {
        switch settings.bodyMode {
        case .leica:
            return settings.focalLength == .mm35 && settings.exposureEV >= 1.0 ? "ISO 100" : "ISO 200"
        case .ccd:
            return "ISO 100"
        case .canon:
            return "ISO 100"
        case .nikon:
            return "ISO 200"
        case .fuji:
            return settings.fujiPreset == .x100 ? "ISO 400" : "ISO 200"
        case .kodak:
            return "ISO 200"
        case .hasselblad:
            return "ISO 100"
        case .contax:
            return "ISO 200"
        case .polaroid:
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

    // MARK: - Canon (캐논 웜 / 캐논 IXY)

    public static func canon(
        _ preset: CanonPreset,
        grainStrength: Double,
        vignetteStrength: Double,
        exposureEV: Double = 0.0
    ) -> FilterParameters {
        let ev = ExposureDial.clamped(exposureEV)
        let grain = min(1.0, max(0.0, grainStrength))
        let vignette = min(1.0, max(0.0, vignetteStrength))
        switch preset {
        case .portrait:
            // 캐논 웜: 화사하고 맑은 피부톤(미세한 핑크·웜), 부드러운 하이라이트, 살짝 높은 명도
            return FilterParameters(
                id: "CANON-portrait",
                displayName: "캐논 웜",
                matrix: ColorMatrix3x4(
                    red: RGBTriple(r: 1.08, g: 0.00, b: 0.00),
                    green: RGBTriple(r: 0.00, g: 1.04, b: 0.00),
                    blue: RGBTriple(r: 0.00, g: 0.01, b: 1.00),
                    offset: RGBTriple(r: 0.014, g: 0.008, b: 0.006)
                ),
                saturation: 1.06,
                contrast: 1.02,
                brightnessOffset: 0.018,
                shadowTint: RGBTriple(r: 0.016, g: 0.006, b: 0.012),
                shadowTintStrength: 0.35,
                highlightTint: RGBTriple(r: 0.030, g: 0.016, b: 0.004),
                highlightTintStrength: 0.55,
                bloomIntensity: 0.20,
                bloomRadiusPercent: 1.8,
                halationIntensity: 0.12,
                vignetteIntensity: vignette * 0.35,
                grainStrength: grain * 0.30,
                exposureEV: ev
            )
        case .ixy:
            // 캐논 IXY: 2000년대 캐논 디카의 화사한 핑크·마젠타 하이라이트와 부드러운 글로우
            return FilterParameters(
                id: "CANON-ixy",
                displayName: "캐논 IXY",
                matrix: ColorMatrix3x4(
                    red: RGBTriple(r: 1.10, g: -0.02, b: 0.00),
                    green: RGBTriple(r: -0.01, g: 1.05, b: -0.01),
                    blue: RGBTriple(r: -0.01, g: 0.01, b: 1.04),
                    offset: RGBTriple(r: 0.018, g: 0.008, b: 0.022)
                ),
                saturation: 1.14,
                contrast: 1.05,
                brightnessOffset: 0.022,
                shadowTint: RGBTriple(r: 0.016, g: -0.004, b: 0.022),
                shadowTintStrength: 0.55,
                highlightTint: RGBTriple(r: 0.030, g: 0.010, b: 0.024),
                highlightTintStrength: 0.80,
                bloomIntensity: 0.38,
                bloomRadiusPercent: 2.1,
                halationIntensity: 0.22,
                vignetteIntensity: vignette * 0.80,
                grainStrength: grain * 0.70,
                exposureEV: ev
            )
        }
    }

    // MARK: - Nikon (니콘 클래식 / 니콘 비비드)

    public static func nikon(
        _ preset: NikonPreset,
        grainStrength: Double,
        vignetteStrength: Double,
        exposureEV: Double = 0.0
    ) -> FilterParameters {
        let ev = ExposureDial.clamped(exposureEV)
        let grain = min(1.0, max(0.0, grainStrength))
        let vignette = min(1.0, max(0.0, vignetteStrength))
        switch preset {
        case .classic:
            // 니콘 클래식: 깊고 묵직한 하늘 블루, 선명한 그린, 또렷한 암부 디테일의 차가운 샤프 컬러
            return FilterParameters(
                id: "NIKON-classic",
                displayName: "니콘 클래식",
                matrix: ColorMatrix3x4(
                    red: RGBTriple(r: 1.00, g: -0.03, b: -0.01),
                    green: RGBTriple(r: -0.03, g: 1.07, b: -0.01),
                    blue: RGBTriple(r: -0.02, g: 0.02, b: 1.14),
                    offset: RGBTriple(r: -0.006, g: 0.000, b: 0.008)
                ),
                saturation: 1.08,
                contrast: 1.14,
                brightnessOffset: -0.006,
                shadowTint: RGBTriple(r: -0.014, g: 0.002, b: 0.022),
                shadowTintStrength: 0.50,
                highlightTint: RGBTriple(r: -0.010, g: 0.010, b: 0.020),
                highlightTintStrength: 0.35,
                bloomIntensity: 0.05,
                bloomRadiusPercent: 1.0,
                halationIntensity: 0.04,
                vignetteIntensity: vignette * 0.75,
                grainStrength: grain * 0.65,
                exposureEV: ev
            )
        case .vivid:
            // 니콘 비비드: 높은 채도와 선명한 그린·블루, 또렷한 콘트라스트
            return FilterParameters(
                id: "NIKON-vivid",
                displayName: "니콘 비비드",
                matrix: ColorMatrix3x4(
                    red: RGBTriple(r: 1.12, g: -0.06, b: -0.02),
                    green: RGBTriple(r: -0.05, g: 1.16, b: -0.04),
                    blue: RGBTriple(r: -0.02, g: -0.05, b: 1.18),
                    offset: RGBTriple(r: 0.000, g: 0.004, b: 0.006)
                ),
                saturation: 1.24,
                contrast: 1.10,
                brightnessOffset: 0.0,
                shadowTint: RGBTriple(r: -0.010, g: 0.004, b: 0.016),
                shadowTintStrength: 0.35,
                highlightTint: RGBTriple(r: -0.006, g: 0.006, b: 0.014),
                highlightTintStrength: 0.25,
                bloomIntensity: 0.04,
                bloomRadiusPercent: 0.9,
                halationIntensity: 0.03,
                vignetteIntensity: vignette * 0.80,
                grainStrength: grain * 0.60,
                exposureEV: ev
            )
        }
    }

    // MARK: - Fuji (클래식 크롬 / X100)

    public static func fuji(
        _ preset: FujiPreset,
        grainStrength: Double,
        vignetteStrength: Double,
        exposureEV: Double = 0.0
    ) -> FilterParameters {
        let ev = ExposureDial.clamped(exposureEV)
        let grain = min(1.0, max(0.0, grainStrength))
        let vignette = min(1.0, max(0.0, vignetteStrength))
        switch preset {
        case .classicChrome:
            // 클래식 크롬: 은은한 채도·에메랄드 섀도·실버빛 하이라이트의 다큐멘터리 필름 톤
            return FilterParameters(
                id: "FUJI-classicChrome",
                displayName: "클래식 크롬",
                matrix: ColorMatrix3x4(
                    red: RGBTriple(r: 1.00, g: -0.02, b: -0.02),
                    green: RGBTriple(r: -0.02, g: 1.04, b: 0.00),
                    blue: RGBTriple(r: -0.02, g: 0.02, b: 1.02),
                    offset: RGBTriple(r: -0.010, g: 0.004, b: 0.006)
                ),
                saturation: 0.88,
                contrast: 1.10,
                brightnessOffset: -0.004,
                shadowTint: RGBTriple(r: -0.024, g: 0.018, b: 0.014),
                shadowTintStrength: 0.70,
                highlightTint: RGBTriple(r: 0.012, g: 0.010, b: -0.004),
                highlightTintStrength: 0.40,
                bloomIntensity: 0.06,
                bloomRadiusPercent: 1.1,
                halationIntensity: 0.05,
                vignetteIntensity: vignette * 0.70,
                grainStrength: grain * 0.60,
                exposureEV: ev
            )
        case .x100:
            // 후지 X100: 청량한 시안·에메랄드 스냅 색감
            return FilterParameters(
                id: "FUJI-X100",
                displayName: "후지 X100",
                matrix: ColorMatrix3x4(
                    red: RGBTriple(r: 0.98, g: -0.03, b: -0.02),
                    green: RGBTriple(r: -0.04, g: 1.08, b: 0.01),
                    blue: RGBTriple(r: -0.03, g: 0.04, b: 1.10),
                    offset: RGBTriple(r: -0.006, g: 0.008, b: 0.012)
                ),
                saturation: 1.06,
                contrast: 1.08,
                brightnessOffset: 0.008,
                shadowTint: RGBTriple(r: -0.028, g: 0.022, b: 0.024),
                shadowTintStrength: 0.75,
                highlightTint: RGBTriple(r: 0.008, g: 0.016, b: 0.010),
                highlightTintStrength: 0.45,
                bloomIntensity: 0.10,
                bloomRadiusPercent: 1.3,
                halationIntensity: 0.07,
                vignetteIntensity: vignette * 0.65,
                grainStrength: grain * 0.60,
                exposureEV: ev
            )
        }
    }

    // MARK: - Kodak (골드 200)

    public static func kodak(
        _ preset: KodakPreset,
        grainStrength: Double,
        vignetteStrength: Double,
        exposureEV: Double = 0.0
    ) -> FilterParameters {
        let ev = ExposureDial.clamped(exposureEV)
        let grain = min(1.0, max(0.0, grainStrength))
        let vignette = min(1.0, max(0.0, vignetteStrength))
        switch preset {
        case .gold200:
            // 골드 200: 골드 옐로우 하이라이트·따뜻한 필름
            return FilterParameters(
                id: "KODAK-gold200",
                displayName: "코닥 골드 200",
                matrix: ColorMatrix3x4(
                    red: RGBTriple(r: 1.08, g: 0.02, b: -0.02),
                    green: RGBTriple(r: 0.01, g: 1.05, b: -0.02),
                    blue: RGBTriple(r: -0.03, g: 0.02, b: 0.98),
                    offset: RGBTriple(r: 0.016, g: 0.010, b: -0.004)
                ),
                saturation: 1.08,
                contrast: 1.03,
                brightnessOffset: 0.012,
                shadowTint: RGBTriple(r: 0.018, g: 0.008, b: -0.008),
                shadowTintStrength: 0.45,
                highlightTint: RGBTriple(r: 0.045, g: 0.028, b: -0.015),
                highlightTintStrength: 0.70,
                bloomIntensity: 0.16,
                bloomRadiusPercent: 1.6,
                halationIntensity: 0.14,
                vignetteIntensity: vignette * 0.70,
                grainStrength: grain * 0.75,
                exposureEV: ev
            )
        }
    }

    // MARK: - 개성 카메라 (Hasselblad 500C/M · Contax T2 · Polaroid SX-70)

    public static func hasselblad(
        _ preset: HasselbladPreset,
        grainStrength: Double,
        vignetteStrength: Double,
        exposureEV: Double = 0.0
    ) -> FilterParameters {
        let ev = ExposureDial.clamped(exposureEV)
        let grain = min(1.0, max(0.0, grainStrength))
        let vignette = min(1.0, max(0.0, vignetteStrength))
        return FilterParameters(
            id: "HASSELBLAD-500CM",
            displayName: "HASSELBLAD 500C/M",
            matrix: ColorMatrix3x4(
                red: RGBTriple(r: 1.03, g: -0.01, b: -0.01),
                green: RGBTriple(r: -0.01, g: 1.03, b: 0.00),
                blue: RGBTriple(r: -0.01, g: 0.01, b: 1.02),
                offset: RGBTriple(r: -0.004, g: 0.000, b: 0.002)
            ),
            saturation: 1.02,
            contrast: 1.06,
            brightnessOffset: 0.0,
            shadowTint: RGBTriple(r: -0.004, g: 0.008, b: 0.006),
            shadowTintStrength: 0.40,
            highlightTint: RGBTriple(r: 0.014, g: 0.010, b: 0.002),
            highlightTintStrength: 0.35,
            bloomIntensity: 0.08,
            bloomRadiusPercent: 1.6,
            halationIntensity: 0.06,
            vignetteIntensity: vignette * 0.35,
            grainStrength: grain * 0.50,
            exposureEV: ev
        )
    }

    public static func contax(
        _ preset: ContaxPreset,
        grainStrength: Double,
        vignetteStrength: Double,
        exposureEV: Double = 0.0
    ) -> FilterParameters {
        let ev = ExposureDial.clamped(exposureEV)
        let grain = min(1.0, max(0.0, grainStrength))
        let vignette = min(1.0, max(0.0, vignetteStrength))
        return FilterParameters(
            id: "CONTAX-T2",
            displayName: "CONTAX T2",
            matrix: ColorMatrix3x4(
                red: RGBTriple(r: 1.06, g: -0.03, b: -0.01),
                green: RGBTriple(r: -0.03, g: 1.08, b: 0.00),
                blue: RGBTriple(r: -0.02, g: 0.01, b: 1.10),
                offset: RGBTriple(r: 0.000, g: 0.004, b: 0.010)
            ),
            saturation: 1.10,
            contrast: 1.15,
            brightnessOffset: 0.004,
            shadowTint: RGBTriple(r: -0.008, g: 0.004, b: 0.014),
            shadowTintStrength: 0.40,
            highlightTint: RGBTriple(r: 0.010, g: 0.010, b: 0.010),
            highlightTintStrength: 0.30,
            bloomIntensity: 0.30,
            bloomRadiusPercent: 1.5,
            halationIntensity: 0.28,
            vignetteIntensity: vignette * 0.45,
            grainStrength: grain * 0.50,
            exposureEV: ev
        )
    }

    public static func polaroid(
        _ preset: PolaroidPreset,
        grainStrength: Double,
        vignetteStrength: Double,
        exposureEV: Double = 0.0
    ) -> FilterParameters {
        let ev = ExposureDial.clamped(exposureEV)
        let grain = min(1.0, max(0.0, grainStrength))
        let vignette = min(1.0, max(0.0, vignetteStrength))
        return FilterParameters(
            id: "POLAROID-SX70",
            displayName: "POLAROID SX-70",
            matrix: ColorMatrix3x4(
                red: RGBTriple(r: 1.04, g: 0.03, b: -0.02),
                green: RGBTriple(r: 0.02, g: 1.00, b: -0.02),
                blue: RGBTriple(r: -0.02, g: 0.03, b: 0.88),
                offset: RGBTriple(r: 0.026, g: 0.020, b: 0.012)
            ),
            saturation: 0.86,
            contrast: 0.90,
            brightnessOffset: 0.028,
            shadowTint: RGBTriple(r: 0.022, g: 0.012, b: 0.000),
            shadowTintStrength: 1.0,
            highlightTint: RGBTriple(r: 0.050, g: 0.040, b: 0.018),
            highlightTintStrength: 1.0,
            bloomIntensity: 0.42,
            bloomRadiusPercent: 2.4,
            halationIntensity: 0.30,
            vignetteIntensity: vignette * 0.55,
            grainStrength: grain * 0.70,
            exposureEV: ev
        )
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
    /// 캐논 프리셋 (캐논 웜 / 캐논 IXY)
    public var canonPreset: CanonPreset = .portrait
    /// 니콘 프리셋 (니콘 클래식 / 니콘 비비드)
    public var nikonPreset: NikonPreset = .classic
    /// 후지 프리셋 (클래식 크롬 / X100)
    public var fujiPreset: FujiPreset = .classicChrome
    /// PHOTO ↔ VIDEO 촬영 모드
    public var captureMode: CaptureMode = .photo
    /// 빈티지 캠코더 90s 타임코드/날짜 오버레이
    public var camcorderOverlayEnabled: Bool = true
    /// 폴라로이드 SX-70 즉석 화이트 하단 여백 프레임
    public var polaroidFrameEnabled: Bool = true
    /// 브랜드별 기계식 셔터음 · 다이얼 클릭음 ON/OFF
    public var soundEffectsEnabled: Bool = true
    /// 촬영 시간/날짜 각인 옵션 (2026.12.18 22:35)
    public var timeStampEnabled: Bool = true
    /// 촬영 장소 각인 옵션 (예: 부산 수영구 광안동)
    public var locationStampEnabled: Bool = true
    /// 현재/마지막으로 조회한 읽기 좋은 지역명 (CLGeocoder)
    public var locationLabel: String? = nil

    public init() {}

    /// 현재 옵션(시간/장소 ON/OFF)에 따른 각인 문구. 꺼져 있으면 빈 문자열.
    public func stampLine(
        for date: Date = Date(),
        calendar: Calendar = DateStampFormatter.defaultCalendar(),
        place: String? = nil
    ) -> String {
        StampFormatter.line(
            date: date,
            calendar: calendar,
            place: place ?? locationLabel,
            includeTime: timeStampEnabled,
            includeLocation: locationStampEnabled
        )
    }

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
        case .canon, .nikon, .fuji, .kodak, .hasselblad, .contax, .polaroid: return false
        }
    }

    /// 바디 모드 전환 시 해당 모드의 기본 뷰파인더 비율(LEICA 3:2 / CCD 4:3)로 맞춘다.
    public mutating func setBodyMode(_ mode: BodyMode) {
        bodyMode = mode
        aspectRatio = mode.defaultAspectRatio
    }

    /// 현재 바디/프리셋 설정이 가리키는 통합 필름 룩.
    public var resolvedFilmLook: FilmLook {
        switch bodyMode {
        case .leica:
            switch leicaPreset {
            case .std: return .leicaSTD
            case .viv: return .leicaVIV
            case .chr: return .leicaCHR
            case .mono: return .leicaMONO
            }
        case .ccd:
            switch ccdPreset {
            case .ccd2004: return .ccd2004
            case .softGlow: return .ccdSoftGlow
            case .cool: return .ccdCool
            }
        case .canon:
            switch canonPreset {
            case .portrait: return .canonPortrait
            case .ixy: return .canonIXY
            }
        case .nikon:
            switch nikonPreset {
            case .classic: return .nikonClassic
            case .vivid: return .nikonVivid
            }
        case .fuji:
            switch fujiPreset {
            case .classicChrome: return .fujiClassicChrome
            case .x100: return .fujiX100
            }
        case .kodak:
            return .kodakGold200
        case .hasselblad:
            return .hasselblad500
        case .contax:
            return .contaxT2
        case .polaroid:
            return .polaroidSX70
        }
    }

    /// 현재 필름 룩에 맞는 브랜드 UI 테마
    public var brandTheme: CameraBrandTheme {
        resolvedFilmLook.brandTheme
    }

    /// 통합 필름 룩 하나를 현재 설정에 한 번에 적용한다(바디 모드·프리셋·기본 비율 포함).
    public mutating func apply(filmLook: FilmLook) {
        switch filmLook {
        case .leicaSTD:
            setBodyMode(.leica); leicaPreset = .std
        case .leicaVIV:
            setBodyMode(.leica); leicaPreset = .viv
        case .leicaCHR:
            setBodyMode(.leica); leicaPreset = .chr
        case .leicaMONO:
            setBodyMode(.leica); leicaPreset = .mono
        case .ccd2004:
            setBodyMode(.ccd); ccdPreset = .ccd2004
        case .ccdSoftGlow:
            setBodyMode(.ccd); ccdPreset = .softGlow
        case .ccdCool:
            setBodyMode(.ccd); ccdPreset = .cool
        case .canonPortrait:
            setBodyMode(.canon); canonPreset = .portrait
        case .canonIXY:
            setBodyMode(.canon); canonPreset = .ixy
        case .nikonClassic:
            setBodyMode(.nikon); nikonPreset = .classic
        case .nikonVivid:
            setBodyMode(.nikon); nikonPreset = .vivid
        case .fujiClassicChrome:
            setBodyMode(.fuji); fujiPreset = .classicChrome
        case .fujiX100:
            setBodyMode(.fuji); fujiPreset = .x100
        case .kodakGold200:
            setBodyMode(.kodak)
        case .hasselblad500:
            setBodyMode(.hasselblad)
        case .contaxT2:
            setBodyMode(.contax)
        case .polaroidSX70:
            setBodyMode(.polaroid)
        }
    }

    public var activePresetTitle: String {
        switch bodyMode {
        case .leica: return leicaPreset.rawValue
        case .ccd: return ccdPreset.displayTitle
        case .canon: return canonPreset.displayTitle
        case .nikon: return nikonPreset.displayTitle
        case .fuji: return fujiPreset.displayTitle
        case .kodak: return KodakPreset.gold200.displayTitle
        case .hasselblad: return HasselbladPreset.mediumFormat.displayTitle
        case .contax: return ContaxPreset.tStar.displayTitle
        case .polaroid: return PolaroidPreset.sx70.displayTitle
        }
    }

    public var activeFilterID: String {
        resolvedFilmLook.rawValue
    }

    /// 두 모드 공통 토글: 워터마크(LEICA) / 날짜 스탬프(CCD) / 즉석 프레임(POLAROID)
    public var overlayStampEnabled: Bool {
        get {
            switch bodyMode {
            case .leica: return leicaWatermarkEnabled
            case .ccd: return ccdDateStampEnabled
            case .polaroid: return polaroidFrameEnabled
            case .canon, .nikon, .fuji, .kodak, .hasselblad, .contax: return leicaWatermarkEnabled
            }
        }
        set {
            switch bodyMode {
            case .leica: leicaWatermarkEnabled = newValue
            case .ccd: ccdDateStampEnabled = newValue
            case .polaroid: polaroidFrameEnabled = newValue
            case .canon, .nikon, .fuji, .kodak, .hasselblad, .contax: leicaWatermarkEnabled = newValue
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
        case .canon:
            return RetroPresets.canon(
                canonPreset,
                grainStrength: ccdGrainStrength,
                vignetteStrength: ccdVignetteStrength,
                exposureEV: exposureEV
            )
        case .nikon:
            return RetroPresets.nikon(
                nikonPreset,
                grainStrength: ccdGrainStrength,
                vignetteStrength: ccdVignetteStrength,
                exposureEV: exposureEV
            )
        case .fuji:
            return RetroPresets.fuji(
                fujiPreset,
                grainStrength: ccdGrainStrength,
                vignetteStrength: ccdVignetteStrength,
                exposureEV: exposureEV
            )
        case .kodak:
            return RetroPresets.kodak(
                .gold200,
                grainStrength: ccdGrainStrength,
                vignetteStrength: ccdVignetteStrength,
                exposureEV: exposureEV
            )
        case .hasselblad:
            return RetroPresets.hasselblad(
                .mediumFormat,
                grainStrength: ccdGrainStrength,
                vignetteStrength: ccdVignetteStrength,
                exposureEV: exposureEV
            )
        case .contax:
            return RetroPresets.contax(
                .tStar,
                grainStrength: ccdGrainStrength,
                vignetteStrength: ccdVignetteStrength,
                exposureEV: exposureEV
            )
        case .polaroid:
            return RetroPresets.polaroid(
                .sx70,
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
            calendar: calendar,
            stampLine: stampLine(for: date, calendar: calendar)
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
        case .canon:
            return "CANON · \(canonPreset.displayTitle) · \(aspectRatio.rawValue) · \(ev)"
        case .nikon:
            return "NIKON · \(nikonPreset.displayTitle) · \(aspectRatio.rawValue) · \(ev)"
        case .fuji:
            return "FUJIFILM · \(fujiPreset.displayTitle) · \(aspectRatio.rawValue) · \(ev)"
        case .kodak:
            return "KODAK · \(KodakPreset.gold200.displayTitle) · \(aspectRatio.rawValue) · \(ev)"
        case .hasselblad:
            return "HASSELBLAD · 500C/M · \(aspectRatio.rawValue) · \(ev)"
        case .contax:
            return "CONTAX · T2 · \(aspectRatio.rawValue) · \(ev)"
        case .polaroid:
            return "POLAROID · SX-70 · \(aspectRatio.rawValue) · \(ev)"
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
        case .canon, .nikon, .fuji, .kodak, .hasselblad, .contax, .polaroid: return recommendedLeicaPreset.rawValue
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

// MARK: - Time / Place Stamp Formatter

/// 촬영 시간/날짜와 장소를 사진 워터마크·인화 프레임·4컷 포토부스 하단에
/// `2026.12.18 22:35 · 부산 광안리` 형태로 각인하기 위한 포맷터.
///
/// 두 옵션은 각각 독립적으로 켜고 끌 수 있다.
/// - 시간/날짜 각인 ON  → `2026.12.18 22:35`
/// - 장소 각인 ON      → `부산 광안리`
/// - 둘 다 ON          → `2026.12.18 22:35 · 부산 광안리`
/// - 꺼져 있으면 해당 항목을 생략하고, 모두 꺼져 있으면 빈 문자열을 돌려준다.
public enum StampFormatter {
    /// 시간/날짜 각인 문구: "2026.12.18 22:35"
    public static func dateTimeText(for date: Date, calendar: Calendar = DateStampFormatter.defaultCalendar()) -> String {
        let dateText = DateStampFormatter.leicaDateText(for: date, calendar: calendar)
        let timeText = DateStampFormatter.leicaTimeText(for: date, calendar: calendar)
        return "\(dateText) \(timeText)"
    }

    /// 장소명 정리: 앞뒤 공백 제거, 연속 공백 1칸, "대한민국 " 접두 제거. 비면 nil.
    public static func normalizePlace(_ place: String?) -> String? {
        guard let place = place else { return nil }
        var cleaned = place.trimmingCharacters(in: .whitespacesAndNewlines)
        cleaned = cleaned.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
        for prefix in ["대한민국 ", "South Korea "] where cleaned.hasPrefix(prefix) {
            cleaned = String(cleaned.dropFirst(prefix.count)).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return cleaned.isEmpty ? nil : cleaned
    }

    /// 옵션에 따라 각인 한 줄을 만든다. 켜진 항목이 없거나 값이 없으면 빈 문자열을 돌려준다.
    public static func line(
        date: Date,
        calendar: Calendar = DateStampFormatter.defaultCalendar(),
        place: String? = nil,
        includeTime: Bool = true,
        includeLocation: Bool = true
    ) -> String {
        var parts: [String] = []
        if includeTime { parts.append(dateTimeText(for: date, calendar: calendar)) }
        if includeLocation, let normalized = normalizePlace(place) {
            parts.append(normalized)
        }
        return parts.joined(separator: " · ")
    }

    /// 워터마크/프레임 하단에 각인할 블록을 만든다.
    /// 기존 날짜 각인 옆에 시간·장소를 덧붙일 때 사용한다.
    public static func combinedWithExistingDate(
        existingDateText: String,
        date: Date,
        calendar: Calendar = DateStampFormatter.defaultCalendar(),
        place: String? = nil,
        includeTime: Bool = false,
        includeLocation: Bool = false
    ) -> String {
        var parts: [String] = []
        let trimmed = existingDateText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { parts.append(trimmed) }
        if includeTime { parts.append(DateStampFormatter.leicaTimeText(for: date, calendar: calendar)) }
        if includeLocation, let normalized = normalizePlace(place) { parts.append(normalized) }
        return parts.joined(separator: " · ")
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
    /// 시간/장소 각인 옵션이 켜져 있을 때의 한 줄 (예: "2026.12.18 22:35 · 부산 광안리")
    public let stampLine: String

    public init(
        cameraLabel: String,
        focalLengthMM: Int,
        aperture: String,
        signature: String,
        lensName: String,
        presetCode: String,
        dateText: String,
        timeText: String,
        stampLine: String = ""
    ) {
        self.cameraLabel = cameraLabel
        self.focalLengthMM = focalLengthMM
        self.aperture = aperture
        self.signature = signature
        self.lensName = lensName
        self.presetCode = presetCode
        self.dateText = dateText
        self.timeText = timeText
        self.stampLine = stampLine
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
        calendar: Calendar,
        stampLine: String = ""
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
            timeText: DateStampFormatter.leicaTimeText(for: date, calendar: calendar),
            stampLine: stampLine
        )
    }

    /// 기존 28/35/50 프레임라인 초점거리용 팩토리(호환용).
    public static func make(
        focalLength: LeicaFocalLength,
        preset: LeicaPreset,
        date: Date,
        calendar: Calendar,
        stampLine: String = ""
    ) -> LeicaFrameMetadata {
        LeicaFrameMetadata(
            cameraLabel: cameraLabel,
            focalLengthMM: focalLength.rawValue,
            aperture: focalLength.aperture,
            signature: "\(cameraLabel) · \(focalLength.rawValue)mm \(focalLength.aperture)",
            lensName: focalLength.lensName,
            presetCode: preset.rawValue,
            dateText: DateStampFormatter.leicaDateText(for: date, calendar: calendar),
            timeText: DateStampFormatter.leicaTimeText(for: date, calendar: calendar),
            stampLine: stampLine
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
    public let hasStamp: Bool
    public let stampRect: PixelRect?
    public let stampFontSize: Double

    /// 흰색 하단 여백 프레임의 레이아웃(픽셀 단위)을 계산한다.
    public static func make(photoWidth: Int, photoHeight: Int, footerHeight overrideFooter: Int? = nil, hasStamp: Bool = false) -> LeicaFrameLayout {
        let width = max(1, photoWidth)
        let height = max(1, photoHeight)
        let baseFooter = overrideFooter ?? max(48, Int((Double(width) * 0.115).rounded()))
        let stampExtra = hasStamp ? max(16, Int((Double(baseFooter) * 0.24).rounded())) : 0
        let footer = baseFooter + stampExtra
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

        // 시간/장소 각인 줄: 렌즈명 아래 왼쪽 정렬
        let stampFont = hasStamp ? max(9, Double(footer) * 0.15) : 0.0
        let stampHeight = hasStamp ? Int((stampFont * 1.25).rounded()) : 0
        let stampTop = secondaryRect.maxY + rowGap
        let stampWidth = max(10, width - padding - textX)
        let stampRect = hasStamp ? PixelRect(x: textX, y: stampTop, width: stampWidth, height: stampHeight) : nil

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
            footerBackgroundHex: 0xF4F1EA,
            hasStamp: hasStamp,
            stampRect: stampRect,
            stampFontSize: stampFont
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

// MARK: - Brand Skin Tokens (v2 DSLR Brand Skin)

/// 브랜드별 바디 질감(스킨) — 매트 블랙 가죽 · 실버 크롬 · 샴페인 티타늄 · 브라운 가죽 등.
public enum BodySkin: String, CaseIterable, Codable {
    case blackLeather, silverChrome, gunmetalTitanium, emeraldLeather, goldLeather, ccdSilver, chromeMedium, champagneTitanium, brownLeather

    public var koreanName: String {
        switch self {
        case .blackLeather: return "매트 블랙 가죽"
        case .silverChrome: return "실버 크롬"
        case .gunmetalTitanium: return "건메탈 티타늄"
        case .emeraldLeather: return "에메랄드 가죽"
        case .goldLeather: return "골드 가죽"
        case .ccdSilver: return "실버 CCD"
        case .chromeMedium: return "크롬 미디엄포맷"
        case .champagneTitanium: return "샴페인 티타늄"
        case .brownLeather: return "브라운 가죽"
        }
    }

    public var usesLeatherTexture: Bool {
        switch self {
        case .blackLeather, .emeraldLeather, .goldLeather, .brownLeather: return true
        default: return false
        }
    }

    public var usesBrushedMetal: Bool {
        switch self {
        case .silverChrome, .gunmetalTitanium, .champagneTitanium, .ccdSilver, .chromeMedium: return true
        default: return false
        }
    }
}

/// 브랜드 시그니처 스트라이프 (라이카 레드 라인 · 캐논 레드 · 니콘 옐로우 · 폴라로이드 레인보우 …).
public enum BrandStripe: String, CaseIterable, Codable {
    case leicaRedLine, canonRed, nikonYellow, fujiEmerald, kodakGold, ccdBlue, hasselbladSilver, contaxGold, polaroidRainbow
}

/// 브랜드별 셔터 버튼 디자인.
public enum ShutterStyle: String, CaseIterable, Codable {
    case leicaRedDot, canonRedRing, nikonBlackDome, fujiEmerald, kodakGold, ccdBlue, hasselbladChrome, contaxGold, polaroidRed
}

/// 브랜드별 뷰파인더 프레임 가이드.
public enum FinderGuide: String, CaseIterable, Codable {
    case leicaRangefinder, canonAeScale, nikonSplitMeter, fujiX100Frame, kodakFrame, ccdFrame, hasselbladWaistLevel, contaxFrame, polaroidSquare
}

// MARK: - Camera Brand UI Themes (필름 룩에 따라 실시간으로 바뀌는 카메라 UI 테마)

/// `FilmLook`에 매핑되는 브랜드 UI 테마.
/// 각 카메라 브랜드의 바디/데크 색감, LCD 백라이트, 포인트 컬러와 시그니처 크롬 요소를 정의한다.
public enum CameraBrandTheme: String, CaseIterable, Identifiable, Codable {
    case leica
    case canon
    case nikon
    case fuji
    case fujiX100
    case kodak
    case retroCCD
    case hasselblad
    case contax
    case polaroid

    public var id: String { rawValue }

    /// 상단 LCD/바디에 표시되는 브랜드 배지
    public var brandName: String {
        switch self {
        case .leica: return "LEICA M"
        case .canon: return "CANON EOS / IXY"
        case .nikon: return "NIKON FM / Z"
        case .fuji: return "FUJIFILM"
        case .fujiX100: return "FUJIFILM X100"
        case .kodak: return "KODAK"
        case .retroCCD: return "CCD 2004"
        case .hasselblad: return "HASSELBLAD 500C/M"
        case .contax: return "CONTAX T2"
        case .polaroid: return "POLAROID SX-70"
        }
    }

    /// 좁은 칩/배지용 짧은 브랜드 이름
    public var shortBadge: String {
        switch self {
        case .leica: return "LEICA M"
        case .canon: return "CANON"
        case .nikon: return "NIKON"
        case .fuji: return "FUJIFILM"
        case .fujiX100: return "X100"
        case .kodak: return "KODAK"
        case .retroCCD: return "CCD 2004"
        case .hasselblad: return "500C/M"
        case .contax: return "CONTAX T2"
        case .polaroid: return "SX-70"
        }
    }

    /// 바디 배경
    public var bodyHex: UInt32 {
        switch self {
        case .leica: return 0x0B0B0C
        case .canon: return 0x14151A
        case .nikon: return 0x101112
        case .fuji: return 0x0E1211
        case .fujiX100: return 0x101312
        case .kodak: return 0x14110B
        case .retroCCD: return 0x11141A
        case .hasselblad: return 0x101211
        case .contax: return 0x1A1710
        case .polaroid: return 0x241A12
        }
    }

    /// 칩/타일 패널 배경
    public var panelHex: UInt32 {
        switch self {
        case .leica: return 0x2A2B2E
        case .canon: return 0x2B2C30
        case .nikon: return 0x24262A
        case .fuji: return 0x22302B
        case .fujiX100: return 0x26302C
        case .kodak: return 0x332A16
        case .retroCCD: return 0x1E2836
        case .hasselblad: return 0x29302C
        case .contax: return 0x322C1E
        case .polaroid: return 0x3B2A1C
        }
    }

    public var deckTopHex: UInt32 {
        switch self {
        case .leica: return 0x1D1E21
        case .canon: return 0x25262B
        case .nikon: return 0x1F2023
        case .fuji: return 0x232C29
        case .fujiX100: return 0x353B39
        case .kodak: return 0x2D2614
        case .retroCCD: return 0x2A303C
        case .hasselblad: return 0x3A3F3C
        case .contax: return 0x3B3423
        case .polaroid: return 0x4A3423
        }
    }

    public var deckBottomHex: UInt32 {
        switch self {
        case .leica: return 0x101113
        case .canon: return 0x121317
        case .nikon: return 0x0E0F10
        case .fuji: return 0x101615
        case .fujiX100: return 0x141817
        case .kodak: return 0x15120A
        case .retroCCD: return 0x121720
        case .hasselblad: return 0x161A18
        case .contax: return 0x16130C
        case .polaroid: return 0x1C130C
        }
    }

    public var deckBorderHex: UInt32 {
        switch self {
        case .leica: return 0x33353A
        case .canon: return 0x4A4C52
        case .nikon: return 0x2E3034
        case .fuji: return 0x3A5048
        case .fujiX100: return 0x5B6561
        case .kodak: return 0x55481F
        case .retroCCD: return 0x4A5A72
        case .hasselblad: return 0x6A736E
        case .contax: return 0x6C6248
        case .polaroid: return 0x6F5236
        }
    }

    // MARK: LCD Panel

    public var lcdTopHex: UInt32 {
        switch self {
        case .leica: return 0x15180F
        case .canon: return 0xF4F4EF
        case .nikon: return 0x07150F
        case .fuji: return 0x0B1A15
        case .fujiX100: return 0x0A1714
        case .kodak: return 0x1C1608
        case .retroCCD: return 0x0A1220
        case .hasselblad: return 0x0C1512
        case .contax: return 0x10141C
        case .polaroid: return 0x14100C
        }
    }

    public var lcdBottomHex: UInt32 {
        switch self {
        case .leica: return 0x0B0D09
        case .canon: return 0xD6D8D6
        case .nikon: return 0x030D09
        case .fuji: return 0x07110E
        case .fujiX100: return 0x060F0D
        case .kodak: return 0x110D05
        case .retroCCD: return 0x060C16
        case .hasselblad: return 0x070E0C
        case .contax: return 0x080B12
        case .polaroid: return 0x0B0806
        }
    }

    public var lcdBorderHex: UInt32 {
        switch self {
        case .leica: return 0x3B3F33
        case .canon: return 0x9FA2A6
        case .nikon: return 0x1F3A2E
        case .fuji: return 0x2C4A3E
        case .fujiX100: return 0x24473B
        case .kodak: return 0x5A4A18
        case .retroCCD: return 0x2C3E58
        case .hasselblad: return 0x345044
        case .contax: return 0x2C3A56
        case .polaroid: return 0x4A3A2A
        }
    }

    public var lcdPrimaryHex: UInt32 {
        switch self {
        case .leica: return 0xFFF4DC
        case .canon: return 0x1B1C1E
        case .nikon: return 0xA8FFD7
        case .fuji: return 0xE8F5EE
        case .fujiX100: return 0xE6FFF4
        case .kodak: return 0xFFE9A8
        case .retroCCD: return 0xCFE8FF
        case .hasselblad: return 0xEDE9D8
        case .contax: return 0xE6F0FF
        case .polaroid: return 0xFFF2DC
        }
    }

    public var lcdAccentHex: UInt32 {
        switch self {
        case .leica: return 0xFF8A1E
        case .canon: return 0xE0281E
        case .nikon: return 0xFFD400
        case .fuji: return 0x2FBF8F
        case .fujiX100: return 0x27D18F
        case .kodak: return 0xFFC928
        case .retroCCD: return 0x5BC8FF
        case .hasselblad: return 0x4FBF8F
        case .contax: return 0x3F7BFF
        case .polaroid: return 0xE8A25A
        }
    }

    public var lcdDimHex: UInt32 {
        switch self {
        case .leica: return 0x8C7B62
        case .canon: return 0x666A70
        case .nikon: return 0x4F8F74
        case .fuji: return 0x6F9C88
        case .fujiX100: return 0x5B9C82
        case .kodak: return 0xA88B3C
        case .retroCCD: return 0x6E8CA8
        case .hasselblad: return 0x7E9488
        case .contax: return 0x7385A6
        case .polaroid: return 0x9C8064
        }
    }

    // MARK: Accents & Text

    public var accentHex: UInt32 {
        switch self {
        case .leica: return 0xFF8A1E
        case .canon: return 0xE0281E
        case .nikon: return 0xFFD400
        case .fuji: return 0x2FBF8F
        case .fujiX100: return 0x27D18F
        case .kodak: return 0xFFC928
        case .retroCCD: return 0x5BC8FF
        case .hasselblad: return 0x4FBF8F
        case .contax: return 0x3F7BFF
        case .polaroid: return 0xE8A25A
        }
    }

    /// 레드닷/포인트 컬러
    public var pointHex: UInt32 {
        switch self {
        case .leica: return 0xD92B2B
        case .canon: return 0xE0281E
        case .nikon: return 0xFFD400
        case .fuji: return 0x2FBF8F
        case .fujiX100: return 0x27D18F
        case .kodak: return 0xE5392E
        case .retroCCD: return 0x9FD8FF
        case .hasselblad: return 0xD8DDD6
        case .contax: return 0x3F7BFF
        case .polaroid: return 0xD93B2B
        }
    }

    public var textPrimaryHex: UInt32 {
        switch self {
        case .leica: return 0xF4F1EA
        case .canon: return 0xFFFFFF
        case .nikon: return 0xF2F2EC
        case .fuji: return 0xF2F7F4
        case .fujiX100: return 0xF4F7F5
        case .kodak: return 0xFFF6E0
        case .retroCCD: return 0xF0F5FF
        case .hasselblad: return 0xF4F3EA
        case .contax: return 0xF7F2E4
        case .polaroid: return 0xFFF7EC
        }
    }

    public var textDimHex: UInt32 {
        switch self {
        case .leica: return 0x9A9C9F
        case .canon: return 0xA7AAB0
        case .nikon: return 0x8F9A94
        case .fuji: return 0x94A8A0
        case .fujiX100: return 0x9BA8A3
        case .kodak: return 0xB3A583
        case .retroCCD: return 0x93A3B8
        case .hasselblad: return 0xA2A8A3
        case .contax: return 0xAEA58F
        case .polaroid: return 0xB9A897
        }
    }

    // MARK: Signature Chrome Flags

    /// 캐논 화이트/실버 LCD 패널 (밝은 배경 + 어두운 글자)
    public var isLightLCDPanel: Bool { self == .canon }
    /// 캐논 시그니처 레드 링 포인트
    public var usesRedRingAccent: Bool { self == .canon }
    /// 니콘 시그니처 옐로우 스트라이프
    public var usesYellowStripe: Bool { self == .nikon }
    /// 후지 X100 에메랄드 그린 필름창
    public var usesEmeraldFilmWindow: Bool { self == .fujiX100 }
    /// 크롬 실버 베젤 (X100·Hasselblad·Contax·Polaroid·Y2K CCD)
    public var usesChromeBezel: Bool {
        switch self {
        case .fujiX100, .hasselblad, .contax, .polaroid, .retroCCD: return true
        default: return false
        }
    }
    /// 하셀블라드 500C/M 1:1 중형 웨스트레벨 파인더
    public var usesWaistLevelSquareFinder: Bool { self == .hasselblad }
    /// 폴라로이드 즉석 화이트 하단 여백 프레임
    public var usesInstantWhiteFrame: Bool { self == .polaroid }

    // MARK: Brand Skin Tokens (v2 DSLR brand skin)

    /// 상단 LCD 옆 / 컨트롤 데크에 새기는 대표 카메라 모델 배지.
    public var modelBadge: String {
        switch self {
        case .leica: return "LEICA M6"
        case .canon: return "CANON AE-1"
        case .nikon: return "NIKON FM2"
        case .fuji: return "FUJIFILM X100"
        case .fujiX100: return "FUJI X100"
        case .kodak: return "KODAK GOLD 200"
        case .retroCCD: return "CCD 2004"
        case .hasselblad: return "HASSELBLAD 500C/M"
        case .contax: return "CONTAX T2"
        case .polaroid: return "POLAROID SX-70"
        }
    }

    /// LCD/상판 모델 태그에 들어가는 짧은 각인 (M6 · AE-1 · FM2 …).
    public var shortModel: String {
        switch self {
        case .leica: return "M6"
        case .canon: return "AE-1"
        case .nikon: return "FM2"
        case .fuji: return "X100"
        case .fujiX100: return "X100"
        case .kodak: return "GOLD 200"
        case .retroCCD: return "CCD 04"
        case .hasselblad: return "500C/M"
        case .contax: return "T2"
        case .polaroid: return "SX-70"
        }
    }

    /// 상판 모델명 아래 각인되는 서브 타이틀.
    public var plateSubtitle: String {
        switch self {
        case .leica: return "RANGEFINDER"
        case .canon: return "PROGRAM"
        case .nikon: return "MECHANICAL FILM"
        case .fuji: return "CLASSIC CHROME"
        case .fujiX100: return "HYBRID VIEWFINDER"
        case .kodak: return "COLOR NEGATIVE"
        case .retroCCD: return "DIGITAL COMPACT"
        case .hasselblad: return "MEDIUM FORMAT"
        case .contax: return "TITANIUM"
        case .polaroid: return "INSTANT FILM"
        }
    }

    /// 바디 질감 스킨.
    public var bodySkin: BodySkin {
        switch self {
        case .leica: return .blackLeather
        case .canon: return .silverChrome
        case .nikon: return .gunmetalTitanium
        case .fuji: return .emeraldLeather
        case .fujiX100: return .chromeMedium
        case .kodak: return .goldLeather
        case .retroCCD: return .ccdSilver
        case .hasselblad: return .chromeMedium
        case .contax: return .champagneTitanium
        case .polaroid: return .brownLeather
        }
    }

    /// 브랜드 시그니처 스트라이프.
    public var stripeStyle: BrandStripe {
        switch self {
        case .leica: return .leicaRedLine
        case .canon: return .canonRed
        case .nikon: return .nikonYellow
        case .fuji, .fujiX100: return .fujiEmerald
        case .kodak: return .kodakGold
        case .retroCCD: return .ccdBlue
        case .hasselblad: return .hasselbladSilver
        case .contax: return .contaxGold
        case .polaroid: return .polaroidRainbow
        }
    }

    /// 브랜드별 셔터 버튼 디자인.
    public var shutterStyle: ShutterStyle {
        switch self {
        case .leica: return .leicaRedDot
        case .canon: return .canonRedRing
        case .nikon: return .nikonBlackDome
        case .fuji, .fujiX100: return .fujiEmerald
        case .kodak: return .kodakGold
        case .retroCCD: return .ccdBlue
        case .hasselblad: return .hasselbladChrome
        case .contax: return .contaxGold
        case .polaroid: return .polaroidRed
        }
    }

    /// 브랜드별 뷰파인더 프레임 가이드.
    public var finderGuide: FinderGuide {
        switch self {
        case .leica: return .leicaRangefinder
        case .canon: return .canonAeScale
        case .nikon: return .nikonSplitMeter
        case .fuji, .fujiX100: return .fujiX100Frame
        case .kodak: return .kodakFrame
        case .retroCCD: return .ccdFrame
        case .hasselblad: return .hasselbladWaistLevel
        case .contax: return .contaxFrame
        case .polaroid: return .polaroidSquare
        }
    }

    /// 상판 메탈 그라데이션(위 → 아래).
    public var plateTopHex: UInt32 {
        switch self {
        case .leica: return 0x35373B
        case .canon: return 0xE9EAE6
        case .nikon: return 0x4A4C4B
        case .fuji: return 0x344039
        case .fujiX100: return 0xD6D9D4
        case .kodak: return 0x4C3D16
        case .retroCCD: return 0xCFDAE7
        case .hasselblad: return 0xDDE0DA
        case .contax: return 0xE2D2A6
        case .polaroid: return 0xEAE5D8
        }
    }

    public var plateBottomHex: UInt32 {
        switch self {
        case .leica: return 0x141517
        case .canon: return 0x8E9290
        case .nikon: return 0x171817
        case .fuji: return 0x0F1A16
        case .fujiX100: return 0x7C827D
        case .kodak: return 0x1B1506
        case .retroCCD: return 0x66788C
        case .hasselblad: return 0x7C827D
        case .contax: return 0x8A7A4E
        case .polaroid: return 0xA69A84
        }
    }

    public var plateTextHex: UInt32 {
        switch self {
        case .leica: return 0xF4F1EA
        case .canon: return 0x1B1C1E
        case .nikon: return 0xF2F2EC
        case .fuji: return 0xF2F7F4
        case .fujiX100: return 0x1B1C1E
        case .kodak: return 0xFFE9A8
        case .retroCCD: return 0x10161F
        case .hasselblad: return 0x161816
        case .contax: return 0x221C0E
        case .polaroid: return 0x2B2620
        }
    }

    /// 상판이 밝은 메탈(실버 크롬·샴페인 티타늄·크림)인지 — 위에 얹는 글자를 어둡게 그릴 때 사용.
    public var isLightPlate: Bool {
        switch self {
        case .canon, .fujiX100, .retroCCD, .hasselblad, .contax, .polaroid: return true
        default: return false
        }
    }
}

// MARK: - Unified Film Look

/// 앱에서 선택할 수 있는 모든 필름 룩(라이카·CCD·캐논·니콘·후지·코닥·개성 카메라).
public enum FilmLook: String, CaseIterable, Identifiable, Codable {
    case leicaSTD = "LEICA-STD"
    case leicaVIV = "LEICA-VIV"
    case leicaCHR = "LEICA-CHR"
    case leicaMONO = "LEICA-MONO"
    case ccd2004 = "CCD-ccd2004"
    case ccdSoftGlow = "CCD-softGlow"
    case ccdCool = "CCD-cool"
    case canonPortrait = "CANON-portrait"
    case canonIXY = "CANON-ixy"
    case nikonClassic = "NIKON-classic"
    case nikonVivid = "NIKON-vivid"
    case fujiClassicChrome = "FUJI-classicChrome"
    case fujiX100 = "FUJI-X100"
    case kodakGold200 = "KODAK-gold200"
    case hasselblad500 = "HASSELBLAD-500CM"
    case contaxT2 = "CONTAX-T2"
    case polaroidSX70 = "POLAROID-SX70"

    public var id: String { rawValue }

    public static let leicaLooks: [FilmLook] = [.leicaSTD, .leicaVIV, .leicaCHR, .leicaMONO]
    public static let ccdLooks: [FilmLook] = [.ccd2004, .ccdSoftGlow, .ccdCool]
    public static let canonLooks: [FilmLook] = [.canonPortrait, .canonIXY]
    public static let nikonLooks: [FilmLook] = [.nikonClassic, .nikonVivid]
    public static let fujiLooks: [FilmLook] = [.fujiClassicChrome, .fujiX100]
    public static let kodakLooks: [FilmLook] = [.kodakGold200]
    public static let specialtyLooks: [FilmLook] = [.hasselblad500, .contaxT2, .polaroidSX70]
    public static let groupedLooks: [[FilmLook]] = [
        leicaLooks, ccdLooks, canonLooks, nikonLooks, fujiLooks, kodakLooks, specialtyLooks
    ]

    /// UI 칩에 표시되는 직관적인 이름
    public var displayName: String {
        switch self {
        case .leicaSTD: return "STD"
        case .leicaVIV: return "VIV"
        case .leicaCHR: return "CHR"
        case .leicaMONO: return "MONO"
        case .ccd2004: return "CCD 2004"
        case .ccdSoftGlow: return "SOFT GLOW"
        case .ccdCool: return "COOL"
        case .canonPortrait: return "캐논 웜"
        case .canonIXY: return "캐논 IXY"
        case .nikonClassic: return "니콘 클래식"
        case .nikonVivid: return "니콘 비비드"
        case .fujiClassicChrome: return "후지 클래식 크롬"
        case .fujiX100: return "후지 X100"
        case .kodakGold200: return "코닥 골드 200"
        case .hasselblad500: return "하셀블라드 500C/M"
        case .contaxT2: return "콘탁스 T2"
        case .polaroidSX70: return "폴라로이드 SX-70"
        }
    }

    /// 영문 이름 (배지/필름 롤 기록용)
    public var englishName: String {
        switch self {
        case .leicaSTD: return "LEICA NATURAL STD"
        case .leicaVIV: return "LEICA VIVID"
        case .leicaCHR: return "LEICA CLASSIC CHR"
        case .leicaMONO: return "LEICA MONOCHROM"
        case .ccd2004: return "CCD 2004"
        case .ccdSoftGlow: return "CCD SOFT GLOW"
        case .ccdCool: return "CCD COOL"
        case .canonPortrait: return "CANON PORTRAIT"
        case .canonIXY: return "CANON IXY"
        case .nikonClassic: return "NIKON CLASSIC"
        case .nikonVivid: return "NIKON VIVID"
        case .fujiClassicChrome: return "FUJIFILM CLASSIC CHROME"
        case .fujiX100: return "FUJIFILM X100"
        case .kodakGold200: return "KODAK GOLD 200"
        case .hasselblad500: return "HASSELBLAD 500C/M"
        case .contaxT2: return "CONTAX T2"
        case .polaroidSX70: return "POLAROID SX-70"
        }
    }

    public var captionText: String {
        switch self {
        case .leicaSTD: return "자연 표준"
        case .leicaVIV: return "선명 컬러"
        case .leicaCHR: return "클래식 필름"
        case .leicaMONO: return "모노크롬"
        case .ccd2004: return "바랜 시안·그린"
        case .ccdSoftGlow: return "은은한 블룸"
        case .ccdCool: return "싸이월드 쿨톤"
        case .canonPortrait: return "화사한 피부톤·부드러운 하이라이트"
        case .canonIXY: return "2000년대 캐논 디카 톤"
        case .nikonClassic: return "깊은 하늘 블루·묵직한 색"
        case .nikonVivid: return "선명한 그린·샤프한 콘트라스트"
        case .fujiClassicChrome: return "에메랄드·실버 톤"
        case .fujiX100: return "청량한 시안·에메랄드 스냅"
        case .kodakGold200: return "골드 옐로우·따뜻한 필름"
        case .hasselblad500: return "6×6 중형 묵직한 계조"
        case .contaxT2: return "칼자이스 T*·90s 글로우"
        case .polaroidSX70: return "빈티지 즉석필름"
        }
    }

    /// 브랜드 그룹 라벨
    public var brandLabel: String {
        switch self {
        case .leicaSTD, .leicaVIV, .leicaCHR, .leicaMONO: return "LEICA"
        case .ccd2004, .ccdSoftGlow, .ccdCool: return "CCD"
        case .canonPortrait, .canonIXY: return "CANON"
        case .nikonClassic, .nikonVivid: return "NIKON"
        case .fujiClassicChrome, .fujiX100: return "FUJIFILM"
        case .kodakGold200: return "KODAK"
        case .hasselblad500: return "HASSELBLAD"
        case .contaxT2: return "CONTAX"
        case .polaroidSX70: return "POLAROID"
        }
    }

    /// 이 룩이 속한 바디 모드 (라이브 카메라 바디 스위치/프리셋 휠 연동)
    public var bodyMode: BodyMode {
        switch self {
        case .leicaSTD, .leicaVIV, .leicaCHR, .leicaMONO: return .leica
        case .ccd2004, .ccdSoftGlow, .ccdCool: return .ccd
        case .canonPortrait, .canonIXY: return .canon
        case .nikonClassic, .nikonVivid: return .nikon
        case .fujiClassicChrome, .fujiX100: return .fuji
        case .kodakGold200: return .kodak
        case .hasselblad500: return .hasselblad
        case .contaxT2: return .contax
        case .polaroidSX70: return .polaroid
        }
    }

    /// 이 룩에 매핑되는 브랜드 UI 테마
    public var brandTheme: CameraBrandTheme {
        switch self {
        case .leicaSTD, .leicaVIV, .leicaCHR, .leicaMONO: return .leica
        case .ccd2004, .ccdSoftGlow, .ccdCool: return .retroCCD
        case .canonPortrait, .canonIXY: return .canon
        case .nikonClassic, .nikonVivid: return .nikon
        case .fujiClassicChrome: return .fuji
        case .fujiX100: return .fujiX100
        case .kodakGold200: return .kodak
        case .hasselblad500: return .hasselblad
        case .contaxT2: return .contax
        case .polaroidSX70: return .polaroid
        }
    }

    public var isMonochrome: Bool { self == .leicaMONO }

    /// 즉석 화이트 하단 여백 프레임이 자동으로 어울리는 즉석필름 룩
    public var isInstantFilm: Bool { self == .polaroidSX70 }

    /// 이 룩의 필터 파라미터. `id`는 `rawValue`와 일치한다.
    public func filterParameters(
        grainStrength: Double = 0.55,
        vignetteStrength: Double = 0.45,
        exposureEV: Double = 0.0
    ) -> FilterParameters {
        switch self {
        case .leicaSTD: return RetroPresets.leica(.std, exposureEV: exposureEV)
        case .leicaVIV: return RetroPresets.leica(.viv, exposureEV: exposureEV)
        case .leicaCHR: return RetroPresets.leica(.chr, exposureEV: exposureEV)
        case .leicaMONO: return RetroPresets.leica(.mono, exposureEV: exposureEV)
        case .ccd2004: return RetroPresets.ccd(.ccd2004, grainStrength: grainStrength, vignetteStrength: vignetteStrength, exposureEV: exposureEV)
        case .ccdSoftGlow: return RetroPresets.ccd(.softGlow, grainStrength: grainStrength, vignetteStrength: vignetteStrength, exposureEV: exposureEV)
        case .ccdCool: return RetroPresets.ccd(.cool, grainStrength: grainStrength, vignetteStrength: vignetteStrength, exposureEV: exposureEV)
        case .canonPortrait: return RetroPresets.canon(.portrait, grainStrength: grainStrength, vignetteStrength: vignetteStrength, exposureEV: exposureEV)
        case .canonIXY: return RetroPresets.canon(.ixy, grainStrength: grainStrength, vignetteStrength: vignetteStrength, exposureEV: exposureEV)
        case .nikonClassic: return RetroPresets.nikon(.classic, grainStrength: grainStrength, vignetteStrength: vignetteStrength, exposureEV: exposureEV)
        case .nikonVivid: return RetroPresets.nikon(.vivid, grainStrength: grainStrength, vignetteStrength: vignetteStrength, exposureEV: exposureEV)
        case .fujiClassicChrome: return RetroPresets.fuji(.classicChrome, grainStrength: grainStrength, vignetteStrength: vignetteStrength, exposureEV: exposureEV)
        case .fujiX100: return RetroPresets.fuji(.x100, grainStrength: grainStrength, vignetteStrength: vignetteStrength, exposureEV: exposureEV)
        case .kodakGold200: return RetroPresets.kodak(.gold200, grainStrength: grainStrength, vignetteStrength: vignetteStrength, exposureEV: exposureEV)
        case .hasselblad500: return RetroPresets.hasselblad(.mediumFormat, grainStrength: grainStrength, vignetteStrength: vignetteStrength, exposureEV: exposureEV)
        case .contaxT2: return RetroPresets.contax(.tStar, grainStrength: grainStrength, vignetteStrength: vignetteStrength, exposureEV: exposureEV)
        case .polaroidSX70: return RetroPresets.polaroid(.sx70, grainStrength: grainStrength, vignetteStrength: vignetteStrength, exposureEV: exposureEV)
        }
    }
}

// MARK: - Filter Intensity Blending (0~100%)

/// 원본 픽셀과 필터 결과 픽셀을 `intensity`(0.0~1.0) 비율로 블렌딩한다.
public enum FilterIntensity {
    /// 0...1 범위로 클램프 (NaN/무한대는 기본 1.0)
    public static func clamped(_ value: Double) -> Double {
        guard value.isFinite else { return 1.0 }
        return min(1.0, max(0.0, value))
    }

    /// 0% = 원본, 100% = 필터 결과, 중간값은 선형 보간.
    public static func blend(original: RGBTriple, filtered: RGBTriple, intensity: Double) -> RGBTriple {
        let t = clamped(intensity)
        let inv = 1.0 - t
        return RGBTriple(
            r: clamp01(original.r * inv + filtered.r * t),
            g: clamp01(original.g * inv + filtered.g * t),
            b: clamp01(original.b * inv + filtered.b * t)
        )
    }

    private static func clamp01(_ value: Double) -> Double {
        min(1.0, max(0.0, value))
    }
}

public extension FilterParameters {
    /// 필터를 적용한 결과를 `intensity`(0.0~1.0) 비율로 원본과 블렌딩한 픽셀.
    func applyPixel(r: Double, g: Double, b: Double, intensity: Double) -> RGBTriple {
        let filtered = applyPixel(r: r, g: g, b: b)
        return FilterIntensity.blend(original: RGBTriple(r: r, g: g, b: b), filtered: filtered, intensity: intensity)
    }
}

// MARK: - Capture Mode (PHOTO / VIDEO)

public enum CaptureMode: String, CaseIterable, Identifiable, Codable {
    case photo
    case video

    public var id: String { rawValue }

    public var displayTitle: String {
        switch self {
        case .photo: return "PHOTO"
        case .video: return "VIDEO"
        }
    }

    public var koreanTitle: String {
        switch self {
        case .photo: return "사진"
        case .video: return "동영상"
        }
    }

    public var symbolName: String {
        switch self {
        case .photo: return "camera.fill"
        case .video: return "video.fill"
        }
    }

    public var next: CaptureMode { self == .photo ? .video : .photo }
}

// MARK: - Vintage Camcorder Timecode & 90s Overlay

public enum CamcorderTimecode {
    /// 초 단위 시간을 캠코더 타임코드로 포맷한다: "00:00", "01:05", 1시간 이상은 "1:01:01".
    public static func format(seconds: TimeInterval) -> String {
        let safe = seconds.isFinite ? seconds : 0
        let total = max(0, Int(floor(safe)))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let secs = total % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        }
        return String(format: "%02d:%02d", minutes, secs)
    }

    /// 빨간 닷 REC 타이머 라벨: "REC 00:07"
    public static func recLabel(seconds: TimeInterval) -> String {
        "REC " + format(seconds: seconds)
    }
}

/// 90년대 캠코더 화면에 찍히던 날짜/시각 오버레이 포맷.
public enum CamcorderOverlayFormatter {
    private static let monthAbbreviations = [
        "JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"
    ]

    /// "DEC. 18 2026"
    public static func dateText(for date: Date, calendar: Calendar = DateStampFormatter.defaultCalendar()) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        let monthIndex = min(12, max(1, c.month ?? 1)) - 1
        return String(format: "%@. %02d %04d", monthAbbreviations[monthIndex], c.day ?? 1, c.year ?? 2000)
    }

    /// "PM 9:03:05" (12시간제)
    public static func clockText(for date: Date, calendar: Calendar = DateStampFormatter.defaultCalendar()) -> String {
        let c = calendar.dateComponents([.hour, .minute, .second], from: date)
        let hour24 = c.hour ?? 0
        let suffix = hour24 >= 12 ? "PM" : "AM"
        var hour12 = hour24 % 12
        if hour12 == 0 { hour12 = 12 }
        return String(format: "%@ %d:%02d:%02d", suffix, hour12, c.minute ?? 0, c.second ?? 0)
    }

    /// 영상에 각인되는 두 줄: [시각, 날짜]
    public static func overlayLines(for date: Date, calendar: Calendar = DateStampFormatter.defaultCalendar()) -> [String] {
        [clockText(for: date, calendar: calendar), dateText(for: date, calendar: calendar)]
    }
}

/// 동영상 후처리(색감·그레인·90s 오버레이)에 사용하는 레시피.
public struct VideoGradeRecipe: Equatable {
    public let look: FilmLook
    public let filterID: String
    public let intensity: Double
    public let grainStrength: Double
    public let vignetteStrength: Double
    public let exposureEV: Double
    public let camcorderOverlayEnabled: Bool
    public let overlayLines: [String]

    public init(
        look: FilmLook,
        filterID: String,
        intensity: Double,
        grainStrength: Double,
        vignetteStrength: Double,
        exposureEV: Double,
        camcorderOverlayEnabled: Bool,
        overlayLines: [String]
    ) {
        self.look = look
        self.filterID = filterID
        self.intensity = intensity
        self.grainStrength = grainStrength
        self.vignetteStrength = vignetteStrength
        self.exposureEV = exposureEV
        self.camcorderOverlayEnabled = camcorderOverlayEnabled
        self.overlayLines = overlayLines
    }

    public static func make(
        settings: RetroSettings,
        timestamp: Date,
        calendar: Calendar = DateStampFormatter.defaultCalendar()
    ) -> VideoGradeRecipe {
        let look = settings.resolvedFilmLook
        let lines = settings.camcorderOverlayEnabled
            ? CamcorderOverlayFormatter.overlayLines(for: timestamp, calendar: calendar)
            : []
        return VideoGradeRecipe(
            look: look,
            filterID: look.rawValue,
            intensity: 1.0,
            grainStrength: settings.ccdGrainStrength,
            vignetteStrength: settings.ccdVignetteStrength,
            exposureEV: settings.exposureEV,
            camcorderOverlayEnabled: settings.camcorderOverlayEnabled,
            overlayLines: lines
        )
    }

    public func filterParameters() -> FilterParameters {
        look.filterParameters(grainStrength: grainStrength, vignetteStrength: vignetteStrength, exposureEV: exposureEV)
    }
}

// MARK: - Photo EXIF Metadata (후편집 인화 프레임)

/// 앨범 사진에서 읽어오는 촬영 스펙. 값이 없으면 사용자가 편집할 수 있다.
public struct PhotoEXIFMetadata: Equatable, Codable {
    public var focalLengthMM: Double?
    public var aperture: Double?
    public var exposureSeconds: Double?
    public var iso: Int?
    public var captureDate: Date?

    public init(
        focalLengthMM: Double? = nil,
        aperture: Double? = nil,
        exposureSeconds: Double? = nil,
        iso: Int? = nil,
        captureDate: Date? = nil
    ) {
        self.focalLengthMM = focalLengthMM
        self.aperture = aperture
        self.exposureSeconds = exposureSeconds
        self.iso = iso
        self.captureDate = captureDate
    }

    public static let empty = PhotoEXIFMetadata()

    public var isEmpty: Bool {
        focalLengthMM == nil && aperture == nil && exposureSeconds == nil && iso == nil && captureDate == nil
    }

    public var isComplete: Bool {
        focalLengthMM != nil && aperture != nil && exposureSeconds != nil && iso != nil && captureDate != nil
    }

    public var focalText: String? {
        guard let focal = focalLengthMM, focal > 0 else { return nil }
        if abs(focal - focal.rounded()) < 0.05 {
            return "\(Int(focal.rounded()))mm"
        }
        return String(format: "%.1fmm", focal)
    }

    public var apertureText: String? {
        guard let value = aperture, value > 0 else { return nil }
        if abs(value - value.rounded()) < 0.005 {
            return String(format: "f/%.1f", value)
        }
        let tenths = (value * 10).rounded()
        if abs(value * 10 - tenths) < 0.02 {
            return String(format: "f/%.1f", value)
        }
        return String(format: "f/%.2f", value)
    }

    public var shutterText: String? {
        guard let seconds = exposureSeconds, seconds > 0 else { return nil }
        return ManualExposure.shutterLabel(seconds)
    }

    public var isoText: String? {
        guard let value = iso, value > 0 else { return nil }
        return "ISO \(value)"
    }

    public var specComponents: [String] {
        [focalText, apertureText, shutterText, isoText].compactMap { $0 }
    }

    /// "50mm · f/1.8 · 1/125s · ISO 400"
    public var specLine: String {
        specComponents.joined(separator: " · ")
    }

    public func dateText(calendar: Calendar = DateStampFormatter.defaultCalendar()) -> String? {
        guard let date = captureDate else { return nil }
        return DateStampFormatter.leicaDateText(for: date, calendar: calendar)
    }

    /// 비어 있는 필드를 보조 값으로 채운다.
    public func merged(with fallback: PhotoEXIFMetadata) -> PhotoEXIFMetadata {
        PhotoEXIFMetadata(
            focalLengthMM: focalLengthMM ?? fallback.focalLengthMM,
            aperture: aperture ?? fallback.aperture,
            exposureSeconds: exposureSeconds ?? fallback.exposureSeconds,
            iso: iso ?? fallback.iso,
            captureDate: captureDate ?? fallback.captureDate
        )
    }

    // MARK: Editable field parsing

    public static func parseFocalLength(_ text: String) -> Double? {
        let cleaned = text.lowercased().replacingOccurrences(of: "mm", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard let value = Double(cleaned), value > 0 else { return nil }
        return value
    }

    public static func parseAperture(_ text: String) -> Double? {
        let cleaned = text.lowercased().replacingOccurrences(of: "f/", with: "").replacingOccurrences(of: "f", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard let value = Double(cleaned), value > 0 else { return nil }
        return value
    }

    public static func parseShutter(_ text: String) -> Double? {
        let cleaned = text.lowercased().replacingOccurrences(of: "s", with: "").replacingOccurrences(of: " ", with: "")
        guard !cleaned.isEmpty else { return nil }
        if cleaned.contains("/") {
            let parts = cleaned.split(separator: "/")
            guard parts.count == 2, let numerator = Double(parts[0]), let denominator = Double(parts[1]), numerator > 0, denominator > 0 else { return nil }
            return numerator / denominator
        }
        guard let value = Double(cleaned), value > 0 else { return nil }
        return value
    }

    public static func parseISO(_ text: String) -> Int? {
        let digits = text.filter { $0.isNumber }
        guard let value = Int(digits), value > 0 else { return nil }
        return value
    }

    /// EXIF "yyyy:MM:dd HH:mm:ss" 문자열 파싱
    public static func parseExifDateString(_ text: String, calendar: Calendar = DateStampFormatter.defaultCalendar()) -> Date? {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "yyyy:MM:dd HH:mm:ss"
        return formatter.date(from: text.trimmingCharacters(in: .whitespacesAndNewlines))
    }
}

// MARK: - Leica Gallery Print Frame (화이트 / 매트 블랙 여백 인화 프레임)

public enum GalleryPrintFrameStyle: String, CaseIterable, Identifiable, Codable {
    case white
    case matteBlack

    public var id: String { rawValue }

    public var displayTitle: String {
        switch self {
        case .white: return "화이트"
        case .matteBlack: return "매트 블랙"
        }
    }

    public var backgroundHex: UInt32 {
        switch self {
        case .white: return 0xF6F3EC
        case .matteBlack: return 0x111113
        }
    }

    public var inkHex: UInt32 {
        switch self {
        case .white: return 0x17181A
        case .matteBlack: return 0xF4F1EA
        }
    }

    public var subInkHex: UInt32 {
        switch self {
        case .white: return 0x55575C
        case .matteBlack: return 0x9A9C9F
        }
    }

    public var separatorHex: UInt32 {
        switch self {
        case .white: return 0xDDD8CC
        case .matteBlack: return 0x2A2B2E
        }
    }

    public var redDotHex: UInt32 { 0xD92B2B }
}

public struct GalleryPrintMetadata: Equatable {
    public let brandLabel: String
    public let specLine: String
    public let dateText: String
    public let caption: String
    public let lookTitle: String
    /// 시간/장소 각인 옵션이 켜져 있을 때의 한 줄
    public let stampLine: String

    public init(
        brandLabel: String = "LEICA LUX",
        specLine: String,
        dateText: String,
        caption: String = "",
        lookTitle: String = "",
        stampLine: String = ""
    ) {
        self.brandLabel = brandLabel
        self.specLine = specLine
        self.dateText = dateText
        self.caption = caption
        self.lookTitle = lookTitle
        self.stampLine = stampLine
    }

    /// 우측 상단 날짜 + 룩 이름: "2026.12.18 · 캐논 웜"
    public var dateLookText: String {
        [dateText, lookTitle].filter { !$0.isEmpty }.joined(separator: " · ")
    }

    public static func make(
        exif: PhotoEXIFMetadata,
        look: FilmLook,
        caption: String = "",
        date: Date = Date(),
        calendar: Calendar = DateStampFormatter.defaultCalendar(),
        stampLine: String = ""
    ) -> GalleryPrintMetadata {
        let resolvedDate = exif.captureDate ?? date
        let spec = exif.specLine.isEmpty ? look.englishName : exif.specLine
        return GalleryPrintMetadata(
            brandLabel: "LEICA LUX",
            specLine: spec,
            dateText: DateStampFormatter.leicaDateText(for: resolvedDate, calendar: calendar),
            caption: caption.trimmingCharacters(in: .whitespacesAndNewlines),
            lookTitle: look.displayName,
            stampLine: stampLine.trimmingCharacters(in: .whitespacesAndNewlines)
        )
    }
}

public struct GalleryPrintLayout: Equatable {
    public let style: GalleryPrintFrameStyle
    public let photoWidth: Int
    public let photoHeight: Int
    public let border: Int
    public let footerHeight: Int
    public let outputWidth: Int
    public let outputHeight: Int
    public let photoRect: PixelRect
    public let footerRect: PixelRect
    public let redDotRect: PixelRect
    public let brandRect: PixelRect
    public let specRect: PixelRect
    public let dateRect: PixelRect
    public let captionRect: PixelRect
    public let brandFontSize: Double
    public let specFontSize: Double
    public let dateFontSize: Double
    public let captionFontSize: Double
    public let hasCaption: Bool
    public let backgroundColorHex: UInt32
    public let inkColorHex: UInt32
    public let subInkColorHex: UInt32
    public let separatorColorHex: UInt32
    public let redDotColorHex: UInt32
    public let hasStamp: Bool
    public let stampRect: PixelRect?
    public let stampFontSize: Double

    public static func make(
        photoWidth: Int,
        photoHeight: Int,
        style: GalleryPrintFrameStyle,
        hasCaption: Bool = true,
        hasStamp: Bool = false
    ) -> GalleryPrintLayout {
        let width = max(1, photoWidth)
        let height = max(1, photoHeight)
        let border = max(18, Int((Double(min(width, height)) * 0.045).rounded()))
        let baseFooter = max(64, Int((Double(border) * 2.0).rounded()))
        let captionExtra = hasCaption ? max(28, Int((Double(border) * 0.62).rounded())) : 0
        let stampExtra = hasStamp ? max(26, Int((Double(border) * 0.58).rounded())) : 0
        let footerHeight = baseFooter + captionExtra + stampExtra
        let outputWidth = width + border * 2
        let outputHeight = border + height + footerHeight + border
        let photoRect = PixelRect(x: border, y: border, width: width, height: height)
        let footerTop = border + height
        let footerRect = PixelRect(x: border, y: footerTop, width: width, height: footerHeight)

        let textPad = max(10, Int((Double(border) * 0.32).rounded()))
        let contentX = border + textPad
        let contentW = max(20, width - textPad * 2)
        let topPad = max(8, Int((Double(baseFooter) * 0.18).rounded()))
        let dotDiameter = max(10, Int((Double(baseFooter) * 0.22).rounded()))
        let dotX = contentX
        let dotY = footerTop + topPad + max(0, (Int((Double(baseFooter) * 0.24) * 1.25) - dotDiameter) / 2)
        let gap = max(6, dotDiameter / 2)
        let textX = dotX + dotDiameter + gap
        let rightWidth = max(24, Int((Double(contentW) * 0.34).rounded()))
        let rightX = contentX + contentW - rightWidth
        let leftWidth = max(0, rightX - gap - textX)

        let brandFont = max(11, Double(baseFooter) * 0.24)
        let specFont = max(9, Double(baseFooter) * 0.17)
        let dateFont = max(9, Double(baseFooter) * 0.17)
        let captionFont = max(9, Double(baseFooter) * 0.16)
        let brandH = Int((brandFont * 1.25).rounded())
        let specH = Int((specFont * 1.25).rounded())
        let dateH = Int((dateFont * 1.25).rounded())
        let rowGap = max(2, Int((Double(baseFooter) * 0.04).rounded()))

        let brandRect = PixelRect(x: textX, y: footerTop + topPad, width: leftWidth, height: brandH)
        let specRect = PixelRect(x: textX, y: footerTop + topPad + brandH + rowGap, width: leftWidth, height: specH)
        let dateRect = PixelRect(x: rightX, y: footerTop + topPad, width: rightWidth, height: dateH)
        let captionTop = footerTop + topPad + brandH + rowGap + specH + max(6, Int((Double(baseFooter) * 0.12).rounded()))
        let captionH = hasCaption ? Int((captionFont * 1.3).rounded()) : 0
        let captionRect = PixelRect(x: contentX, y: captionTop, width: contentW, height: captionH)

        // 시간/장소 각인 줄: 문구 아래, 카드가 없으면 바로 아래
        let stampFont = hasStamp ? max(9, Double(baseFooter) * 0.155) : 0.0
        let stampH = hasStamp ? Int((stampFont * 1.3).rounded()) : 0
        let stampTop = captionTop + captionH + (hasCaption ? max(3, Int((Double(baseFooter) * 0.04).rounded())) : 0)
        let stampRect = hasStamp ? PixelRect(x: contentX, y: stampTop, width: contentW, height: stampH) : nil

        return GalleryPrintLayout(
            style: style,
            photoWidth: width,
            photoHeight: height,
            border: border,
            footerHeight: footerHeight,
            outputWidth: outputWidth,
            outputHeight: outputHeight,
            photoRect: photoRect,
            footerRect: footerRect,
            redDotRect: PixelRect(x: dotX, y: dotY, width: dotDiameter, height: dotDiameter),
            brandRect: brandRect,
            specRect: specRect,
            dateRect: dateRect,
            captionRect: captionRect,
            brandFontSize: brandFont,
            specFontSize: specFont,
            dateFontSize: dateFont,
            captionFontSize: captionFont,
            hasCaption: hasCaption,
            backgroundColorHex: style.backgroundHex,
            inkColorHex: style.inkHex,
            subInkColorHex: style.subInkHex,
            separatorColorHex: style.separatorHex,
            redDotColorHex: style.redDotHex,
            hasStamp: hasStamp,
            stampRect: stampRect,
            stampFontSize: stampFont
        )
    }
}

// MARK: - Polaroid SX-70 Instant White Frame

public struct PolaroidFrameMetadata: Equatable {
    public let brandLabel: String
    public let caption: String
    public let dateText: String
    public let stampLine: String

    public init(brandLabel: String = "POLAROID SX-70", caption: String = "", dateText: String = "", stampLine: String = "") {
        self.brandLabel = brandLabel
        self.caption = caption
        self.dateText = dateText
        self.stampLine = stampLine
    }

    public static func make(
        caption: String = "",
        date: Date = Date(),
        calendar: Calendar = DateStampFormatter.defaultCalendar(),
        stampLine: String = ""
    ) -> PolaroidFrameMetadata {
        PolaroidFrameMetadata(
            brandLabel: "POLAROID SX-70",
            caption: caption.trimmingCharacters(in: .whitespacesAndNewlines),
            dateText: DateStampFormatter.leicaDateText(for: date, calendar: calendar),
            stampLine: stampLine.trimmingCharacters(in: .whitespacesAndNewlines)
        )
    }
}

public struct PolaroidFrameLayout: Equatable {
    public let photoWidth: Int
    public let photoHeight: Int
    public let sideBorder: Int
    public let topBorder: Int
    public let bottomBorder: Int
    public let outputWidth: Int
    public let outputHeight: Int
    public let photoRect: PixelRect
    public let bottomRect: PixelRect
    public let brandRect: PixelRect
    public let dateRect: PixelRect
    public let captionRect: PixelRect
    public let brandFontSize: Double
    public let dateFontSize: Double
    public let captionFontSize: Double
    public let hasCaption: Bool
    public let backgroundColorHex: UInt32
    public let inkColorHex: UInt32
    public let hasStamp: Bool
    public let stampRect: PixelRect?
    public let stampFontSize: Double

    public static func make(photoWidth: Int, photoHeight: Int, hasCaption: Bool = false, hasStamp: Bool = false) -> PolaroidFrameLayout {
        let width = max(1, photoWidth)
        let height = max(1, photoHeight)
        let side = max(18, Int((Double(min(width, height)) * 0.065).rounded()))
        let top = side
        let bottom = max(64, Int((Double(side) * 3.1).rounded()))
            + (hasCaption ? max(24, Int((Double(side) * 0.9).rounded())) : 0)
            + (hasStamp ? max(26, Int((Double(side) * 0.95).rounded())) : 0)
        let outputWidth = width + side * 2
        let outputHeight = top + height + bottom
        let photoRect = PixelRect(x: side, y: top, width: width, height: height)
        let bottomRect = PixelRect(x: side, y: top + height, width: width, height: bottom)

        let textPad = max(10, Int((Double(side) * 0.15).rounded()))
        let contentX = side + textPad
        let contentW = max(20, width - textPad * 2)
        let brandFont = max(10, Double(bottom) * 0.14)
        let dateFont = max(9, Double(bottom) * 0.10)
        let captionFont = max(9, Double(bottom) * 0.115)
        let brandH = Int((brandFont * 1.25).rounded())
        let dateH = Int((dateFont * 1.25).rounded())
        let brandTop = top + height + max(8, Int((Double(bottom) * 0.14).rounded()))
        let brandW = max(20, Int(Double(contentW) * 0.62))
        let dateW = max(0, contentW - brandW - max(6, textPad))
        let brandRect = PixelRect(x: contentX, y: brandTop, width: brandW, height: brandH)
        let dateRect = PixelRect(x: contentX + contentW - dateW, y: brandTop + max(0, (brandH - dateH)), width: dateW, height: dateH)
        let captionTop = brandRect.maxY + max(4, Int((Double(bottom) * 0.04).rounded()))
        let captionH = hasCaption ? Int((captionFont * 1.3).rounded()) : 0
        let captionRect = PixelRect(x: contentX, y: captionTop, width: contentW, height: captionH)

        // 시간/장소 각인 줄: 문구 아래, 카드가 없으면 바로 아래
        let stampFont = hasStamp ? max(9, Double(bottom) * 0.10) : 0.0
        let stampH = hasStamp ? Int((stampFont * 1.25).rounded()) : 0
        let stampTop = captionRect.maxY + (hasCaption ? max(3, Int((Double(bottom) * 0.025).rounded())) : 0)
        let stampRect = hasStamp ? PixelRect(x: contentX, y: stampTop, width: contentW, height: stampH) : nil

        return PolaroidFrameLayout(
            photoWidth: width,
            photoHeight: height,
            sideBorder: side,
            topBorder: top,
            bottomBorder: bottom,
            outputWidth: outputWidth,
            outputHeight: outputHeight,
            photoRect: photoRect,
            bottomRect: bottomRect,
            brandRect: brandRect,
            dateRect: dateRect,
            captionRect: captionRect,
            brandFontSize: brandFont,
            dateFontSize: dateFont,
            captionFontSize: captionFont,
            hasCaption: hasCaption,
            backgroundColorHex: 0xF7F4EA,
            inkColorHex: 0x2B2620,
            hasStamp: hasStamp,
            stampRect: stampRect,
            stampFontSize: stampFont
        )
    }
}

// MARK: - 4-Cut Photo Booth (2×2 · 1×4 Strip)

public enum PhotoBoothLayoutMode: String, CaseIterable, Identifiable, Codable {
    case grid2x2 = "2x2"
    case strip1x4 = "1x4"

    public var id: String { rawValue }

    public var displayTitle: String {
        switch self {
        case .grid2x2: return "2×2"
        case .strip1x4: return "1×4 스트립"
        }
    }

    public var columns: Int { self == .grid2x2 ? 2 : 1 }
    public var rows: Int { self == .grid2x2 ? 2 : 4 }
    public var cellCount: Int { 4 }

    public var next: PhotoBoothLayoutMode { self == .grid2x2 ? .strip1x4 : .grid2x2 }
}

public enum PhotoBoothFrameStyle: String, CaseIterable, Identifiable, Codable {
    case white
    case matteBlack

    public var id: String { rawValue }

    public var displayTitle: String {
        switch self {
        case .white: return "화이트"
        case .matteBlack: return "매트 블랙"
        }
    }

    public var backgroundHex: UInt32 {
        switch self {
        case .white: return 0xF6F3EC
        case .matteBlack: return 0x111113
        }
    }

    public var inkHex: UInt32 {
        switch self {
        case .white: return 0x17181A
        case .matteBlack: return 0xF4F1EA
        }
    }

    public var subInkHex: UInt32 {
        switch self {
        case .white: return 0x55575C
        case .matteBlack: return 0x9A9C9F
        }
    }

    public var borderHex: UInt32 {
        switch self {
        case .white: return 0xD6D0C2
        case .matteBlack: return 0x2E3034
        }
    }
}

public struct PhotoBoothMetadata: Equatable {
    public let dateText: String
    public let caption: String
    public let lookTitle: String
    /// 시간/장소 각인 옵션이 켜져 있을 때의 한 줄
    public let stampLine: String

    public init(dateText: String, caption: String = "", lookTitle: String = "", stampLine: String = "") {
        self.dateText = dateText
        self.caption = caption
        self.lookTitle = lookTitle
        self.stampLine = stampLine
    }

    /// 좌측 하단 각인: "2026.12.18 · 캐논 웜"
    public var dateLine: String {
        [dateText, lookTitle].filter { !$0.isEmpty }.joined(separator: " · ")
    }

    public static func make(
        date: Date = Date(),
        caption: String = "",
        look: FilmLook? = nil,
        calendar: Calendar = DateStampFormatter.defaultCalendar(),
        stampLine: String = ""
    ) -> PhotoBoothMetadata {
        PhotoBoothMetadata(
            dateText: DateStampFormatter.leicaDateText(for: date, calendar: calendar),
            caption: caption.trimmingCharacters(in: .whitespacesAndNewlines),
            lookTitle: look?.displayName ?? "",
            stampLine: stampLine.trimmingCharacters(in: .whitespacesAndNewlines)
        )
    }
}

public struct PhotoBoothLayout: Equatable {
    public let mode: PhotoBoothLayoutMode
    public let style: PhotoBoothFrameStyle
    public let cellWidth: Int
    public let cellHeight: Int
    public let outerPadding: Int
    public let gutter: Int
    public let footerHeight: Int
    public let outputWidth: Int
    public let outputHeight: Int
    public let cellRects: [PixelRect]
    public let footerRect: PixelRect
    public let dateRect: PixelRect
    public let captionRect: PixelRect
    public let dateFontSize: Double
    public let captionFontSize: Double
    public let hasCaption: Bool
    public let backgroundColorHex: UInt32
    public let inkHex: UInt32
    public let subInkHex: UInt32
    public let borderHex: UInt32
    public let hasStamp: Bool
    public let stampRect: PixelRect?
    public let stampFontSize: Double

    public static func make(
        mode: PhotoBoothLayoutMode,
        style: PhotoBoothFrameStyle,
        cellWidth: Int,
        cellHeight: Int,
        hasCaption: Bool = true,
        hasStamp: Bool = false
    ) -> PhotoBoothLayout {
        let cw = max(1, cellWidth)
        let ch = max(1, cellHeight)
        let pad = max(14, Int((Double(min(cw, ch)) * 0.055).rounded()))
        let gutter = max(8, Int((Double(pad) * 0.55).rounded()))
        let footer = max(48, Int((Double(pad) * 2.2).rounded()))
            + (hasCaption ? max(20, Int((Double(pad) * 0.7).rounded())) : 0)
            + (hasStamp ? max(24, Int((Double(pad) * 0.9).rounded())) : 0)
        let columns = mode.columns
        let rows = mode.rows
        let outputWidth = pad * 2 + cw * columns + gutter * (columns - 1)
        let contentHeight = ch * rows + gutter * (rows - 1)
        let outputHeight = pad + contentHeight + footer + pad

        var rects: [PixelRect] = []
        for row in 0..<rows {
            for column in 0..<columns {
                rects.append(PixelRect(
                    x: pad + column * (cw + gutter),
                    y: pad + row * (ch + gutter),
                    width: cw,
                    height: ch
                ))
            }
        }

        let footerTop = pad + contentHeight
        let footerRect = PixelRect(x: pad, y: footerTop, width: outputWidth - pad * 2, height: footer)
        let innerTop = footerTop + max(8, Int((Double(footer) * 0.20).rounded()))
        let dateFont = max(10, Double(footer) * 0.22)
        let captionFont = max(9, Double(footer) * 0.17)
        let dateH = Int((dateFont * 1.25).rounded())
        let captionH = hasCaption ? Int((captionFont * 1.25).rounded()) : 0
        let contentW = max(20, outputWidth - pad * 2)
        let dateW = max(24, Int((Double(contentW) * 0.36).rounded()))
        let dateRect = PixelRect(x: pad, y: innerTop, width: dateW, height: dateH)
        let captionX = pad + dateW + max(6, gutter)
        let captionW = max(0, (outputWidth - pad) - captionX)
        let captionRect = PixelRect(x: captionX, y: innerTop + max(0, (dateH - captionH) / 2), width: captionW, height: captionH)

        // 시간/장소 각인 줄: 날짜 줄 아래 왼쪽 정렬
        let stampFont = hasStamp ? max(9, Double(footer) * 0.17) : 0.0
        let stampH = hasStamp ? Int((stampFont * 1.25).rounded()) : 0
        let stampTop = innerTop + dateH + max(4, Int((Double(footer) * 0.05).rounded()))
        let stampRect = hasStamp ? PixelRect(x: pad, y: stampTop, width: contentW, height: stampH) : nil

        return PhotoBoothLayout(
            mode: mode,
            style: style,
            cellWidth: cw,
            cellHeight: ch,
            outerPadding: pad,
            gutter: gutter,
            footerHeight: footer,
            outputWidth: outputWidth,
            outputHeight: outputHeight,
            cellRects: rects,
            footerRect: footerRect,
            dateRect: dateRect,
            captionRect: captionRect,
            dateFontSize: dateFont,
            captionFontSize: captionFont,
            hasCaption: hasCaption,
            backgroundColorHex: style.backgroundHex,
            inkHex: style.inkHex,
            subInkHex: style.subInkHex,
            borderHex: style.borderHex,
            hasStamp: hasStamp,
            stampRect: stampRect,
            stampFontSize: stampFont
        )
    }
}

// MARK: - Film Roll (필름 롤 · 밀착 인화지 보관소)

public enum FilmRollMediaKind: String, Codable {
    case photo
    case video
}

/// 촬영 스펙 메타데이터 (렌즈·조리개·셔터·ISO·필터)
public struct FilmRollMetadata: Equatable, Codable {
    public var lookID: String
    public var lookName: String
    public var lensName: String
    public var focalLengthMM: Int
    public var apertureLabel: String
    public var shutterLabel: String
    public var isoLabel: String
    public var presetCode: String
    public var filterName: String
    public var caption: String?

    public init(
        lookID: String,
        lookName: String,
        lensName: String,
        focalLengthMM: Int,
        apertureLabel: String,
        shutterLabel: String,
        isoLabel: String,
        presetCode: String,
        filterName: String,
        caption: String? = nil
    ) {
        self.lookID = lookID
        self.lookName = lookName
        self.lensName = lensName
        self.focalLengthMM = focalLengthMM
        self.apertureLabel = apertureLabel
        self.shutterLabel = shutterLabel
        self.isoLabel = isoLabel
        self.presetCode = presetCode
        self.filterName = filterName
        self.caption = caption
    }

    public static func make(
        settings: RetroSettings,
        liveExposure: LiveExposureReading? = nil,
        physicalApertureSupported: Bool = true,
        caption: String? = nil
    ) -> FilmRollMetadata {
        let readout = FakeExposureMeter.readout(
            for: settings,
            liveExposure: liveExposure,
            physicalApertureSupported: physicalApertureSupported
        )
        let look = settings.resolvedFilmLook
        return FilmRollMetadata(
            lookID: look.rawValue,
            lookName: look.displayName,
            lensName: settings.zoomLevel.lensName,
            focalLengthMM: settings.zoomLevel.focalLengthMM,
            apertureLabel: readout.apertureText,
            shutterLabel: readout.shutterText,
            isoLabel: readout.isoText,
            presetCode: look.rawValue,
            filterName: look.displayName,
            caption: caption
        )
    }
}

public struct FilmRollItem: Equatable, Codable, Identifiable {
    public let id: UUID
    public var kind: FilmRollMediaKind
    public var fileName: String
    public var thumbnailFileName: String
    public var createdAt: Date
    public var lookID: String
    public var lookName: String
    public var lensName: String
    public var focalLengthMM: Int
    public var apertureLabel: String
    public var shutterLabel: String
    public var isoLabel: String
    public var presetCode: String
    public var filterName: String
    public var caption: String?
    public var isFavorite: Bool
    public var durationSeconds: Double?

    public init(
        id: UUID = UUID(),
        kind: FilmRollMediaKind,
        fileName: String,
        thumbnailFileName: String,
        createdAt: Date = Date(),
        lookID: String,
        lookName: String,
        lensName: String,
        focalLengthMM: Int,
        apertureLabel: String,
        shutterLabel: String,
        isoLabel: String,
        presetCode: String,
        filterName: String,
        caption: String? = nil,
        isFavorite: Bool = false,
        durationSeconds: Double? = nil
    ) {
        self.id = id
        self.kind = kind
        self.fileName = fileName
        self.thumbnailFileName = thumbnailFileName
        self.createdAt = createdAt
        self.lookID = lookID
        self.lookName = lookName
        self.lensName = lensName
        self.focalLengthMM = focalLengthMM
        self.apertureLabel = apertureLabel
        self.shutterLabel = shutterLabel
        self.isoLabel = isoLabel
        self.presetCode = presetCode
        self.filterName = filterName
        self.caption = caption
        self.isFavorite = isFavorite
        self.durationSeconds = durationSeconds
    }

    /// 밀착 인화지 캡션: "50mm · f/1.8 · STD"
    public var specCaption: String {
        "\(focalLengthMM)mm · \(apertureLabel) · \(filterName)"
    }
}

/// 앱 문서 디렉터리의 필름 롤 저장소.
/// 이미지/동영상 파일과 썸네일, 촬영 스펙 인덱스(index.json)를 함께 보관한다.
public final class FilmRollStore {
    public static let shared = FilmRollStore()

    public let directoryURL: URL
    private let fileManager: FileManager
    private let lock = NSLock()
    private var itemsStorage: [FilmRollItem] = []
    private let indexFileName = "index.json"
    private let photosFolderName = "photos"
    private let videosFolderName = "videos"
    private let thumbsFolderName = "thumbs"

    public init(directory: URL? = nil, fileManager: FileManager = .default) {
        self.fileManager = fileManager
        if let directory = directory {
            self.directoryURL = directory
        } else if let docs = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first {
            self.directoryURL = docs.appendingPathComponent("RetroLeicaCam", isDirectory: true)
        } else {
            self.directoryURL = fileManager.temporaryDirectory.appendingPathComponent("RetroLeicaCam", isDirectory: true)
        }
        prepareDirectories()
        _ = reload()
    }

    public var indexURL: URL { directoryURL.appendingPathComponent(indexFileName) }
    public var photosDirectoryURL: URL { directoryURL.appendingPathComponent(photosFolderName, isDirectory: true) }
    public var videosDirectoryURL: URL { directoryURL.appendingPathComponent(videosFolderName, isDirectory: true) }
    public var thumbsDirectoryURL: URL { directoryURL.appendingPathComponent(thumbsFolderName, isDirectory: true) }

    private func prepareDirectories() {
        let fm = fileManager
        for url in [directoryURL, photosDirectoryURL, videosDirectoryURL, thumbsDirectoryURL] {
            if !fm.fileExists(atPath: url.path) {
                try? fm.createDirectory(at: url, withIntermediateDirectories: true)
            }
        }
    }

    /// 인덱스를 다시 읽어 최신순(촬영 시각 내림차순)으로 정렬한다.
    @discardableResult
    public func reload() -> [FilmRollItem] {
        lock.lock()
        defer { lock.unlock() }
        guard let data = try? Data(contentsOf: indexURL),
              let decoded = try? JSONDecoder().decode([FilmRollItem].self, from: data) else {
            itemsStorage = []
            return []
        }
        itemsStorage = decoded.sorted { lhs, rhs in
            if lhs.createdAt == rhs.createdAt { return lhs.id.uuidString < rhs.id.uuidString }
            return lhs.createdAt > rhs.createdAt
        }
        return itemsStorage
    }

    public var items: [FilmRollItem] {
        lock.lock()
        defer { lock.unlock() }
        return itemsStorage
    }

    public func item(withID id: UUID) -> FilmRollItem? {
        lock.lock()
        defer { lock.unlock() }
        return itemsStorage.first(where: { $0.id == id })
    }

    /// ★ 베스트 컷만 보거나 전체를 본다.
    public func filtered(favoritesOnly: Bool) -> [FilmRollItem] {
        let all = items
        return favoritesOnly ? all.filter { $0.isFavorite } : all
    }

    @discardableResult
    public func addPhoto(
        imageData: Data,
        thumbnailData: Data? = nil,
        metadata: FilmRollMetadata,
        createdAt: Date = Date()
    ) throws -> FilmRollItem {
        prepareDirectories()
        let id = UUID()
        let fileName = "\(id.uuidString).jpg"
        let thumbnailFileName = "\(id.uuidString).jpg"
        try imageData.write(to: photosDirectoryURL.appendingPathComponent(fileName), options: .atomic)
        try (thumbnailData ?? imageData).write(to: thumbsDirectoryURL.appendingPathComponent(thumbnailFileName), options: .atomic)
        let item = makeItem(
            id: id,
            kind: .photo,
            fileName: fileName,
            thumbnailFileName: thumbnailFileName,
            metadata: metadata,
            createdAt: createdAt,
            durationSeconds: nil
        )
        insert(item)
        return item
    }

    @discardableResult
    public func addVideo(
        videoURL: URL,
        thumbnailData: Data? = nil,
        metadata: FilmRollMetadata,
        durationSeconds: Double,
        createdAt: Date = Date()
    ) throws -> FilmRollItem {
        prepareDirectories()
        let id = UUID()
        let ext = videoURL.pathExtension.isEmpty ? "mp4" : videoURL.pathExtension
        let fileName = "\(id.uuidString).\(ext)"
        let thumbnailFileName = "\(id.uuidString).jpg"
        let destination = videosDirectoryURL.appendingPathComponent(fileName)
        if fileManager.fileExists(atPath: destination.path) {
            try fileManager.removeItem(at: destination)
        }
        try fileManager.copyItem(at: videoURL, to: destination)
        if let thumbnailData = thumbnailData {
            try thumbnailData.write(to: thumbsDirectoryURL.appendingPathComponent(thumbnailFileName), options: .atomic)
        }
        let item = makeItem(
            id: id,
            kind: .video,
            fileName: fileName,
            thumbnailFileName: thumbnailFileName,
            metadata: metadata,
            createdAt: createdAt,
            durationSeconds: durationSeconds
        )
        insert(item)
        return item
    }

    private func makeItem(
        id: UUID,
        kind: FilmRollMediaKind,
        fileName: String,
        thumbnailFileName: String,
        metadata: FilmRollMetadata,
        createdAt: Date,
        durationSeconds: Double?
    ) -> FilmRollItem {
        FilmRollItem(
            id: id,
            kind: kind,
            fileName: fileName,
            thumbnailFileName: thumbnailFileName,
            createdAt: createdAt,
            lookID: metadata.lookID,
            lookName: metadata.lookName,
            lensName: metadata.lensName,
            focalLengthMM: metadata.focalLengthMM,
            apertureLabel: metadata.apertureLabel,
            shutterLabel: metadata.shutterLabel,
            isoLabel: metadata.isoLabel,
            presetCode: metadata.presetCode,
            filterName: metadata.filterName,
            caption: metadata.caption,
            isFavorite: false,
            durationSeconds: durationSeconds
        )
    }

    private func insert(_ item: FilmRollItem) {
        lock.lock()
        itemsStorage.insert(item, at: 0)
        itemsStorage.sort { lhs, rhs in
            if lhs.createdAt == rhs.createdAt { return lhs.id.uuidString < rhs.id.uuidString }
            return lhs.createdAt > rhs.createdAt
        }
        let snapshot = itemsStorage
        lock.unlock()
        saveIndex(snapshot)
    }

    @discardableResult
    public func toggleFavorite(id: UUID) -> FilmRollItem? {
        lock.lock()
        guard let index = itemsStorage.firstIndex(where: { $0.id == id }) else {
            lock.unlock()
            return nil
        }
        itemsStorage[index].isFavorite.toggle()
        let updated = itemsStorage[index]
        let snapshot = itemsStorage
        lock.unlock()
        saveIndex(snapshot)
        return updated
    }

    @discardableResult
    public func delete(id: UUID) -> Bool {
        lock.lock()
        guard let index = itemsStorage.firstIndex(where: { $0.id == id }) else {
            lock.unlock()
            return false
        }
        let removed = itemsStorage.remove(at: index)
        let snapshot = itemsStorage
        lock.unlock()
        let fm = fileManager
        let mainURL = removed.kind == .video
            ? videosDirectoryURL.appendingPathComponent(removed.fileName)
            : photosDirectoryURL.appendingPathComponent(removed.fileName)
        let thumbURL = thumbsDirectoryURL.appendingPathComponent(removed.thumbnailFileName)
        try? fm.removeItem(at: mainURL)
        try? fm.removeItem(at: thumbURL)
        saveIndex(snapshot)
        return true
    }

    public func imageURL(for item: FilmRollItem) -> URL {
        imageURL(forID: item.id, kind: item.kind, fileName: item.fileName)
    }

    public func imageURL(forID id: UUID, kind: FilmRollMediaKind, fileName: String) -> URL {
        let folder = kind == .video ? videosDirectoryURL : photosDirectoryURL
        return folder.appendingPathComponent(fileName)
    }

    public func thumbnailURL(for item: FilmRollItem) -> URL {
        thumbsDirectoryURL.appendingPathComponent(item.thumbnailFileName)
    }

    public func imageData(for item: FilmRollItem) -> Data? {
        try? Data(contentsOf: imageURL(for: item))
    }

    private func saveIndex(_ snapshot: [FilmRollItem]) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(snapshot) else { return }
        try? data.write(to: indexURL, options: .atomic)
    }
}

// MARK: - Mechanical Shutter & Dial Sounds (16-bit PCM WAV 합성)

/// 브랜드별 기계식 셔터/다이얼 사운드 스타일.
public enum ShutterSoundStyle: String, CaseIterable, Codable {
    case clothShutter      // Leica: 묵직하고 짧은 천막 셔터 (tchak)
    case metalSLR          // Canon / Nikon / Fuji / Contax / Kodak: 경쾌한 금속 SLR 미러 (ka-chak)
    case mediumFormatLeaf  // Hasselblad 500C/M: 묵직한 중형 리프 셔터 + 미러 덤프 (klunk)
    case instantMotor      // Polaroid SX-70: 셔터 클릭 + 즉석 필름 배출 모터 (chik-whir)
    case compactDigital    // CCD 2004: 가벼운 콤팩트 디지털 셔터 (click)
    case dialClick         // 다이얼/필터/줌/조리개 변경 틱

    /// UI/테스트용 한국어 설명
    public var koreanDescription: String {
        switch self {
        case .clothShutter: return "천막 셔터 (tchak)"
        case .metalSLR: return "금속 SLR 미러 셔터 (ka-chak)"
        case .mediumFormatLeaf: return "중형 리프 셔터 + 미러 덤프 (klunk)"
        case .instantMotor: return "즉석 필름 배출 모터 (chik-whir)"
        case .compactDigital: return "콤팩트 디지털 셔터 (click)"
        case .dialClick: return "다이얼 클릭 틱"
        }
    }
}

/// 사운드 합성에 사용하는 기계식 셔터 프로파일.
public struct ShutterSoundProfile: Equatable {
    public let style: ShutterSoundStyle
    public let displayName: String
    public let durationSeconds: Double
    /// 기계적 타격(임팩트)이 시작되는 시각(초) 목록
    public let impactOffsets: [Double]
    /// 각 임팩트의 감쇠 시정수(초)
    public let impactDecay: Double
    /// 바디의 묵직한 저역 성분 주파수(Hz)
    public let bodyHz: Double
    /// 금속 클릭 성분 주파수(Hz)
    public let clickHz: Double
    /// 노이즈 버스트 혼합 비율 (0...1)
    public let noiseMix: Double
    /// 즉석 필름 배출 모터 주파수(Hz) — 모터가 없는 프로파일은 nil
    public let motorHz: Double?
    /// 모터가 시작되는 시각(초)
    public let motorStartSeconds: Double?
    /// 모터가 돌아가는 시간(초)
    public let motorDurationSeconds: Double?
    /// 모터 진폭 (0...1)
    public let motorAmplitude: Double

    public init(
        style: ShutterSoundStyle,
        displayName: String,
        durationSeconds: Double,
        impactOffsets: [Double],
        impactDecay: Double,
        bodyHz: Double,
        clickHz: Double,
        noiseMix: Double,
        motorHz: Double? = nil,
        motorStartSeconds: Double? = nil,
        motorDurationSeconds: Double? = nil,
        motorAmplitude: Double = 0.0
    ) {
        self.style = style
        self.displayName = displayName
        self.durationSeconds = durationSeconds
        self.impactOffsets = impactOffsets
        self.impactDecay = impactDecay
        self.bodyHz = bodyHz
        self.clickHz = clickHz
        self.noiseMix = noiseMix
        self.motorHz = motorHz
        self.motorStartSeconds = motorStartSeconds
        self.motorDurationSeconds = motorDurationSeconds
        self.motorAmplitude = motorAmplitude
    }

    public var impactCount: Int { impactOffsets.count }
    public var hasMotor: Bool { motorHz != nil && (motorDurationSeconds ?? 0) > 0 }
}

/// `CameraBrandTheme` → 기계식 셔터 사운드 프로파일 카탈로그.
public enum ShutterSoundCatalog {

    public static let clothShutter = ShutterSoundProfile(
        style: .clothShutter,
        displayName: "tchak",
        durationSeconds: 0.12,
        impactOffsets: [0.0, 0.042],
        impactDecay: 0.030,
        bodyHz: 190,
        clickHz: 2500,
        noiseMix: 0.55
    )

    public static let metalSLR = ShutterSoundProfile(
        style: .metalSLR,
        displayName: "ka-chak",
        durationSeconds: 0.16,
        impactOffsets: [0.0, 0.072],
        impactDecay: 0.026,
        bodyHz: 150,
        clickHz: 3400,
        noiseMix: 0.35
    )

    public static let mediumFormatLeaf = ShutterSoundProfile(
        style: .mediumFormatLeaf,
        displayName: "klunk",
        durationSeconds: 0.32,
        impactOffsets: [0.0, 0.048, 0.165],
        impactDecay: 0.075,
        bodyHz: 72,
        clickHz: 1450,
        noiseMix: 0.45
    )

    public static let instantMotor = ShutterSoundProfile(
        style: .instantMotor,
        displayName: "chik-whir",
        durationSeconds: 0.60,
        impactOffsets: [0.0, 0.014],
        impactDecay: 0.022,
        bodyHz: 130,
        clickHz: 2800,
        noiseMix: 0.40,
        motorHz: 155,
        motorStartSeconds: 0.07,
        motorDurationSeconds: 0.42,
        motorAmplitude: 0.32
    )

    public static let compactDigital = ShutterSoundProfile(
        style: .compactDigital,
        displayName: "click",
        durationSeconds: 0.08,
        impactOffsets: [0.0],
        impactDecay: 0.018,
        bodyHz: 520,
        clickHz: 4200,
        noiseMix: 0.20
    )

    public static let dialClick = ShutterSoundProfile(
        style: .dialClick,
        displayName: "tick",
        durationSeconds: 0.035,
        impactOffsets: [0.0],
        impactDecay: 0.008,
        bodyHz: 900,
        clickHz: 3800,
        noiseMix: 0.16
    )

    /// 셔터 프로파일(다이얼 클릭 제외) 5종
    public static let shutterProfiles: [ShutterSoundProfile] = [
        clothShutter, metalSLR, mediumFormatLeaf, instantMotor, compactDigital
    ]

    public static func profile(for style: ShutterSoundStyle) -> ShutterSoundProfile {
        switch style {
        case .clothShutter: return clothShutter
        case .metalSLR: return metalSLR
        case .mediumFormatLeaf: return mediumFormatLeaf
        case .instantMotor: return instantMotor
        case .compactDigital: return compactDigital
        case .dialClick: return dialClick
        }
    }

    /// 브랜드 UI 테마별 셔터 사운드 매핑.
    public static func profile(for theme: CameraBrandTheme) -> ShutterSoundProfile {
        switch theme {
        case .leica:
            return clothShutter
        case .canon, .nikon, .fuji, .fujiX100, .contax, .kodak:
            return metalSLR
        case .hasselblad:
            return mediumFormatLeaf
        case .polaroid:
            return instantMotor
        case .retroCCD:
            return compactDigital
        }
    }

    public static func profile(for look: FilmLook) -> ShutterSoundProfile {
        profile(for: look.brandTheme)
    }
}

/// WAV 파일 헤더/샘플 정보
public struct WAVHeaderInfo: Equatable {
    public let audioFormat: Int
    public let channels: Int
    public let sampleRate: Int
    public let byteRate: Int
    public let blockAlign: Int
    public let bitsPerSample: Int
    public let dataByteCount: Int
    public let sampleCount: Int

    public var durationSeconds: Double {
        guard sampleRate > 0 else { return 0 }
        return Double(sampleCount) / Double(sampleRate)
    }
}

/// 외부 음원 없이 메모리에서 16-bit PCM 모노 WAV `Data`를 합성한다.
/// (ShutterSoundEngine이 `AVAudioPlayer(data:)`로 재생한다.)
public enum ShutterSoundSynthesizer {

    public static let sampleRate = 44100
    public static let bitsPerSample = 16
    public static let channelCount = 1
    public static let headerByteCount = 44

    // MARK: WAV Encoding

    /// 16-bit PCM 모노 WAV 컨테이너로 인코딩한다.
    public static func encodeWAV(samples: [Int16], sampleRate: Int = ShutterSoundSynthesizer.sampleRate) -> Data {
        let channels = channelCount
        let bits = bitsPerSample
        let blockAlign = channels * bits / 8
        let byteRate = sampleRate * blockAlign
        let dataSize = samples.count * 2
        var data = Data(capacity: headerByteCount + dataSize)

        func appendASCII(_ text: String) {
            data.append(contentsOf: Array(text.utf8))
        }
        func appendUInt32(_ value: UInt32) {
            var little = value.littleEndian
            withUnsafeBytes(of: &little) { data.append(contentsOf: $0) }
        }
        func appendUInt16(_ value: UInt16) {
            var little = value.littleEndian
            withUnsafeBytes(of: &little) { data.append(contentsOf: $0) }
        }

        appendASCII("RIFF")
        appendUInt32(UInt32(36 + dataSize))
        appendASCII("WAVE")
        appendASCII("fmt ")
        appendUInt32(16)                       // PCM fmt chunk size
        appendUInt16(1)                        // AudioFormat = PCM
        appendUInt16(UInt16(channels))
        appendUInt32(UInt32(sampleRate))
        appendUInt32(UInt32(byteRate))
        appendUInt16(UInt16(blockAlign))
        appendUInt16(UInt16(bits))
        appendASCII("data")
        appendUInt32(UInt32(dataSize))
        for sample in samples {
            appendUInt16(UInt16(bitPattern: sample))
        }
        return data
    }

    /// WAV 헤더를 검사한다. RIFF/WAVE/fmt/data가 아니면 nil.
    public static func inspect(_ data: Data) -> WAVHeaderInfo? {
        guard data.count >= headerByteCount else { return nil }
        let bytes = [UInt8](data.prefix(headerByteCount))
        guard String(bytes: bytes[0..<4], encoding: .ascii) == "RIFF",
              String(bytes: bytes[8..<12], encoding: .ascii) == "WAVE",
              String(bytes: bytes[12..<16], encoding: .ascii) == "fmt ",
              String(bytes: bytes[36..<40], encoding: .ascii) == "data" else {
            return nil
        }
        func uint32(_ offset: Int) -> Int {
            Int(bytes[offset])
                | (Int(bytes[offset + 1]) << 8)
                | (Int(bytes[offset + 2]) << 16)
                | (Int(bytes[offset + 3]) << 24)
        }
        func uint16(_ offset: Int) -> Int {
            Int(bytes[offset]) | (Int(bytes[offset + 1]) << 8)
        }
        let audioFormat = uint16(20)
        let channels = uint16(22)
        let sampleRate = uint32(24)
        let byteRate = uint32(28)
        let blockAlign = uint16(32)
        let bitsPerSample = uint16(34)
        let dataSize = uint32(40)
        guard audioFormat == 1, channels > 0, sampleRate > 0, bitsPerSample == 16, blockAlign == channels * 2 else {
            return nil
        }
        guard data.count >= headerByteCount + dataSize else { return nil }
        let sampleCount = dataSize / 2
        return WAVHeaderInfo(
            audioFormat: audioFormat,
            channels: channels,
            sampleRate: sampleRate,
            byteRate: byteRate,
            blockAlign: blockAlign,
            bitsPerSample: bitsPerSample,
            dataByteCount: dataSize,
            sampleCount: sampleCount
        )
    }

    /// WAV의 Int16 샘플 배열 (테스트/검증용)
    public static func samples(fromWAV data: Data) -> [Int16] {
        guard let info = inspect(data) else { return [] }
        let start = headerByteCount
        var result: [Int16] = []
        result.reserveCapacity(info.sampleCount)
        var index = start
        while index + 1 < start + info.dataByteCount {
            let low = UInt16(data[index])
            let high = UInt16(data[index + 1]) << 8
            result.append(Int16(bitPattern: low | high))
            index += 2
        }
        return result
    }

    public static func peakAmplitude(inWAV data: Data) -> Int {
        samples(fromWAV: data).map { abs(Int($0)) }.max() ?? 0
    }

    public static func rmsAmplitude(inWAV data: Data) -> Double {
        let values = samples(fromWAV: data)
        guard !values.isEmpty else { return 0 }
        let sum = values.reduce(0.0) { $0 + Double($1) * Double($1) }
        return (sum / Double(values.count)).squareRoot()
    }

    // MARK: Synthesis

    /// 프로파일의 기계식 셔터/모터 사운드를 16-bit PCM WAV Data로 합성한다.
    public static func wavData(for profile: ShutterSoundProfile) -> Data {
        encodeWAV(samples: int16Samples(for: profile))
    }

    /// 부동소수 샘플(-1...1)을 합성해 Int16으로 변환한다. (결정적 노이즈 → 같은 프로파일은 항상 같은 결과)
    public static func int16Samples(for profile: ShutterSoundProfile) -> [Int16] {
        let duration = max(0.01, profile.durationSeconds)
        let count = max(1, Int((duration * Double(sampleRate)).rounded()))
        var mix = [Double](repeating: 0, count: count)

        // 1) 기계식 임팩트: 묵직한 바디 성분 + 금속 클릭 + 노이즈 버스트
        for (impactIndex, offset) in profile.impactOffsets.enumerated() {
            let startSample = max(0, Int((offset * Double(sampleRate)).rounded()))
            let amplitudeScale = impactIndex == 0 ? 1.0 : 0.78
            var n = startSample
            while n < count {
                let t = Double(n - startSample) / Double(sampleRate)
                let decay = exp(-t / max(0.004, profile.impactDecay))
                if decay < 0.0005 && t > profile.impactDecay * 4.0 { break }
                let body = sin(2.0 * Double.pi * profile.bodyHz * t)
                let click = sin(2.0 * Double.pi * profile.clickHz * t)
                let clickDecay = exp(-t / max(0.002, profile.impactDecay * 0.35))
                let secondRing = sin(2.0 * Double.pi * profile.clickHz * 1.52 * t) * 0.35 * clickDecay
                let noise = pseudoNoise(n, seed: UInt32(impactIndex + 1) &* 7919) * profile.noiseMix
                    * exp(-t / max(0.003, profile.impactDecay * 0.55))
                let sample = (body * 0.58 * decay + click * 0.42 * clickDecay + secondRing * 0.25 + noise * 0.34) * amplitudeScale
                mix[n] += sample
                n += 1
            }
        }

        // 2) 즉석 필름 배출 모터 (Polaroid SX-70): 저역 험 + 2배음 + 4행정 맥동
        if let motorHz = profile.motorHz,
           let motorStart = profile.motorStartSeconds,
           let motorDuration = profile.motorDurationSeconds,
           motorDuration > 0 {
            let startSample = max(0, Int((motorStart * Double(sampleRate)).rounded()))
            let motorSamples = Int((motorDuration * Double(sampleRate)).rounded())
            let endSample = min(count, startSample + motorSamples)
            if startSample < endSample {
                var n = startSample
                while n < endSample {
                    let t = Double(n - startSample) / Double(sampleRate)
                    let progress = t / motorDuration
                    let attack = min(1.0, t / 0.02)
                    let release = min(1.0, (motorDuration - t) / 0.06)
                    let wobble = 0.68 + 0.32 * sin(2.0 * Double.pi * 28.0 * t)
                    let hum = sin(2.0 * Double.pi * motorHz * t)
                        + 0.42 * sin(2.0 * Double.pi * motorHz * 2.03 * t)
                        + 0.18 * sin(2.0 * Double.pi * motorHz * 3.1 * t)
                    let hiss = pseudoNoise(n, seed: 991) * 0.10
                    mix[n] += (hum * 0.55 + hiss) * wobble * attack * release * profile.motorAmplitude * (1.0 - progress * 0.15)
                    n += 1
                }
            }
        }

        // 3) 페이드 아웃(클릭 방지) + 피크 정규화
        let fadeSamples = min(count / 4, Int(0.006 * Double(sampleRate)))
        if fadeSamples > 0 {
            for i in 0..<fadeSamples {
                let gain = Double(i) / Double(fadeSamples)
                mix[count - 1 - i] *= gain
            }
        }
        let peak = mix.map { abs($0) }.max() ?? 0
        let gain: Double = peak > 0.92 ? 0.92 / peak : 1.0
        var output = [Int16](repeating: 0, count: count)
        for i in 0..<count {
            let value = max(-1.0, min(1.0, mix[i] * gain))
            output[i] = Int16((value * 32767.0).rounded())
        }
        return output
    }

    /// 결정적 의사 난수 (-1...1) — 같은 인덱스/시드면 항상 같은 값을 돌려준다.
    private static func pseudoNoise(_ index: Int, seed: UInt32) -> Double {
        var x = UInt32(truncatingIfNeeded: index) &+ seed &* 2654435761
        x ^= x << 13
        x ^= x >> 17
        x ^= x << 5
        let normalized = Double(x & 0xFFFF) / 32767.5 - 1.0
        return normalized
    }
}
