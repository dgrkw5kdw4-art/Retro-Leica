import SwiftUI
import CoreMotion
import UIKit

// MARK: - Theme

enum RetroTheme {
    static let bodyBlack = Color(hex: 0x0B0B0C)
    static let panel = Color(hex: 0x161618)
    static let deckTop = Color(hex: 0x1D1E21)
    static let deckBottom = Color(hex: 0x101113)
    static let lcdBright = Color(hex: 0xFFF4DC)
    static let lcdAmber = Color(hex: 0xFF8A1E)
    static let lcdDim = Color(hex: 0x8C7B62)
    static let leicaRed = Color(hex: 0xD92B2B)
    static let amber = Color(hex: 0xFF8A1E)
    static let paperWhite = Color(hex: 0xF4F1EA)
    static let textDim = Color(hex: 0x9A9C9F)
}


// MARK: - Brand-Adaptive Palette (FilmLook → CameraBrandTheme 실시간 UI 테마)

/// `CameraBrandTheme`의 색상 값을 SwiftUI `Color`로 풀어낸 팔레트.
/// `ContentView`가 현재 `camera.settings.brandTheme`으로 만들어 Environment로 주입하면
/// 필름 룩/브랜드가 바뀔 때마다 카메라 UI 전체가 실시간으로 바뀐다.
struct RetroPalette: Equatable {
    let theme: CameraBrandTheme
    let bodyBlack: Color
    let panel: Color
    let deckTop: Color
    let deckBottom: Color
    let deckBorder: Color
    let lcdTop: Color
    let lcdBottom: Color
    let lcdBorder: Color
    let lcdBright: Color
    let lcdAmber: Color
    let lcdDim: Color
    let leicaRed: Color
    let amber: Color
    let paperWhite: Color
    let textDim: Color
    let isLightLCD: Bool
    let lcdInk: Color
    let plateTop: Color
    let plateBottom: Color
    let plateText: Color
    let isLightPlate: Bool

    init(theme: CameraBrandTheme) {
        self.theme = theme
        bodyBlack = Color(hex: theme.bodyHex)
        panel = Color(hex: theme.panelHex)
        deckTop = Color(hex: theme.deckTopHex)
        deckBottom = Color(hex: theme.deckBottomHex)
        deckBorder = Color(hex: theme.deckBorderHex)
        lcdTop = Color(hex: theme.lcdTopHex)
        lcdBottom = Color(hex: theme.lcdBottomHex)
        lcdBorder = Color(hex: theme.lcdBorderHex)
        lcdBright = theme.isLightLCDPanel ? Color(hex: theme.textPrimaryHex) : Color(hex: theme.lcdPrimaryHex)
        lcdAmber = Color(hex: theme.lcdAccentHex)
        lcdDim = Color(hex: theme.lcdDimHex)
        leicaRed = Color(hex: theme.pointHex)
        amber = Color(hex: theme.accentHex)
        paperWhite = Color(hex: theme.textPrimaryHex)
        textDim = Color(hex: theme.textDimHex)
        isLightLCD = theme.isLightLCDPanel
        lcdInk = Color(hex: theme.lcdPrimaryHex)
        plateTop = Color(hex: theme.plateTopHex)
        plateBottom = Color(hex: theme.plateBottomHex)
        plateText = Color(hex: theme.plateTextHex)
        isLightPlate = theme.isLightPlate
    }
}

private struct RetroPaletteKey: EnvironmentKey {
    static var defaultValue: RetroPalette { RetroPalette(theme: .leica) }
}

extension EnvironmentValues {
    var retroPalette: RetroPalette {
        get { self[RetroPaletteKey.self] }
        set { self[RetroPaletteKey.self] = newValue }
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: opacity)
    }
}

struct DownTriangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

// MARK: - Horizon Level Monitor

final class HorizonLevelMonitor: ObservableObject {
    @Published var roll: Double = 0
    private let motionManager = CMMotionManager()

    func start() {
        guard motionManager.isDeviceMotionAvailable else { return }
        motionManager.deviceMotionUpdateInterval = 1.0 / 30.0
        motionManager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let motion = motion else { return }
            let gravity = motion.gravity
            self?.roll = atan2(gravity.x, -gravity.y)
        }
    }

    func stop() {
        motionManager.stopDeviceMotionUpdates()
    }
}

// MARK: - Root ContentView (Portrait / Landscape Responsive DSLR Layout)

struct ContentView: View {
    @StateObject private var camera = CameraManager()
    @StateObject private var level = HorizonLevelMonitor()
    @State private var showGallery = false
    @State private var isGuideEnabled = false
    @State private var guideScene: ProGuideScene = .portrait
    @State private var showCheatSheet = false
    @State private var showFilmRoll = false

    var body: some View {
        let palette = RetroPalette(theme: camera.settings.brandTheme)
        GeometryReader { geo in
            let isLandscape = geo.size.width > geo.size.height
            Group {
                if isLandscape {
                    landscapeLayout(size: geo.size)
                } else {
                    portraitLayout(size: geo.size)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .overlay(alignment: .top) {
                if let message = camera.statusMessage {
                    Text(message)
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundColor(palette.bodyBlack)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(palette.amber))
                        .padding(.top, isLandscape ? 8 : 66)
                        .transition(.opacity)
                }
            }
            .onAppear {
                camera.start()
                level.start()
                camera.syncInterfaceOrientation()
            }
            .onChange(of: isLandscape) { _ in
                camera.syncInterfaceOrientation()
            }
            .onDisappear {
                camera.stop()
                level.stop()
            }
        }
        .background(BrandSkinBackground(palette: palette).ignoresSafeArea())
        .preferredColorScheme(.dark)
        .statusBarHidden(true)
        .sheet(isPresented: $showGallery) {
            GalleryImportView(camera: camera)
                .environment(\.retroPalette, palette)
        }
        .sheet(isPresented: $showCheatSheet) {
            ProGuideCheatSheetView()
                .environment(\.retroPalette, palette)
        }
        .sheet(isPresented: $showFilmRoll) {
            FilmRollSheet(camera: camera)
                .environment(\.retroPalette, palette)
        }
        .alert("카메라 권한 필요", isPresented: $camera.permissionDenied) {
            Button("설정으로 이동") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            Button("취소", role: .cancel) {}
        } message: {
            Text("RetroLeicaCam 이 카메라를 사용할 수 있도록 설정에서 권한을 허용해 주세요.")
        }
        .onReceive(NotificationCenter.default.publisher(for: UIDevice.orientationDidChangeNotification)) { _ in
            camera.syncInterfaceOrientation()
        }
        .environment(\.retroPalette, palette)
    }

    // 세로: 상단 LCD 바 → 광학 뷰파인더 → 하단 물리 다이얼 컨트롤 데크
    private func portraitLayout(size: CGSize) -> some View {
        let lcdHeight: CGFloat = 78
        let deckHeight: CGFloat = 392
        let viewfinderHeight = max(170, size.height - lcdHeight - deckHeight - 24)
        return VStack(spacing: 6) {
            DslrTopLCDBarView(camera: camera, isGuideEnabled: $isGuideEnabled, showCheatSheet: $showCheatSheet)
                .frame(height: lcdHeight)
            ViewfinderContainer(
                camera: camera,
                level: level,
                isLandscape: false,
                isGuideEnabled: isGuideEnabled,
                guideScene: $guideScene
            )
            .frame(height: viewfinderHeight)
            ControlDeckView(camera: camera, showGallery: $showGallery, showFilmRoll: $showFilmRoll, isLandscape: false)
                .frame(height: deckHeight)
        }
        .padding(.horizontal, 8)
        .padding(.top, 2)
        .padding(.bottom, 4)
    }

    // 가로: 좌측(상단 LCD + 뷰파인더) / 우측 세로 컨트롤 데크 (실제 카메라를 가로로 쥔 느낌)
    private func landscapeLayout(size: CGSize) -> some View {
        let deckWidth: CGFloat = 252
        let lcdHeight: CGFloat = 68
        let leftWidth = max(200, size.width - deckWidth - 24)
        let viewfinderHeight = max(140, size.height - lcdHeight - 14)
        return HStack(spacing: 8) {
            VStack(spacing: 6) {
                DslrTopLCDBarView(camera: camera, isGuideEnabled: $isGuideEnabled, showCheatSheet: $showCheatSheet)
                    .frame(height: lcdHeight)
                ViewfinderContainer(
                    camera: camera,
                    level: level,
                    isLandscape: true,
                    isGuideEnabled: isGuideEnabled,
                    guideScene: $guideScene
                )
                .frame(height: viewfinderHeight)
            }
            .frame(width: leftWidth)
            ControlDeckView(camera: camera, showGallery: $showGallery, showFilmRoll: $showFilmRoll, isLandscape: true)
                .frame(width: deckWidth)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
    }
}

// MARK: - Top DSLR Info LCD Bar

struct DslrTopLCDBarView: View {
    @Environment(\.retroPalette) private var palette
    @ObservedObject var camera: CameraManager
    @Binding var isGuideEnabled: Bool
    @Binding var showCheatSheet: Bool

    var body: some View {
        let settings = camera.settings
        let readout = FakeExposureMeter.readout(
            for: settings,
            liveExposure: camera.liveExposure,
            physicalApertureSupported: camera.physicalApertureSupported
        )
        let accent = settings.bodyMode == .leica ? palette.leicaRed : palette.amber

        HStack(spacing: 6) {
            // 브랜드 엠블럼 + 모델 배지 (LEICA M6 · CANON AE-1 · NIKON FM2 …)
            VStack(spacing: 2) {
                BrandEmblemView(palette: palette, size: 30)
                Text(palette.theme.modelBadge)
                    .font(.system(size: 8, weight: .black, design: .monospaced))
                    .foregroundColor(palette.plateText)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
                Text(palette.theme.plateSubtitle)
                    .font(.system(size: 5.5, weight: .bold, design: .monospaced))
                    .tracking(0.4)
                    .foregroundColor(palette.plateText.opacity(0.72))
                    .lineLimit(1)
            }
            .frame(width: 70)

            VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 7) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(accent)
                        .frame(width: 7, height: 7)
                    Text(palette.theme.brandName)
                        .font(.system(size: 11.5, weight: .heavy, design: .monospaced))
                        .foregroundColor(palette.lcdInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                }
                Text(readout.filterText + (settings.bodyMode == .leica ? " · \(readout.focalText)" : ""))
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .foregroundColor(palette.lcdAmber)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Spacer(minLength: 2)
                if settings.exposureMode == .manual {
                    Text("M")
                        .font(.system(size: 9, weight: .black, design: .monospaced))
                        .foregroundColor(palette.bodyBlack)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 1)
                        .background(RoundedRectangle(cornerRadius: 2).fill(palette.lcdAmber))
                }
                Text(settings.photoResolution.shortTitle)
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .foregroundColor(palette.lcdDim)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(readout.evText)
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundColor(abs(settings.exposureEV) > 0.001 ? palette.lcdAmber : palette.lcdDim)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                HStack(spacing: 5) {
                    lcdStatusIcon(
                        systemName: settings.timer == .off ? "timer" : "timer.circle.fill",
                        text: settings.timer == .off ? nil : settings.timer.lcdText,
                        active: settings.timer != .off,
                        accent: palette.lcdAmber
                    )
                    lcdStatusIcon(
                        systemName: settings.flashMode.symbolName,
                        text: settings.flashMode == .auto ? "A" : nil,
                        active: settings.flashMode != .off,
                        accent: palette.lcdAmber
                    )
                    // 지속광 라이트(토치) 상태 표시 — 전면 카메라에서는 항상 OFF로 표시된다.
                    Image(systemName: settings.isTorchActive ? "flashlight.on.fill" : "flashlight.off.fill")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(settings.isTorchActive ? palette.lcdAmber : palette.lcdDim)
                        .accessibilityLabel(settings.isTorchActive ? "라이트 켜짐" : "라이트 꺼짐")
                    Image(systemName: settings.overlayStampEnabled ? "captions.bubble.fill" : "captions.bubble")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(settings.overlayStampEnabled ? palette.lcdAmber : palette.lcdDim)
                }
            }

            HStack(spacing: 8) {
                HStack(spacing: 8) {
                    Text(readout.shutterText)
                    Text(readout.apertureText)
                    Text(readout.isoText)
                }
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundColor(palette.lcdInk)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

                Spacer(minLength: 2)

                Text("▭ \(readout.ratioText)")
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .foregroundColor(palette.lcdAmber)

                if settings.bodyMode == .leica {
                    HStack(spacing: 4) {
                        ForEach(LeicaFocalLength.allCases) { focal in
                            Text("\(focal.rawValue)")
                                .font(.system(size: 9.5, weight: settings.focalLength == focal ? .heavy : .medium, design: .monospaced))
                                .foregroundColor(settings.focalLength == focal ? palette.bodyBlack : palette.lcdDim)
                                .padding(.horizontal, 4)
                                .padding(.vertical, 1.5)
                                .background(
                                    RoundedRectangle(cornerRadius: 2)
                                        .fill(settings.focalLength == focal ? palette.lcdAmber : Color.clear)
                                )
                        }
                    }
                } else if settings.bodyMode == .ccd {
                    Text(settings.ccdDateStampEnabled ? "DATE \(DateStampFormatter.yearBadgeTitle(for: Date(), calendar: DateStampFormatter.defaultCalendar()))" : "DATE OFF")
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .foregroundColor(settings.ccdDateStampEnabled ? palette.lcdAmber : palette.lcdDim)
                } else {
                    HStack(spacing: 4) {
                        if palette.theme.usesEmeraldFilmWindow {
                            RoundedRectangle(cornerRadius: 1.5)
                                .fill(palette.amber)
                                .frame(width: 18, height: 9)
                                .overlay(RoundedRectangle(cornerRadius: 1.5).stroke(Color.white.opacity(0.5), lineWidth: 0.6))
                        }
                        Text(palette.theme.shortBadge)
                            .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
                            .foregroundColor(palette.lcdAmber)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                }

                // 초보자 프로 가이드(GUIDE) + 치트시트(?) 버튼
                HStack(spacing: 4) {
                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) { isGuideEnabled.toggle() }
                    } label: {
                        Text("GUIDE")
                            .font(.system(size: 8.5, weight: .black, design: .monospaced))
                            .tracking(0.3)
                            .foregroundColor(isGuideEnabled ? palette.bodyBlack : palette.paperWhite)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 3)
                            .background(
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(isGuideEnabled ? palette.amber : Color(hex: 0x2A2B2E))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 3)
                                    .stroke(palette.amber.opacity(isGuideEnabled ? 0.0 : 0.6), lineWidth: 0.8)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("초보자 촬영 가이드")

                    Button {
                        showCheatSheet = true
                    } label: {
                        Text("?")
                            .font(.system(size: 10, weight: .black, design: .monospaced))
                            .foregroundColor(palette.paperWhite)
                            .frame(width: 18, height: 18)
                            .background(RoundedRectangle(cornerRadius: 3).fill(Color(hex: 0x2A2B2E)))
                            .overlay(
                                RoundedRectangle(cornerRadius: 3)
                                    .stroke(palette.amber.opacity(0.6), lineWidth: 0.8)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("초보자 치트시트")
                }
            }
                // EV 노출계 눈금 바 (-2 .. 0 .. +2)
                EVScaleBarView(ev: settings.exposureEV)
                    .frame(height: 17)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 4)
                    .fill(
                        LinearGradient(
                            colors: [palette.lcdTop, palette.lcdBottom],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 4)
                    .stroke(palette.lcdBorder, lineWidth: 1.2)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 3)
                    .stroke(palette.lcdAmber.opacity(0.14), lineWidth: 0.6)
                    .padding(2.5)
            )
            .overlay(alignment: .top) {
                if palette.theme.usesYellowStripe {
                    VStack(spacing: 1.5) {
                        Rectangle().fill(palette.amber).frame(height: 2.5)
                        Rectangle().fill(palette.amber.opacity(0.55)).frame(height: 1.2)
                    }
                    .padding(.horizontal, 6)
                    .padding(.top, 2)
                    .allowsHitTesting(false)
                }
            }
        }
        .padding(.horizontal, 5)
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(
                    LinearGradient(
                        colors: [palette.plateTop, palette.plateBottom],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(palette.deckBorder, lineWidth: 1)
        )
        .overlay(alignment: .top) {
            BrandStripeStripView(stripe: palette.theme.stripeStyle, height: palette.theme.stripeStyle == .polaroidRainbow ? 10 : 3)
                .clipShape(RoundedRectangle(cornerRadius: 2))
                .padding(.horizontal, 10)
                .padding(.top, 1)
                .allowsHitTesting(false)
        }
    }

    @ViewBuilder
    private func lcdStatusIcon(systemName: String, text: String?, active: Bool, accent: Color) -> some View {
        HStack(spacing: 2) {
            Image(systemName: systemName)
                .font(.system(size: 10, weight: .semibold))
            if let text = text {
                Text(text)
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
            }
        }
        .foregroundColor(active ? accent : palette.lcdDim)
    }
}

// MARK: - Optical Viewfinder

struct ViewfinderContainer: View {
    @Environment(\.retroPalette) private var palette
    @ObservedObject var camera: CameraManager
    @ObservedObject var level: HorizonLevelMonitor
    let isLandscape: Bool
    let isGuideEnabled: Bool
    @Binding var guideScene: ProGuideScene

    var body: some View {
        let settings = camera.settings
        let ratio = CGFloat(settings.aspectRatio.displayAspect(isLandscape: isLandscape))
        GeometryReader { geo in
            let container = geo.size
            let fitted = Self.fittedSize(container: container, ratio: ratio)
            ZStack {
                RoundedRectangle(cornerRadius: 4).fill(Color.black)

                ZStack {
                    if let image = camera.previewImage {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(width: fitted.width, height: fitted.height)
                            .clipped()
                    } else {
                        placeholderView(size: fitted)
                    }

                    GeometryReader { vg in
                        let size = vg.size
                        ZStack {
                            if settings.leicaGridEnabled {
                                RuleOfThirdsOverlay()
                            }
                            if isGuideEnabled {
                                ProGuideCompositionOverlay(scene: guideScene)
                            }
                            if settings.bodyMode == .leica && settings.leicaFrameLinesEnabled {
                                FrameLineOverlayView(focalLength: settings.focalLength)
                            }
                            if palette.theme.finderGuide != .hasselbladWaistLevel {
                                BrandFinderGuideView(settings: settings)
                            }
                            if settings.leicaHorizonEnabled {
                                VStack {
                                    Spacer()
                                    ElectronicLevelBarView(
                                        roll: level.roll,
                                        isLandscape: isLandscape,
                                        isActive: true
                                    )
                                    .padding(.bottom, levelBottomPadding(size: size, settings: settings))
                                }
                            }
                            AFPointReticleView()
                            if let point = camera.focusPoint {
                                TapFocusBoxView(point: point, size: size)
                            }
                            if !isGuideEnabled {
                                VStack {
                                    HStack {
                                        modeChip(settings: settings)
                                        Spacer()
                                    }
                                    Spacer()
                                }
                                .padding(9)
                            }
                            if isGuideEnabled {
                                VStack(spacing: 4) {
                                    ProGuideSceneChipsView(selected: $guideScene)
                                    ProGuideCoachBanner(camera: camera, scene: guideScene, isLandscape: isLandscape)
                                    Spacer(minLength: 0)
                                }
                                .padding(6)
                            }
                            if settings.bodyMode == .leica && settings.leicaWatermarkEnabled {
                                LeicaFooterPreviewView(settings: settings, size: size)
                            }
                            if settings.bodyMode == .ccd && settings.ccdDateStampEnabled {
                                DateStampPreviewView(settings: settings, size: size)
                            }
                            if settings.bodyMode == .polaroid && settings.polaroidFrameEnabled {
                                PolaroidFooterPreviewView(settings: settings, size: size)
                            }
                            if palette.theme.usesWaistLevelSquareFinder {
                                WaistLevelFinderOverlayView()
                            }
                            // 실시간 노출 히스토그램 (32빈 · 토글 가능)
                            if settings.histogramEnabled {
                                VStack {
                                    HStack {
                                        Spacer()
                                        HistogramMiniView(histogram: camera.histogram)
                                    }
                                    Spacer()
                                }
                                .padding(8)
                                .padding(.top, isGuideEnabled ? 46 : 0)
                                .allowsHitTesting(false)
                            }
                            if let remaining = camera.countdownRemaining {
                                CountdownOverlayView(remaining: remaining)
                            }
                            if camera.isProcessing {
                                VStack {
                                    Spacer()
                                    HStack(spacing: 6) {
                                        ProgressView()
                                            .tint(palette.amber)
                                            .scaleEffect(0.75)
                                        Text("PROCESSING")
                                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                                            .tracking(1.0)
                                            .foregroundColor(palette.lcdBright)
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(RoundedRectangle(cornerRadius: 4).fill(Color.black.opacity(0.6)))
                                    .padding(.bottom, 12)
                                }
                                .allowsHitTesting(false)
                            }
                        }
                    }

                    // 탭 투 포커스
                    Color.clear
                        .contentShape(Rectangle())
                        .gesture(
                            SpatialTapGesture()
                                .onEnded { value in
                                    let x = Double(value.location.x / max(1, fitted.width))
                                    let y = Double(value.location.y / max(1, fitted.height))
                                    camera.tapToFocus(atNormalized: CGPoint(x: min(1, max(0, x)), y: min(1, max(0, y))))
                                }
                        )
                }
                .frame(width: fitted.width, height: fitted.height)
                .clipped()
                .clipShape(RoundedRectangle(cornerRadius: 3))
                .overlay(
                    RoundedRectangle(cornerRadius: 3)
                        .stroke(Color(hex: 0x2B2C30), lineWidth: 1.5)
                )
                .position(x: container.width / 2, y: container.height / 2)

                // 멀티 렌즈 광학 줌 전환 (0.5x · 1x · 2x · 4x · 8x) — 탭 투 포커스 레이어 위에 놓아 탭이 버튼에 전달되게 한다.
                VStack {
                    Spacer()
                    ZoomSelectorView(
                        selected: Binding(
                            get: { camera.settings.zoomLevel },
                            set: { camera.settings.zoomLevel = $0 }
                        ),
                        available: camera.availableZoomLevels
                    )
                    .padding(.bottom, zoomBarBottomPadding(size: fitted, settings: settings))
                }
                .frame(width: fitted.width, height: fitted.height)
                .position(x: container.width / 2, y: container.height / 2)

                // PHOTO ↔ VIDEO 캡처 모드 토글 · REC 타이머 · 90s 캠코더 오버레이
                VStack(spacing: 4) {
                    CaptureModeToggleView(
                        mode: Binding(
                            get: { camera.settings.captureMode },
                            set: { newMode in
                                guard !camera.isRecording else { return }
                                camera.settings.captureMode = newMode
                            }
                        ),
                        isRecording: camera.isRecording
                    )
                    .padding(.top, 6)
                    if camera.isRecording {
                        HStack(spacing: 5) {
                            Circle()
                                .fill(Color(hex: 0xFF3B30))
                                .frame(width: 7, height: 7)
                            Text(CamcorderTimecode.recLabel(seconds: camera.recordingElapsed))
                                .font(.system(size: 11, weight: .heavy, design: .monospaced))
                                .foregroundColor(Color(hex: 0xFFD9D2))
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(RoundedRectangle(cornerRadius: 4).fill(Color.black.opacity(0.65)))
                    }
                    Spacer()
                    if settings.captureMode == .video && settings.camcorderOverlayEnabled {
                        HStack {
                            CamcorderClockOverlayView()
                            Spacer()
                        }
                        .padding(.horizontal, 8)
                        .padding(.bottom, zoomBarBottomPadding(size: fitted, settings: settings) + 36)
                    }
                }
                .frame(width: fitted.width, height: fitted.height)
                .position(x: container.width / 2, y: container.height / 2)
            }
        }
        .background(Color(hex: 0x070708))
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(Color(hex: 0x25262A), lineWidth: 1)
        )
    }

    static func fittedSize(container: CGSize, ratio: CGFloat) -> CGSize {
        guard container.width > 1, container.height > 1, ratio > 0 else {
            return CGSize(width: 1, height: 1)
        }
        if container.width / container.height > ratio {
            let h = container.height
            return CGSize(width: h * ratio, height: h)
        } else {
            let w = container.width
            return CGSize(width: w, height: w / ratio)
        }
    }

    private func levelBottomPadding(size: CGSize, settings: RetroSettings) -> CGFloat {
        if settings.bodyMode == .leica && settings.leicaWatermarkEnabled {
            let base = max(28, size.width * 0.115)
            let extra = settings.stampLine(for: Date()).isEmpty ? 0 : max(14, base * 0.24)
            return base + extra + 8
        }
        if settings.bodyMode == .polaroid && settings.polaroidFrameEnabled {
            let base = max(30, size.width * 0.16)
            let extra = settings.stampLine(for: Date()).isEmpty ? 0 : max(12, base * 0.28)
            return base + extra + 8
        }
        return size.height * 0.115
    }

    private func zoomBarBottomPadding(size: CGSize, settings: RetroSettings) -> CGFloat {
        if settings.bodyMode == .leica && settings.leicaWatermarkEnabled {
            let base = max(28, size.width * 0.115)
            let extra = settings.stampLine(for: Date()).isEmpty ? 0 : max(14, base * 0.24)
            return base + extra + 6
        }
        if settings.bodyMode == .polaroid && settings.polaroidFrameEnabled {
            let base = max(34, size.width * 0.16)
            let extra = settings.stampLine(for: Date()).isEmpty ? 0 : max(12, base * 0.28)
            return base + extra + 6
        }
        return max(34, size.height * 0.10)
    }

    @ViewBuilder
    private func placeholderView(size: CGSize) -> some View {
        ZStack {
            Color(hex: 0x0B0C0E)
            VStack(spacing: 6) {
                Image(systemName: camera.permissionDenied ? "camera.fill" : "camera.aperture")
                    .font(.system(size: 24, weight: .light))
                    .foregroundColor(palette.amber.opacity(0.7))
                Text(camera.permissionDenied ? "카메라 권한이 필요합니다" : (camera.cameraUnavailable ? "카메라를 찾을 수 없습니다" : "VIEWFINDER READY…"))
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .tracking(1.5)
                    .foregroundColor(palette.textDim)
            }
        }
        .frame(width: size.width, height: size.height)
    }

    private func modeChip(settings: RetroSettings) -> some View {
        HStack(spacing: 5) {
            Circle()
                .fill(settings.bodyMode == .leica ? palette.leicaRed : palette.amber)
                .frame(width: 5, height: 5)
            Text("\(palette.theme.shortBadge) · \(settings.activePresetTitle)" + (settings.bodyMode == .leica ? " \(settings.zoomLevel.focalLabel)" : ""))
                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                .tracking(0.4)
                .foregroundColor(palette.lcdBright.opacity(0.92))
                .lineLimit(1)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 4)
        .background(RoundedRectangle(cornerRadius: 3).fill(Color.black.opacity(0.45)))
        .allowsHitTesting(false)
    }
}

// MARK: - Viewfinder Overlays

struct FrameLineOverlayView: View {
    @Environment(\.retroPalette) private var palette
    let focalLength: LeicaFocalLength

    var body: some View {
        GeometryReader { geo in
            let inset = CGFloat(focalLength.frameLineInsetFraction) * min(geo.size.width, geo.size.height)
            let rect = CGRect(
                x: inset,
                y: inset,
                width: max(10, geo.size.width - inset * 2),
                height: max(10, geo.size.height - inset * 2)
            )
            ZStack {
                Path { path in
                    path.addRect(rect)
                }
                .stroke(Color.white.opacity(0.36), lineWidth: 0.8)

                Path { path in
                    let arm = min(rect.width, rect.height) * 0.11
                    path.move(to: CGPoint(x: rect.minX, y: rect.minY + arm))
                    path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
                    path.addLine(to: CGPoint(x: rect.minX + arm, y: rect.minY))

                    path.move(to: CGPoint(x: rect.maxX - arm, y: rect.minY))
                    path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
                    path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + arm))

                    path.move(to: CGPoint(x: rect.maxX, y: rect.maxY - arm))
                    path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
                    path.addLine(to: CGPoint(x: rect.maxX - arm, y: rect.maxY))

                    path.move(to: CGPoint(x: rect.minX + arm, y: rect.maxY))
                    path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
                    path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - arm))
                }
                .stroke(Color.white.opacity(0.94), style: StrokeStyle(lineWidth: 1.6, lineCap: .square, lineJoin: .miter))
                .shadow(color: .black.opacity(0.45), radius: 1, x: 0, y: 0.5)

                Text(focalLength.label)
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.9))
                    .position(x: rect.minX + 18, y: rect.maxY - 10)
            }
        }
        .allowsHitTesting(false)
    }
}

struct RuleOfThirdsOverlay: View {
    @Environment(\.retroPalette) private var palette
    var body: some View {
        GeometryReader { geo in
            Path { path in
                let w = geo.size.width
                let h = geo.size.height
                for index in 1...2 {
                    let x = w * CGFloat(index) / 3.0
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x, y: h))
                    let y = h * CGFloat(index) / 3.0
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: w, y: y))
                }
            }
            .stroke(Color.white.opacity(0.32), lineWidth: 0.7)
        }
        .allowsHitTesting(false)
    }
}

/// 중앙 AF 측거점: 코너 브래킷 `[ + ]` + 십자선
struct AFPointReticleView: View {
    @Environment(\.retroPalette) private var palette
    var body: some View {
        GeometryReader { geo in
            let cx = geo.size.width / 2
            let cy = geo.size.height / 2
            let box: CGFloat = 34
            let arm: CGFloat = 9
            ZStack {
                Path { path in
                    let minX = cx - box / 2
                    let maxX = cx + box / 2
                    let minY = cy - box / 2
                    let maxY = cy + box / 2

                    path.move(to: CGPoint(x: minX, y: minY + arm))
                    path.addLine(to: CGPoint(x: minX, y: minY))
                    path.addLine(to: CGPoint(x: minX + arm, y: minY))

                    path.move(to: CGPoint(x: maxX - arm, y: minY))
                    path.addLine(to: CGPoint(x: maxX, y: minY))
                    path.addLine(to: CGPoint(x: maxX, y: minY + arm))

                    path.move(to: CGPoint(x: maxX, y: maxY - arm))
                    path.addLine(to: CGPoint(x: maxX, y: maxY))
                    path.addLine(to: CGPoint(x: maxX - arm, y: maxY))

                    path.move(to: CGPoint(x: minX + arm, y: maxY))
                    path.addLine(to: CGPoint(x: minX, y: maxY))
                    path.addLine(to: CGPoint(x: minX, y: maxY - arm))

                    path.move(to: CGPoint(x: cx - 4, y: cy))
                    path.addLine(to: CGPoint(x: cx + 4, y: cy))
                    path.move(to: CGPoint(x: cx, y: cy - 4))
                    path.addLine(to: CGPoint(x: cx, y: cy + 4))
                }
                .stroke(Color.white.opacity(0.9), style: StrokeStyle(lineWidth: 1.2, lineCap: .square))
                .shadow(color: .black.opacity(0.5), radius: 1, x: 0, y: 0.5)
            }
        }
        .allowsHitTesting(false)
    }
}

struct TapFocusBoxView: View {
    @Environment(\.retroPalette) private var palette
    let point: CGPoint
    let size: CGSize
    @State private var expanded = true

    var body: some View {
        let boxSize: CGFloat = 56
        let x = point.x * size.width
        let y = point.y * size.height
        let clampedX = min(max(x, boxSize / 2), max(boxSize / 2, size.width - boxSize / 2))
        let clampedY = min(max(y, boxSize / 2), max(boxSize / 2, size.height - boxSize / 2))
        ZStack {
            RoundedRectangle(cornerRadius: 2)
                .stroke(palette.amber, lineWidth: 1.6)
                .frame(width: expanded ? boxSize * 1.25 : boxSize, height: expanded ? boxSize * 1.25 : boxSize)
                .opacity(expanded ? 0.55 : 1.0)
                .shadow(color: palette.amber.opacity(0.75), radius: 2)
        }
        .position(x: clampedX, y: clampedY)
        .onAppear {
            withAnimation(.easeOut(duration: 0.22)) {
                expanded = false
            }
        }
        .allowsHitTesting(false)
    }
}

struct ElectronicLevelBarView: View {
    @Environment(\.retroPalette) private var palette
    let roll: Double
    let isLandscape: Bool
    var isActive: Bool = true

    var body: some View {
        let degrees = LevelMath.tiltDegrees(rawRollRadians: roll, isLandscape: isLandscape)
        let level = LevelMath.isLevel(tiltDegrees: degrees)
        let indicatorColor = level ? Color(hex: 0x8FE38F) : palette.amber
        let fraction = CGFloat(LevelMath.normalizedIndicator(tiltDegrees: degrees))
        GeometryReader { geo in
            let w = geo.size.width
            ZStack {
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(Color.black.opacity(0.4))
                    .frame(width: w, height: 4)
                HStack(spacing: w * 0.085) {
                    ForEach(0..<5, id: \.self) { index in
                        Rectangle()
                            .fill(Color.white.opacity(index == 2 ? 0.9 : 0.4))
                            .frame(width: 1, height: index == 2 ? 12 : 7)
                    }
                }
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(indicatorColor)
                    .frame(width: 22, height: 3.5)
                    .offset(x: fraction * w * 0.5)
                    .shadow(color: indicatorColor.opacity(0.8), radius: 2)
            }
        }
        .frame(width: 144, height: 16)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(RoundedRectangle(cornerRadius: 4).fill(Color.black.opacity(0.42)))
        .opacity(isActive ? 1 : 0)
        .allowsHitTesting(false)
    }
}

/// 라이카 하단 화이트 워터마크 프레임의 실시간 미리보기 (저장본과 같은 비율/문구)
struct LeicaFooterPreviewView: View {
    @Environment(\.retroPalette) private var palette
    let settings: RetroSettings
    let size: CGSize

    var body: some View {
        let metadata = settings.leicaMetadata(for: Date())
        let stampLine = metadata.stampLine
        let baseFooter = max(28, size.width * 0.115)
        let footerHeight = baseFooter + (stampLine.isEmpty ? 0 : max(14, baseFooter * 0.24))
        VStack {
            Spacer()
            HStack(spacing: size.width * 0.012) {
                Circle()
                    .fill(palette.leicaRed)
                    .frame(width: size.width * 0.023, height: size.width * 0.023)
                VStack(alignment: .leading, spacing: 0) {
                    Text(metadata.signature)
                        .font(.system(size: max(7, size.width * 0.0275), weight: .semibold))
                        .foregroundColor(Color(hex: 0x17181A))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Text(metadata.secondaryLine)
                        .font(.system(size: max(5, size.width * 0.0165), weight: .medium))
                        .foregroundColor(Color(hex: 0x55575C))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    if !stampLine.isEmpty {
                        Text(stampLine)
                            .font(.system(size: max(5, size.width * 0.0175), weight: .semibold, design: .monospaced))
                            .foregroundColor(Color(hex: 0x55575C))
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                    }
                }
                Spacer(minLength: 4)
                VStack(alignment: .trailing, spacing: 0) {
                    Text(metadata.dateText)
                        .font(.system(size: max(6, size.width * 0.0235), weight: .semibold, design: .monospaced))
                        .foregroundColor(Color(hex: 0x17181A))
                        .lineLimit(1)
                    Text(metadata.rightBottomText)
                        .font(.system(size: max(5, size.width * 0.0155), weight: .medium, design: .monospaced))
                        .foregroundColor(Color(hex: 0x55575C))
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, size.width * 0.042)
            .frame(width: size.width, height: footerHeight, alignment: .center)
            .background(Color(hex: 0xF4F1EA))
        }
        .allowsHitTesting(false)
    }
}

/// CCD 주황/레드 LED 도트 날짜 스탬프의 실시간 미리보기
struct DateStampPreviewView: View {
    @Environment(\.retroPalette) private var palette
    let settings: RetroSettings
    let size: CGSize

    var body: some View {
        let now = Date()
        let text = settings.ccdDateStampText(for: now)
        let extra = settings.stampLine(for: now)
        VStack(alignment: .trailing, spacing: 2) {
            Spacer()
            if !extra.isEmpty {
                Text(extra)
                    .font(.system(size: max(6, size.width * 0.026), weight: .heavy, design: .monospaced))
                    .foregroundColor(Color(hex: 0xFFC66B))
                    .shadow(color: Color.black.opacity(0.8), radius: 2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.trailing, size.width * 0.035)
            }
            HStack {
                Spacer()
                Text(text)
                    .font(.system(size: max(10, size.width * 0.052), weight: .heavy, design: .monospaced))
                    .foregroundColor(palette.amber)
                    .shadow(color: Color(hex: 0xFF3A1E).opacity(0.9), radius: 3)
                    .shadow(color: palette.amber.opacity(0.6), radius: 1)
                    .padding(.trailing, size.width * 0.035)
                    .padding(.bottom, size.height * 0.035)
            }
        }
        .allowsHitTesting(false)
    }
}

struct CountdownOverlayView: View {
    @Environment(\.retroPalette) private var palette
    let remaining: Int

    var body: some View {
        ZStack {
            Color.black.opacity(0.24)
            VStack(spacing: 4) {
                Text("\(remaining)")
                    .font(.system(size: 62, weight: .black, design: .monospaced))
                    .foregroundColor(palette.amber)
                    .shadow(color: palette.amber.opacity(0.75), radius: 8)
                Text("TAP SHUTTER TO CANCEL")
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .tracking(1.0)
                    .foregroundColor(palette.lcdBright.opacity(0.85))
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Brand / Mode Specific Viewfinder & Theme Overlays

/// 폴라로이드 SX-70 즉석 화이트 하단 여백 실시간 미리보기
struct PolaroidFooterPreviewView: View {
    @Environment(\.retroPalette) private var palette
    let settings: RetroSettings
    let size: CGSize

    var body: some View {
        let side = max(4, size.width * 0.065)
        let now = Date()
        let stampLine = settings.stampLine(for: now)
        let baseHeight = max(28, size.width * 0.16)
        let height = baseHeight + (stampLine.isEmpty ? 0 : max(12, baseHeight * 0.28))
        VStack(alignment: .leading, spacing: 1) {
            Spacer(minLength: 0)
            HStack {
                Text("POLAROID SX-70")
                    .font(.system(size: max(6, size.width * 0.026), weight: .semibold))
                    .foregroundColor(Color(hex: 0x2B2620))
                Spacer()
                Text(DateStampFormatter.leicaDateText(for: now, calendar: DateStampFormatter.defaultCalendar()))
                    .font(.system(size: max(5, size.width * 0.020), weight: .medium, design: .monospaced))
                    .foregroundColor(Color(hex: 0x6E665C))
            }
            if !stampLine.isEmpty {
                Text(stampLine)
                    .font(.system(size: max(5, size.width * 0.017), weight: .semibold, design: .monospaced))
                    .foregroundColor(Color(hex: 0x6E665C))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, max(8, size.width * 0.05))
        .padding(.top, max(4, size.width * 0.02))
        .padding(.bottom, max(3, side * 0.5))
        .frame(width: size.width, height: height)
        .background(Color(hex: 0xF7F4EA))
        .allowsHitTesting(false)
    }
}

/// 하셀블라드 500C/M 6×6 중형 웨스트레벨 파인더 가이드 (1:1 정사각형 · 크로스헤어 · 배지)
struct WaistLevelFinderOverlayView: View {
    @Environment(\.retroPalette) private var palette

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height) * 0.80
            let rect = CGRect(
                x: (geo.size.width - side) / 2,
                y: (geo.size.height - side) / 2,
                width: side,
                height: side
            )
            ZStack {
                Path { path in
                    path.addRect(rect)
                    let third = side / 3
                    for index in 1...2 {
                        let x = rect.minX + third * CGFloat(index)
                        path.move(to: CGPoint(x: x, y: rect.minY))
                        path.addLine(to: CGPoint(x: x, y: rect.maxY))
                        let y = rect.minY + third * CGFloat(index)
                        path.move(to: CGPoint(x: rect.minX, y: y))
                        path.addLine(to: CGPoint(x: rect.maxX, y: y))
                    }
                    path.move(to: CGPoint(x: rect.midX, y: rect.midY - 14))
                    path.addLine(to: CGPoint(x: rect.midX, y: rect.midY + 14))
                    path.move(to: CGPoint(x: rect.midX - 14, y: rect.midY))
                    path.addLine(to: CGPoint(x: rect.midX + 14, y: rect.midY))
                }
                .stroke(Color.white.opacity(0.55), style: StrokeStyle(lineWidth: 1.1, dash: [6, 4]))

                VStack(spacing: 1) {
                    Text("HASSELBLAD 500C/M")
                        .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
                        .tracking(0.6)
                    Text("6×6 · WAIST-LEVEL FINDER")
                        .font(.system(size: 7, weight: .bold, design: .monospaced))
                        .tracking(0.5)
                }
                .foregroundColor(palette.amber)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(RoundedRectangle(cornerRadius: 4).fill(Color.black.opacity(0.62)))
                .overlay(RoundedRectangle(cornerRadius: 4).stroke(palette.amber.opacity(0.65), lineWidth: 0.8))
                .position(x: rect.midX, y: rect.minY + 14)
            }
        }
        .allowsHitTesting(false)
    }
}

/// 뷰파인더 상단 PHOTO ↔ VIDEO 캡처 모드 토글
struct CaptureModeToggleView: View {
    @Environment(\.retroPalette) private var palette
    @Binding var mode: CaptureMode
    let isRecording: Bool

    var body: some View {
        HStack(spacing: 2) {
            ForEach(CaptureMode.allCases) { item in
                Button {
                    guard !isRecording else { return }
                    mode = item
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: item.symbolName)
                            .font(.system(size: 8, weight: .bold))
                        Text(item.displayTitle)
                            .font(.system(size: 8.5, weight: .heavy, design: .monospaced))
                            .tracking(0.5)
                    }
                    .foregroundColor(
                        mode == item
                            ? (item == .video ? Color.white : palette.bodyBlack)
                            : palette.lcdBright.opacity(0.9)
                    )
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(mode == item ? (item == .video ? Color(hex: 0xFF3B30) : palette.amber) : Color.black.opacity(0.5))
                    )
                }
                .buttonStyle(.plain)
                .disabled(isRecording)
                .accessibilityLabel("\(item.koreanTitle) 모드 \(item.displayTitle)")
            }
        }
        .padding(2)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.black.opacity(0.55)))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(palette.amber.opacity(0.35), lineWidth: 0.7))
        .opacity(isRecording ? 0.55 : 1.0)
    }
}

/// VIDEO 모드에서 미리 보여 주는 90s 캠코더 시각/날짜 오버레이
struct CamcorderClockOverlayView: View {
    var body: some View {
        TimelineView(.periodic(from: Date(), by: 1.0)) { context in
            VStack(alignment: .leading, spacing: 0) {
                ForEach(CamcorderOverlayFormatter.overlayLines(for: context.date), id: \.self) { line in
                    Text(line)
                        .font(.system(size: 9, weight: .heavy, design: .monospaced))
                        .tracking(0.6)
                        .foregroundColor(Color(hex: 0xFFC66B))
                        .shadow(color: .black.opacity(0.85), radius: 1.5)
                }
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(RoundedRectangle(cornerRadius: 3).fill(Color.black.opacity(0.35)))
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Physical Dial Control Deck

struct ControlDeckView: View {
    @Environment(\.retroPalette) private var palette
    @ObservedObject var camera: CameraManager
    @Binding var showGallery: Bool
    @Binding var showFilmRoll: Bool
    let isLandscape: Bool
    @State private var showQuickMenu = false
    @State private var showPhotoBooth = false

    var body: some View {
        ZStack {
            VStack(spacing: isLandscape ? 6 : 7) {
                // 0) 브랜드 모델 플레이트 (LEICA M6 · CANON AE-1 · NIKON FM2 …) + 시그니처 스트라이프
                BrandDeckHeaderView()
                // 1) 바디 모드 스위치 + Q 버튼
                HStack(spacing: 8) {
                    BodyModeSwitchView(
                        mode: Binding(
                            get: { camera.settings.bodyMode },
                            set: { newMode in camera.settings.setBodyMode(newMode) }
                        )
                    )
                    Spacer(minLength: 4)
                    Button {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                            showQuickMenu.toggle()
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text("Q")
                                .font(.system(size: 13, weight: .black, design: .monospaced))
                            Text("MENU")
                                .font(.system(size: 8, weight: .bold, design: .monospaced))
                                .tracking(0.5)
                        }
                        .foregroundColor(showQuickMenu ? palette.bodyBlack : palette.lcdBright)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(
                            RoundedRectangle(cornerRadius: 5)
                                .fill(showQuickMenu ? palette.amber : Color(hex: 0x2A2B2E))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 5)
                                .stroke(palette.amber.opacity(showQuickMenu ? 0.0 : 0.55), lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Q 메뉴")
                }

                // 2) EV 노출 보정 눈금 룰러
                EVRulerView(
                    ev: Binding(
                        get: { camera.settings.exposureEV },
                        set: { camera.settings.exposureEV = ExposureDial.snapped($0) }
                    )
                )

                // 2.4) iPhone 18 Pro 물리 가변 조리개 (AUTO / f/1.48 / f/1.8 / f/2.8 / f/4.0)
                PhysicalApertureSelectorView(
                    aperture: $camera.settings.physicalAperture,
                    isPhysicalSupported: camera.physicalApertureSupported
                )

                // 2.5) 아웃포커싱 F값 선택 (OFF / F1.4 / F2.0 / F2.8 / F4.0 / F8.0)
                ApertureSelectorView(aperture: $camera.settings.apertureBlur)

                // 2.6) 수동 노출(AUTO/M · 셔터스피드 · ISO) · 해상도(12/24/48MP) · 히스토그램 토글
                HardwareExposureStripView(camera: camera)

                // 3) 모드/필름 프리셋 휠
                PresetWheelView(settings: $camera.settings)

                // 3.5) 빠른 전환: 4컷 포토부스 · 캠코더(PHOTO/VIDEO)
                DeckQuickActionRow(camera: camera) { showPhotoBooth = true }

                // 4) 썸네일(필름 롤) / 대형 메탈 셔터 / 갤러리·전후면
                ShutterRowView(camera: camera, showGallery: $showGallery, showFilmRoll: $showFilmRoll, isLandscape: isLandscape)
            }
            .padding(.horizontal, isLandscape ? 10 : 12)
            .padding(.vertical, isLandscape ? 8 : 10)
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            if showQuickMenu {
                QuickMenuGridView(camera: camera) {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        showQuickMenu = false
                    }
                }
                .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .center)))
                .zIndex(2)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            BrandSkinBackground(palette: palette)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(palette.deckBorder, lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.55), radius: 8, x: 0, y: 3)
        )
        .sheet(isPresented: $showPhotoBooth) {
            PhotoBoothSheet(camera: camera, preselectedImage: nil, preselectedLook: nil)
                .environment(\.retroPalette, palette)
        }
    }
}

struct BodyModeSwitchView: View {
    @Environment(\.retroPalette) private var palette
    @Binding var mode: BodyMode

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 2) {
                ForEach(BodyMode.allCases) { item in
                    Button {
                        mode = item
                    } label: {
                        Text(item.shortTitle)
                            .font(.system(size: 9, weight: .heavy, design: .monospaced))
                            .tracking(0.3)
                            .foregroundColor(mode == item ? palette.paperWhite : Color(hex: 0x8D8F94))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(
                                        mode == item
                                            ? palette.amber.opacity(0.95)
                                            : Color.clear
                                    )
                            )
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\\(item.displayTitle) 바디 모드")
                }
            }
            .padding(2)
        }
        .frame(maxWidth: 228)
        .fixedSize(horizontal: false, vertical: true)
        .background(RoundedRectangle(cornerRadius: 6).fill(Color(hex: 0x08080A)))
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color(hex: 0x3A3C41), lineWidth: 1))
    }
}

/// -2 ... +2 EV 눈금 룰러/다이얼 (드래그로 1/3 스톱 조절)
struct EVRulerView: View {
    @Environment(\.retroPalette) private var palette
    @Binding var ev: Double

    var body: some View {
        VStack(spacing: 2) {
            HStack {
                Text("EXPOSURE COMP")
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .tracking(0.9)
                    .foregroundColor(palette.textDim)
                Spacer()
                Text(ExposureDial.label(for: ev))
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(abs(ev) > 0.001 ? palette.amber : palette.lcdBright)
            }
            GeometryReader { geo in
                let width = geo.size.width
                let inset: CGFloat = 12
                let usable = max(1, width - inset * 2)
                let indicatorX = inset + CGFloat(ExposureDial.normalizedPosition(for: ev)) * usable
                let indicatorColor = abs(ev) > 0.001 ? palette.amber : palette.leicaRed
                ZStack(alignment: .topLeading) {
                    // 1/3 스톱 눈금 13개
                    ForEach(0..<ExposureDial.stops.count, id: \.self) { index in
                        let stop = ExposureDial.stops[index]
                        let px = inset + CGFloat(ExposureDial.normalizedPosition(for: stop)) * usable
                        let isMajor = abs(stop - stop.rounded()) < 0.01
                        let isCenter = abs(stop) < 0.01
                        Rectangle()
                            .fill(isCenter ? palette.leicaRed.opacity(0.95) : (isMajor ? Color.white.opacity(0.75) : Color.white.opacity(0.35)))
                            .frame(width: isMajor ? 1.4 : 1.0, height: isMajor ? 13 : 8)
                            .position(x: px, y: isCenter ? 8.5 : 7.5)
                    }
                    // -2, -1, 0, +1, +2 라벨
                    ForEach([-2, -1, 0, 1, 2], id: \.self) { tick in
                        let px = inset + CGFloat(ExposureDial.normalizedPosition(for: Double(tick))) * usable
                        Text(tick > 0 ? "+\(tick)" : "\(tick)")
                            .font(.system(size: 8, weight: .semibold, design: .monospaced))
                            .foregroundColor(Color(hex: 0x9A9C9F))
                            .position(x: px, y: 25)
                    }
                    // 인디케이터 (빨간/주황 캡 + 세로선)
                    DownTriangle()
                        .fill(indicatorColor)
                        .frame(width: 10, height: 5)
                        .position(x: indicatorX, y: 2.5)
                        .shadow(color: indicatorColor.opacity(0.85), radius: 2)
                    Rectangle()
                        .fill(indicatorColor)
                        .frame(width: 2, height: 21)
                        .position(x: indicatorX, y: 12)
                        .shadow(color: indicatorColor.opacity(0.85), radius: 2)
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            let position = Double((value.location.x - inset) / usable)
                            let newEV = ExposureDial.ev(forNormalizedPosition: position)
                            if newEV != ev {
                                ev = newEV
                            }
                        }
                )
            }
            .frame(height: 30)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(Color(hex: 0x0E0F11))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color(hex: 0x2E3034), lineWidth: 1))
        )
    }
}

/// 모드/필름 프리셋 휠 (LEICA · CCD · CANON · NIKON · FUJIFILM · KODAK · 개성 카메라)
struct PresetWheelView: View {
    @Environment(\.retroPalette) private var palette
    @Binding var settings: RetroSettings

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 7) {
                switch settings.bodyMode {
                case .leica:
                    ForEach(LeicaPreset.allCases) { preset in
                        DialChipButton(
                            title: preset.rawValue,
                            caption: preset.shortKorean,
                            selected: settings.leicaPreset == preset,
                            accent: palette.leicaRed
                        ) {
                            settings.leicaPreset = preset
                        }
                    }
                case .ccd:
                    ForEach(CCDPreset.allCases) { preset in
                        DialChipButton(
                            title: preset.wheelTitle,
                            caption: preset.shortKorean,
                            selected: settings.ccdPreset == preset,
                            accent: palette.amber
                        ) {
                            settings.ccdPreset = preset
                        }
                    }
                case .canon:
                    ForEach(CanonPreset.allCases) { preset in
                        DialChipButton(
                            title: preset.displayTitle,
                            caption: preset.shortKorean,
                            selected: settings.canonPreset == preset,
                            accent: palette.amber
                        ) {
                            settings.canonPreset = preset
                        }
                    }
                case .nikon:
                    ForEach(NikonPreset.allCases) { preset in
                        DialChipButton(
                            title: preset.displayTitle,
                            caption: preset.shortKorean,
                            selected: settings.nikonPreset == preset,
                            accent: palette.amber
                        ) {
                            settings.nikonPreset = preset
                        }
                    }
                case .fuji:
                    ForEach(FujiPreset.allCases) { preset in
                        DialChipButton(
                            title: preset.displayTitle,
                            caption: preset.shortKorean,
                            selected: settings.fujiPreset == preset,
                            accent: palette.amber
                        ) {
                            settings.fujiPreset = preset
                        }
                    }
                case .kodak:
                    ForEach(KodakPreset.allCases) { preset in
                        DialChipButton(
                            title: preset.displayTitle,
                            caption: preset.shortKorean,
                            selected: true,
                            accent: palette.amber
                        ) {}
                    }
                case .hasselblad:
                    DialChipButton(
                        title: HasselbladPreset.mediumFormat.displayTitle,
                        caption: HasselbladPreset.mediumFormat.shortKorean,
                        selected: true,
                        accent: palette.amber
                    ) {}
                case .contax:
                    DialChipButton(
                        title: ContaxPreset.tStar.displayTitle,
                        caption: ContaxPreset.tStar.shortKorean,
                        selected: true,
                        accent: palette.amber
                    ) {}
                case .polaroid:
                    DialChipButton(
                        title: PolaroidPreset.sx70.displayTitle,
                        caption: PolaroidPreset.sx70.shortKorean,
                        selected: true,
                        accent: palette.amber
                    ) {}
                }
            }
            .padding(.horizontal, 2)
            .padding(.vertical, 1)
        }
    }
}

struct DialChipButton: View {
    @Environment(\.retroPalette) private var palette
    let title: String
    let caption: String
    let selected: Bool
    let accent: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 1) {
                Text(title)
                    .font(.system(size: 11, weight: .heavy, design: .monospaced))
                    .foregroundColor(selected ? palette.paperWhite : Color(hex: 0x1B1C1E))
                    .lineLimit(1)
                Text(caption)
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundColor(selected ? palette.paperWhite.opacity(0.88) : Color(hex: 0x3B3D40))
                    .lineLimit(1)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .frame(minWidth: 60)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(
                        LinearGradient(
                            colors: selected
                                ? [Color(hex: 0xA9A9A5), Color(hex: 0x6F6F6C)]
                                : [Color(hex: 0xE6E6E1), Color(hex: 0xA9A9A4)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(selected ? accent : Color.black.opacity(0.3), lineWidth: selected ? 2 : 1)
            )
            .overlay(alignment: .top) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color.white.opacity(0.25))
                    .frame(height: 1.5)
                    .padding(.horizontal, 5)
                    .padding(.top, 2)
            }
            .shadow(color: selected ? accent.opacity(0.4) : Color.clear, radius: 4)
        }
        .buttonStyle(.plain)
    }
}

struct ShutterRowView: View {
    @Environment(\.retroPalette) private var palette
    @ObservedObject var camera: CameraManager
    @Binding var showGallery: Bool
    @Binding var showFilmRoll: Bool
    let isLandscape: Bool

    var body: some View {
        HStack(spacing: isLandscape ? 8 : 16) {
            Button {
                showFilmRoll = true
            } label: {
                ThumbnailView(image: camera.lastPhoto)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("필름 롤 / 밀착 인화지")

            Spacer(minLength: 0)

            ShutterButton(
                isCountingDown: camera.countdownRemaining != nil,
                isBusy: camera.isProcessing || camera.isProcessingVideo,
                isVideoMode: camera.settings.captureMode == .video,
                isRecording: camera.isRecording
            ) {
                camera.shutterTapped()
            }

            Spacer(minLength: 0)

            HStack(spacing: isLandscape ? 7 : 12) {
                RoundDeckButton(
                    systemName: "photo.on.rectangle",
                    caption: "GALLERY",
                    accent: palette.amber,
                    compact: isLandscape
                ) {
                    showGallery = true
                }
                RoundDeckButton(
                    systemName: "arrow.triangle.2.circlepath.camera",
                    caption: camera.settings.cameraPosition == .back ? "FRONT" : "BACK",
                    accent: palette.leicaRed,
                    compact: isLandscape
                ) {
                    camera.toggleCamera()
                }
            }
        }
    }
}

struct ThumbnailView: View {
    @Environment(\.retroPalette) private var palette
    let image: UIImage?

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 5).fill(Color(hex: 0x1A1B1D))
            if let image = image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 46, height: 46)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            } else {
                Image(systemName: "photo")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(palette.textDim)
            }
        }
        .frame(width: 46, height: 46)
        .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color(hex: 0xB9B9B4), lineWidth: 1.5))
        .shadow(color: .black.opacity(0.5), radius: 2, x: 0, y: 1)
    }
}

/// 대형 메탈 셔터 버튼: 실버/블랙 2중 링 + 브랜드 포인트 링 (영상 모드에서는 REC 버튼으로 전환)
struct ShutterButton: View {
    @Environment(\.retroPalette) private var palette
    let isCountingDown: Bool
    let isBusy: Bool
    var isVideoMode: Bool = false
    var isRecording: Bool = false
    let action: () -> Void
    @State private var pressed = false

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0xEDEDE8), Color(hex: 0x8B8B86), Color(hex: 0xD5D5D0)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 78, height: 78)

                // 캐논 시그니처 레드 링 포인트
                if palette.theme.usesRedRingAccent {
                    Circle()
                        .stroke(palette.amber, lineWidth: 3)
                        .frame(width: 74, height: 74)
                }

                // 브랜드별 셔터 버튼 스타일 (v2 브랜드 스킨: 폴라로이드 레드 · 니콘 블랙 돔 · 콘탁스 골드 · 하셀블라드 크롬)
                switch palette.theme.shutterStyle {
                case .polaroidRed:
                    Circle().fill(Color(hex: 0xD93B2B)).frame(width: 70, height: 70)
                    Circle().stroke(Color.white.opacity(0.55), lineWidth: 2).frame(width: 68, height: 68)
                    Circle().stroke(Color.white.opacity(0.9), lineWidth: 3).frame(width: 32, height: 32)
                    Circle().fill(Color(hex: 0x8F1F14)).frame(width: 13, height: 13)
                case .nikonBlackDome:
                    Circle()
                        .fill(LinearGradient(colors: [Color(hex: 0x5A5C5B), Color(hex: 0x1E1F1E), Color(hex: 0x444645)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 66, height: 66)
                    Circle().stroke(Color(hex: 0xFFD400), lineWidth: 2.5).frame(width: 44, height: 44)
                    Circle().fill(Color(hex: 0x1B1C1E)).frame(width: 20, height: 20)
                case .contaxGold:
                    Circle()
                        .fill(LinearGradient(colors: [Color(hex: 0xF0DFAE), Color(hex: 0xA58E55), Color(hex: 0xDCC890)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 66, height: 66)
                    Circle().fill(Color(hex: 0x5E1B1E)).frame(width: 20, height: 20)
                case .hasselbladChrome:
                    Circle().fill(Color(hex: 0x1E1F20)).frame(width: 66, height: 66)
                    Circle()
                        .fill(LinearGradient(colors: [Color(hex: 0x707473), Color(hex: 0x242625)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 54, height: 54)
                    Circle().fill(Color(hex: 0x0F1011)).frame(width: 22, height: 22)
                case .fujiEmerald, .kodakGold, .ccdBlue:
                    Circle()
                        .stroke(
                            palette.theme.shutterStyle == .fujiEmerald ? Color(hex: 0x27D18F) : (palette.theme.shutterStyle == .kodakGold ? Color(hex: 0xFFC928) : Color(hex: 0x5BC8FF)),
                            lineWidth: 3
                        )
                        .frame(width: 44, height: 44)
                default:
                    EmptyView()
                }

                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0x2C2D30), Color(hex: 0x0A0A0B)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 66, height: 66)

                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0xF4F4EF), Color(hex: 0x9C9C97), Color(hex: 0xD8D8D2)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 54, height: 54)
                    .overlay(Circle().stroke(Color.white.opacity(0.55), lineWidth: 1).padding(2))
                    .shadow(color: .black.opacity(0.6), radius: 3, x: 0, y: 2)

                if isVideoMode {
                    if isRecording {
                        Circle()
                            .stroke(Color(hex: 0xFF3B30), lineWidth: 2.5)
                            .frame(width: 34, height: 34)
                        RoundedRectangle(cornerRadius: 5)
                            .fill(Color(hex: 0xFF3B30))
                            .frame(width: 22, height: 22)
                            .shadow(color: Color(hex: 0xFF3B30).opacity(0.8), radius: 3)
                    } else {
                        Circle()
                            .stroke(Color(hex: 0xFF3B30).opacity(0.9), lineWidth: 2.5)
                            .frame(width: 34, height: 34)
                        Circle()
                            .fill(Color(hex: 0xFF3B30))
                            .frame(width: 22, height: 22)
                    }
                } else {
                    Circle()
                        .stroke(isCountingDown ? palette.amber : palette.leicaRed.opacity(0.9), lineWidth: 2.5)
                        .frame(width: 30, height: 30)

                    Circle()
                        .fill(palette.leicaRed)
                        .frame(width: 8, height: 8)
                        .offset(x: 24, y: -24)
                        .shadow(color: palette.leicaRed.opacity(0.8), radius: 2)
                }

                if isBusy {
                    ProgressView()
                        .tint(palette.bodyBlack)
                        .scaleEffect(0.7)
                }
            }
            .scaleEffect(pressed ? 0.94 : 1.0)
            .shadow(color: .black.opacity(0.65), radius: 6, x: 0, y: 4)
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    withAnimation(.easeOut(duration: 0.08)) { pressed = true }
                }
                .onEnded { _ in
                    withAnimation(.easeOut(duration: 0.12)) { pressed = false }
                }
        )
        .accessibilityLabel(
            isVideoMode
                ? (isRecording ? "녹화 정지" : "녹화 시작")
                : (isCountingDown ? "타이머 취소" : "셔터")
        )
    }
}

struct RoundDeckButton: View {
    @Environment(\.retroPalette) private var palette
    let systemName: String
    let caption: String
    let accent: Color
    var compact: Bool = false
    let action: () -> Void

    var body: some View {
        let size: CGFloat = compact ? 34 : 38
        Button(action: action) {
            VStack(spacing: 2) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: 0x3A3C40), Color(hex: 0x17181A)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: size, height: size)
                    Circle()
                        .stroke(accent.opacity(0.75), lineWidth: 1.5)
                        .frame(width: size, height: size)
                    Image(systemName: systemName)
                        .font(.system(size: compact ? 12 : 14, weight: .semibold))
                        .foregroundColor(palette.paperWhite)
                }
                Text(caption)
                    .font(.system(size: 7, weight: .bold, design: .monospaced))
                    .tracking(0.5)
                    .foregroundColor(palette.textDim)
                    .lineLimit(1)
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Q Quick Menu (2 x 4 grid tiles)

struct QuickMenuGridView: View {
    @Environment(\.retroPalette) private var palette
    @ObservedObject var camera: CameraManager
    let onClose: () -> Void

    private static let gridColumns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 4)

    var body: some View {
        let settings = camera.settings
        VStack(spacing: 6) {
            HStack {
                Text("Q · QUICK MENU")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .tracking(1.2)
                    .foregroundColor(palette.amber)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer()
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(palette.lcdBright)
                        .padding(4)
                }
                .buttonStyle(.plain)
            }

            LazyVGrid(columns: Self.gridColumns, spacing: 6) {
                QuickTile(
                    title: "비율",
                    value: settings.aspectRatio.rawValue,
                    systemName: "aspectratio",
                    isActive: true
                ) {
                    camera.settings.aspectRatio = camera.settings.aspectRatio.next
                }
                QuickTile(
                    title: "플래시",
                    value: settings.flashMode.displayTitle,
                    systemName: settings.flashMode.symbolName,
                    isActive: settings.flashMode != .off
                ) {
                    camera.settings.flashMode = camera.settings.flashMode.next
                }
                QuickTile(
                    title: "라이트",
                    value: settings.cameraPosition == .front ? "OFF" : settings.torch.lcdText,
                    systemName: settings.isTorchActive ? "flashlight.on.fill" : "flashlight.off.fill",
                    isActive: settings.isTorchActive,
                    isDimmed: settings.cameraPosition == .front
                ) {
                    // 전면 카메라에서는 지속광 라이트를 켤 수 없다(비활성/무시).
                    guard camera.settings.cameraPosition == .back else { return }
                    camera.settings.torch = camera.settings.torch.next
                }
                QuickTile(
                    title: "타이머",
                    value: settings.timer.displayTitle,
                    systemName: "timer",
                    isActive: settings.timer != .off
                ) {
                    camera.settings.timer = camera.settings.timer.next
                }
                QuickTile(
                    title: "F값",
                    value: settings.apertureBlur.shortTitle,
                    systemName: "camera.aperture",
                    isActive: settings.apertureBlur != .off
                ) {
                    camera.settings.apertureBlur = camera.settings.apertureBlur.next
                }
                QuickTile(
                    title: Self.overlayStampTitle(settings.bodyMode),
                    value: settings.overlayStampEnabled ? "ON" : "OFF",
                    systemName: "captions.bubble",
                    isActive: settings.overlayStampEnabled
                ) {
                    camera.settings.overlayStampEnabled.toggle()
                }
                QuickTile(
                    title: "그레인",
                    value: "\(Int((settings.ccdGrainStrength * 100).rounded()))%",
                    systemName: "circle.dotted",
                    isActive: settings.ccdGrainStrength > 0.01,
                    isDimmed: settings.bodyMode == .leica
                ) {
                    camera.settings.ccdGrainStrength = Self.nextStrength(settings.ccdGrainStrength)
                }
                QuickTile(
                    title: "비네팅",
                    value: "\(Int((settings.ccdVignetteStrength * 100).rounded()))%",
                    systemName: "circle.circle",
                    isActive: settings.ccdVignetteStrength > 0.01,
                    isDimmed: settings.bodyMode == .leica
                ) {
                    camera.settings.ccdVignetteStrength = Self.nextStrength(settings.ccdVignetteStrength)
                }
                QuickTile(
                    title: "프레임라인",
                    value: settings.bodyMode == .leica
                        ? (settings.leicaFrameLinesEnabled ? settings.focalLength.label : "OFF")
                        : "—",
                    systemName: "viewfinder",
                    isActive: settings.bodyMode == .leica && settings.leicaFrameLinesEnabled,
                    isDimmed: settings.bodyMode != .leica
                ) {
                    guard camera.settings.bodyMode == .leica else { return }
                    if !camera.settings.leicaFrameLinesEnabled {
                        camera.settings.leicaFrameLinesEnabled = true
                        camera.settings.focalLength = .mm28
                    } else if camera.settings.focalLength == .mm50 {
                        camera.settings.leicaFrameLinesEnabled = false
                    } else {
                        camera.settings.focalLength = camera.settings.focalLength.next
                    }
                }
                QuickTile(
                    title: "그리드",
                    value: settings.leicaGridEnabled ? "ON" : "OFF",
                    systemName: "grid",
                    isActive: settings.leicaGridEnabled
                ) {
                    camera.settings.leicaGridEnabled.toggle()
                }
                QuickTile(
                    title: "물리F",
                    value: settings.physicalAperture.shortTitle,
                    systemName: "camera.aperture",
                    isActive: settings.physicalAperture != .auto
                ) {
                    camera.settings.physicalAperture = camera.settings.physicalAperture.next
                }
                QuickTile(
                    title: "수동노출",
                    value: settings.exposureMode.lcdText,
                    systemName: "dial.medium",
                    isActive: settings.exposureMode == .manual
                ) {
                    camera.settings.exposureMode = camera.settings.exposureMode.next
                }
                QuickTile(
                    title: "해상도",
                    value: settings.photoResolution.shortTitle,
                    systemName: "camera.metering.center.weighted",
                    isActive: settings.photoResolution != .mp12
                ) {
                    camera.settings.photoResolution = settings.photoResolution.nextClamped(maxMegapixels: camera.maxPhotoMegapixels)
                }
                QuickTile(
                    title: "히스토그램",
                    value: settings.histogramEnabled ? "ON" : "OFF",
                    systemName: "chart.bar.fill",
                    isActive: settings.histogramEnabled
                ) {
                    camera.settings.histogramEnabled.toggle()
                }
                QuickTile(
                    title: "사운드",
                    value: settings.soundEffectsEnabled ? "ON" : "OFF",
                    systemName: settings.soundEffectsEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill",
                    isActive: settings.soundEffectsEnabled
                ) {
                    camera.settings.soundEffectsEnabled.toggle()
                    if camera.settings.soundEffectsEnabled {
                        camera.playSoundTogglePreview()
                    }
                }
                QuickTile(
                    title: "시간각인",
                    value: settings.timeStampEnabled ? "ON" : "OFF",
                    systemName: "clock",
                    isActive: settings.timeStampEnabled
                ) {
                    camera.settings.timeStampEnabled.toggle()
                }
                QuickTile(
                    title: "장소각인",
                    value: settings.locationStampEnabled ? "ON" : "OFF",
                    systemName: "location",
                    isActive: settings.locationStampEnabled
                ) {
                    camera.settings.locationStampEnabled.toggle()
                    if camera.settings.locationStampEnabled {
                        camera.refreshLocationIfNeeded()
                    }
                }
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(hex: 0x111214).opacity(0.97))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(palette.amber.opacity(0.5), lineWidth: 1)
        )
    }

    private static func nextStrength(_ current: Double) -> Double {
        let steps: [Double] = [0.0, 0.25, 0.5, 0.75, 1.0]
        let normalized = min(1.0, max(0.0, current))
        return steps.first(where: { $0 > normalized + 0.001 }) ?? 0.0
    }

    private static func overlayStampTitle(_ mode: BodyMode) -> String {
        switch mode {
        case .leica: return "워터마크"
        case .ccd: return "날짜스탬프"
        case .polaroid: return "인화프레임"
        default: return "브랜드 프레임"
        }
    }
}

struct QuickTile: View {
    @Environment(\.retroPalette) private var palette
    let title: String
    let value: String
    let systemName: String
    let isActive: Bool
    var isDimmed: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 3) {
                    Image(systemName: systemName)
                        .font(.system(size: 9, weight: .semibold))
                    Text(title)
                        .font(.system(size: 8.5, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                }
                .foregroundColor(isActive ? palette.amber : palette.textDim)
                Spacer(minLength: 0)
                Text(value)
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundColor(isDimmed ? palette.textDim.opacity(0.55) : palette.lcdBright)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }
            .padding(6)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(isActive && !isDimmed ? Color(hex: 0x232420) : Color(hex: 0x1B1C1F))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(isActive && !isDimmed ? palette.amber.opacity(0.75) : Color(hex: 0x33353A), lineWidth: 1)
            )
            .opacity(isDimmed ? 0.55 : 1.0)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - iPhone 18 Pro Physical Aperture Selector (AUTO / f1.48 / f1.8 / f2.8 / f4.0)

/// 실제 물리 가변 조리개 선택 바. 지원 렌즈에서는 iOS 27 런타임 브리지로 물리 조리개를 움직이고,
/// 미지원 렌즈/기기에서는 같은 F값의 소프트웨어 보케(SIM)로 자동 폴백한다.
struct PhysicalApertureSelectorView: View {
    @Environment(\.retroPalette) private var palette
    @Binding var aperture: PhysicalAperture
    let isPhysicalSupported: Bool

    var body: some View {
        HStack(spacing: 4) {
            Text("PHYS")
                .font(.system(size: 7.5, weight: .black, design: .monospaced))
                .tracking(0.4)
                .foregroundColor(aperture == .auto ? palette.textDim : (isPhysicalSupported ? palette.amber : palette.leicaRed))
            ForEach(PhysicalAperture.allCases) { item in
                Button {
                    aperture = item
                } label: {
                    Text(item.shortTitle)
                        .font(.system(size: 8.5, weight: .heavy, design: .monospaced))
                        .foregroundColor(aperture == item ? palette.bodyBlack : palette.lcdBright)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(aperture == item ? palette.amber : Color(hex: 0x1B1C1F))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 4)
                                .stroke(palette.amber.opacity(aperture == item ? 0.0 : 0.4), lineWidth: 0.8)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("물리 조리개 \(item.displayTitle)")
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(Color(hex: 0x0E0F11))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color(hex: 0x2E3034), lineWidth: 1))
        )
    }
}

// MARK: - Hardware Exposure Strip (Manual M · Shutter · ISO · Resolution · Histogram)

struct HardwareExposureStripView: View {
    @Environment(\.retroPalette) private var palette
    @ObservedObject var camera: CameraManager

    var body: some View {
        let settings = camera.settings
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 5) {
                // AUTO / M 토글
                Button {
                    camera.settings.exposureMode = camera.settings.exposureMode.next
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                } label: {
                    Text(settings.exposureMode.lcdText)
                        .font(.system(size: 9, weight: .black, design: .monospaced))
                        .foregroundColor(settings.exposureMode == .manual ? palette.bodyBlack : palette.lcdBright)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 5)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(settings.exposureMode == .manual ? palette.amber : Color(hex: 0x1B1C1F))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 4)
                                .stroke(palette.amber.opacity(settings.exposureMode == .manual ? 0.0 : 0.45), lineWidth: 0.8)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("노출 모드 \(settings.exposureMode.displayTitle)")

                if settings.exposureMode == .manual {
                    StepperChip(
                        title: "SHUTTER",
                        value: ManualExposure.shutterLabel(settings.manualShutterSeconds),
                        accent: palette.amber,
                        onDecrement: {
                            camera.settings.manualShutterSeconds = ManualExposure.steppedShutter(camera.settings.manualShutterSeconds, by: -1)
                        },
                        onIncrement: {
                            camera.settings.manualShutterSeconds = ManualExposure.steppedShutter(camera.settings.manualShutterSeconds, by: 1)
                        }
                    )
                    StepperChip(
                        title: "ISO",
                        value: "\(Int(settings.manualISO))",
                        accent: palette.amber,
                        onDecrement: {
                            camera.settings.manualISO = ManualExposure.steppedISO(camera.settings.manualISO, by: -1)
                        },
                        onIncrement: {
                            camera.settings.manualISO = ManualExposure.steppedISO(camera.settings.manualISO, by: 1)
                        }
                    )
                } else {
                    Button {
                        camera.settings.exposureMode = .manual
                    } label: {
                        Text("LIVE \(ManualExposure.shutterLabel(camera.liveExposure?.shutterSeconds ?? 1.0 / 125.0)) · \(ManualExposure.isoLabel(camera.liveExposure?.iso ?? 200))")
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .foregroundColor(palette.textDim)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 5)
                            .background(RoundedRectangle(cornerRadius: 4).fill(Color(hex: 0x1B1C1F)))
                            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color(hex: 0x2E3034), lineWidth: 0.8))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("수동 노출로 전환")
                }

                // 해상도 (12MP / 24MP / 48MP, 지원 범위 내 클램프 순환)
                Button {
                    camera.settings.photoResolution = settings.photoResolution.nextClamped(maxMegapixels: camera.maxPhotoMegapixels)
                } label: {
                    VStack(spacing: 0) {
                        Text("RES")
                            .font(.system(size: 6.5, weight: .bold, design: .monospaced))
                            .foregroundColor(palette.textDim)
                        Text(settings.photoResolution.shortTitle)
                            .font(.system(size: 9, weight: .heavy, design: .monospaced))
                            .foregroundColor(settings.photoResolution == .mp12 ? palette.lcdBright : palette.amber)
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2.5)
                    .background(RoundedRectangle(cornerRadius: 4).fill(Color(hex: 0x1B1C1F)))
                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color(hex: 0x2E3034), lineWidth: 0.8))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("촬영 해상도 \(settings.photoResolution.shortTitle)")

                // 히스토그램 토글
                Button {
                    camera.settings.histogramEnabled.toggle()
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "chart.bar.fill")
                            .font(.system(size: 8, weight: .bold))
                        Text("HIST")
                            .font(.system(size: 8.5, weight: .heavy, design: .monospaced))
                    }
                    .foregroundColor(settings.histogramEnabled ? palette.bodyBlack : palette.lcdBright)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 5)
                    .background(
                        RoundedRectangle(cornerRadius: 4)
                            .fill(settings.histogramEnabled ? palette.amber : Color(hex: 0x1B1C1F))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 4)
                            .stroke(palette.amber.opacity(settings.histogramEnabled ? 0.0 : 0.45), lineWidth: 0.8)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(settings.histogramEnabled ? "히스토그램 끄기" : "히스토그램 켜기")
            }
            .padding(.horizontal, 2)
            .padding(.vertical, 1)
        }
    }
}

struct StepperChip: View {
    @Environment(\.retroPalette) private var palette
    let title: String
    let value: String
    let accent: Color
    let onDecrement: () -> Void
    let onIncrement: () -> Void

    var body: some View {
        HStack(spacing: 3) {
            Button(action: onDecrement) {
                Text("−")
                    .font(.system(size: 11, weight: .black, design: .monospaced))
                    .foregroundColor(palette.lcdBright)
                    .frame(width: 18, height: 22)
                    .background(RoundedRectangle(cornerRadius: 3).fill(Color(hex: 0x24262A)))
            }
            .buttonStyle(.plain)
            VStack(spacing: 0) {
                Text(title)
                    .font(.system(size: 6.5, weight: .bold, design: .monospaced))
                    .foregroundColor(palette.textDim)
                Text(value)
                    .font(.system(size: 9, weight: .heavy, design: .monospaced))
                    .foregroundColor(accent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(minWidth: 44)
            Button(action: onIncrement) {
                Text("+")
                    .font(.system(size: 11, weight: .black, design: .monospaced))
                    .foregroundColor(palette.lcdBright)
                    .frame(width: 18, height: 22)
                    .background(RoundedRectangle(cornerRadius: 3).fill(Color(hex: 0x24262A)))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 3)
        .padding(.vertical, 2)
        .background(RoundedRectangle(cornerRadius: 4).fill(Color(hex: 0x1B1C1F)))
        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color(hex: 0x2E3034), lineWidth: 0.8))
    }
}

// MARK: - Viewfinder Zoom Selector (0.5x · 1x · 2x · 4x · 8x)

struct ZoomSelectorView: View {
    @Environment(\.retroPalette) private var palette
    @Binding var selected: OpticalZoomLevel
    let available: [OpticalZoomLevel]

    var body: some View {
        HStack(spacing: 3) {
            ForEach(OpticalZoomLevel.allCases) { level in
                let isAvailable = available.contains(level)
                Button {
                    guard isAvailable else { return }
                    selected = level
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                } label: {
                    VStack(spacing: 0) {
                        Text(level.rawValue)
                            .font(.system(size: 10, weight: selected == level ? .black : .bold, design: .monospaced))
                        Text(level.focalLabel)
                            .font(.system(size: 6.5, weight: .semibold, design: .monospaced))
                            .opacity(0.85)
                    }
                    .foregroundColor(
                        selected == level
                            ? palette.bodyBlack
                            : (isAvailable ? palette.lcdBright : palette.textDim.opacity(0.45))
                    )
                    .frame(width: 42, height: 28)
                    .background(
                        RoundedRectangle(cornerRadius: 14)
                            .fill(selected == level ? palette.amber : Color.black.opacity(0.55))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(palette.amber.opacity(selected == level ? 0.0 : 0.4), lineWidth: 0.8)
                    )
                }
                .buttonStyle(.plain)
                .disabled(!isAvailable)
                .accessibilityLabel("\(level.rawValue) 광학 줌 \(level.focalLabel)")
            }
        }
        .padding(3)
        .background(RoundedRectangle(cornerRadius: 17).fill(Color.black.opacity(0.42)))
    }
}

// MARK: - Mini Exposure Histogram (32-bin luminance)

struct HistogramMiniView: View {
    @Environment(\.retroPalette) private var palette
    let histogram: LuminanceHistogram?

    var body: some View {
        let heights = histogram?.displayHeights ?? [Double](repeating: 0, count: LuminanceHistogram.binCount)
        ZStack {
            RoundedRectangle(cornerRadius: 4).fill(Color.black.opacity(0.5))
            GeometryReader { geo in
                let count = max(1, heights.count)
                let gap: CGFloat = 0.6
                let barWidth = max(0.5, (geo.size.width - CGFloat(count - 1) * gap) / CGFloat(count))
                HStack(alignment: .bottom, spacing: gap) {
                    ForEach(0..<heights.count, id: \.self) { index in
                        let value = CGFloat(min(1.0, max(0.0, heights[index])))
                        Rectangle()
                            .fill(palette.amber.opacity(0.88))
                            .frame(width: barWidth, height: max(1, value * (geo.size.height - 4)))
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height, alignment: .bottom)
                .padding(.horizontal, 1)
                .padding(.vertical, 2)
            }
        }
        .frame(width: 92, height: 32)
        .overlay(RoundedRectangle(cornerRadius: 4).stroke(palette.amber.opacity(0.35), lineWidth: 0.7))
    }
}

// MARK: - Aperture (Simulated Out-of-Focus F Value) Selector

/// OFF / F1.4 / F2.0 / F2.8 / F4.0 / F8.0 — 원터치 아웃포커싱 F값 선택 바
struct ApertureSelectorView: View {
    @Environment(\.retroPalette) private var palette
    @Binding var aperture: ApertureBlur

    var body: some View {
        HStack(spacing: 4) {
            Text("SIM")
                .font(.system(size: 7.5, weight: .black, design: .monospaced))
                .tracking(0.4)
                .foregroundColor(aperture == .off ? palette.textDim : palette.amber)
            Image(systemName: "camera.aperture")
                .font(.system(size: 9, weight: .bold))
                .foregroundColor(aperture == .off ? palette.textDim : palette.amber)
            ForEach(ApertureBlur.allCases) { item in
                Button {
                    aperture = item
                } label: {
                    Text(item.shortTitle)
                        .font(.system(size: 8.5, weight: .heavy, design: .monospaced))
                        .foregroundColor(aperture == item ? palette.bodyBlack : palette.lcdBright)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(aperture == item ? palette.amber : Color(hex: 0x1B1C1F))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 4)
                                .stroke(palette.amber.opacity(aperture == item ? 0.0 : 0.4), lineWidth: 0.8)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("아웃포커싱 \(item.displayTitle)")
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(Color(hex: 0x0E0F11))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color(hex: 0x2E3034), lineWidth: 1))
        )
    }
}

// MARK: - Beginner Pro Guide Overlay UI (GUIDE)

struct ProGuideSceneChipsView: View {
    @Environment(\.retroPalette) private var palette
    @Binding var selected: ProGuideScene

    var body: some View {
        HStack(spacing: 4) {
            ForEach(ProGuideScene.allCases) { scene in
                Button {
                    withAnimation(.easeInOut(duration: 0.15)) { selected = scene }
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: scene.symbolName)
                            .font(.system(size: 8, weight: .bold))
                        Text(scene.chipTitle)
                            .font(.system(size: 9, weight: .heavy, design: .monospaced))
                            .lineLimit(1)
                    }
                    .foregroundColor(selected == scene ? palette.bodyBlack : palette.lcdBright)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .frame(maxWidth: .infinity)
                    .background(
                        RoundedRectangle(cornerRadius: 4)
                            .fill(selected == scene ? palette.amber : Color.black.opacity(0.58))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 4)
                            .stroke(palette.amber.opacity(selected == scene ? 0.0 : 0.45), lineWidth: 0.8)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(scene.displayTitle) 장면")
            }
        }
    }
}

struct ProGuideCoachBanner: View {
    @Environment(\.retroPalette) private var palette
    @ObservedObject var camera: CameraManager
    let scene: ProGuideScene
    var isLandscape: Bool = false

    private var isApplied: Bool {
        camera.settings.matchesProGuideScene(scene)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 4) {
                Image(systemName: "sparkles")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundColor(palette.amber)
                Text(scene.coachLine)
                    .font(.system(size: 9, weight: .heavy, design: .monospaced))
                    .foregroundColor(palette.lcdBright)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
            }
            Text(scene.tipText)
                .font(.system(size: 9.5, weight: .semibold))
                .foregroundColor(palette.lcdBright.opacity(0.92))
                .lineLimit(isLandscape ? 1 : 2)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 6) {
                Text(scene.apertureExplanation)
                    .font(.system(size: 8.5, weight: .medium))
                    .foregroundColor(palette.textDim)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 2)
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        camera.settings.applyProGuideScene(scene)
                    }
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                } label: {
                    HStack(spacing: 3) {
                        if isApplied {
                            Image(systemName: "checkmark")
                                .font(.system(size: 8, weight: .black))
                        }
                        Text(isApplied ? "적용됨" : "추천 세팅 적용")
                            .font(.system(size: 9, weight: .heavy, design: .monospaced))
                            .lineLimit(1)
                    }
                    .foregroundColor(isApplied ? palette.paperWhite : palette.bodyBlack)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(
                        RoundedRectangle(cornerRadius: 4)
                            .fill(isApplied ? Color(hex: 0x2E5B34) : palette.amber)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(scene.displayTitle) 추천 세팅 적용")
            }
        }
        .padding(7)
        .background(RoundedRectangle(cornerRadius: 6).fill(Color.black.opacity(0.62)))
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(palette.amber.opacity(0.65), lineWidth: 1))
    }
}

/// 장면별 구도 가이드 선 (Canvas)
struct ProGuideCompositionOverlay: View {
    @Environment(\.retroPalette) private var palette
    let scene: ProGuideScene

    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let accent = Color(hex: 0xFF8A1E)
            let soft = Color.white.opacity(0.72)
            let faint = Color.white.opacity(0.28)
            let thick = StrokeStyle(lineWidth: 1.5, dash: [7, 4])
            let thin = StrokeStyle(lineWidth: 1.0, dash: [4, 4])

            switch scene.overlayKind {
            case .portraitEyeline:
                // 상단 1/3 아이라인
                var eyeline = Path()
                eyeline.move(to: CGPoint(x: 0, y: h / 3))
                eyeline.addLine(to: CGPoint(x: w, y: h / 3))
                context.stroke(eyeline, with: .color(accent), style: thick)
                // 얼굴 타원
                let faceRect = CGRect(x: w * 0.30, y: h * 0.15, width: w * 0.40, height: h * 0.36)
                context.stroke(Path(ellipseIn: faceRect), with: .color(soft), style: thin)
                // 어깨선 가이드
                var shoulder = Path()
                shoulder.move(to: CGPoint(x: w * 0.16, y: h * 0.80))
                shoulder.addQuadCurve(
                    to: CGPoint(x: w * 0.84, y: h * 0.80),
                    control: CGPoint(x: w * 0.50, y: h * 0.58)
                )
                context.stroke(shoulder, with: .color(faint), style: thin)
                // 중앙 세로선
                var center = Path()
                center.move(to: CGPoint(x: w / 2, y: 0))
                center.addLine(to: CGPoint(x: w / 2, y: h))
                context.stroke(center, with: .color(faint), style: StrokeStyle(lineWidth: 0.8, dash: [3, 6]))

            case .streetDiagonal:
                // 2/3 스냅 프레임
                let insetX = w * 0.12
                let insetY = h * 0.12
                var frame = Path()
                frame.addRect(CGRect(x: insetX, y: insetY, width: w - insetX * 2, height: h - insetY * 2))
                context.stroke(frame, with: .color(accent), style: thick)
                // 대각선 가이드
                var diag = Path()
                diag.move(to: CGPoint(x: 0, y: h))
                diag.addLine(to: CGPoint(x: w, y: 0))
                diag.move(to: CGPoint(x: 0, y: 0))
                diag.addLine(to: CGPoint(x: w, y: h))
                context.stroke(diag, with: .color(faint), style: thin)
                // 스냅 포인트 (오른쪽 위 1/3 교차점)
                let point = CGPoint(x: w * 2 / 3, y: h / 3)
                let dot = CGRect(x: point.x - 5, y: point.y - 5, width: 10, height: 10)
                context.stroke(Path(ellipseIn: dot), with: .color(accent), style: StrokeStyle(lineWidth: 1.6))
                var cross = Path()
                cross.move(to: CGPoint(x: point.x - 11, y: point.y))
                cross.addLine(to: CGPoint(x: point.x + 11, y: point.y))
                cross.move(to: CGPoint(x: point.x, y: point.y - 11))
                cross.addLine(to: CGPoint(x: point.x, y: point.y + 11))
                context.stroke(cross, with: .color(accent), style: StrokeStyle(lineWidth: 1.2))

            case .landscapeThirds:
                // 삼분할 격자
                var grid = Path()
                for i in 1...2 {
                    let x = w * CGFloat(i) / 3
                    grid.move(to: CGPoint(x: x, y: 0))
                    grid.addLine(to: CGPoint(x: x, y: h))
                    let y = h * CGFloat(i) / 3
                    grid.move(to: CGPoint(x: 0, y: y))
                    grid.addLine(to: CGPoint(x: w, y: y))
                }
                context.stroke(grid, with: .color(soft), style: thin)
                // 지평선 강조 (가로 1/3 선)
                var horizon = Path()
                horizon.move(to: CGPoint(x: 0, y: h / 3))
                horizon.addLine(to: CGPoint(x: w, y: h / 3))
                horizon.move(to: CGPoint(x: 0, y: h * 2 / 3))
                horizon.addLine(to: CGPoint(x: w, y: h * 2 / 3))
                context.stroke(horizon, with: .color(accent), style: thick)

            case .foodCafeAngles:
                // 탑뷰 중앙 십자선 + 접시 원
                var cross = Path()
                cross.move(to: CGPoint(x: w / 2, y: h * 0.18))
                cross.addLine(to: CGPoint(x: w / 2, y: h * 0.82))
                cross.move(to: CGPoint(x: w * 0.18, y: h / 2))
                cross.addLine(to: CGPoint(x: w * 0.82, y: h / 2))
                context.stroke(cross, with: .color(accent), style: thick)
                let plate = CGRect(x: w * 0.28, y: h * 0.30, width: w * 0.44, height: h * 0.40)
                context.stroke(Path(ellipseIn: plate), with: .color(soft), style: thin)
                // 45° 사광 방향 대각선
                var diag = Path()
                diag.move(to: CGPoint(x: w * 0.10, y: h * 0.12))
                diag.addLine(to: CGPoint(x: w * 0.46, y: h * 0.48))
                diag.move(to: CGPoint(x: w * 0.90, y: h * 0.88))
                diag.addLine(to: CGPoint(x: w * 0.54, y: h * 0.52))
                context.stroke(diag, with: .color(faint), style: thin)

            case .nightVerticals:
                // 건물 수직선 가이드
                var verticals = Path()
                for i in 1...2 {
                    let x = w * CGFloat(i) / 3
                    verticals.move(to: CGPoint(x: x, y: 0))
                    verticals.addLine(to: CGPoint(x: x, y: h))
                }
                context.stroke(verticals, with: .color(soft), style: thin)
                // 하이라이트 확인 영역 (상단 구역)
                var zone = Path()
                zone.addRoundedRect(
                    in: CGRect(x: w * 0.08, y: h * 0.06, width: w * 0.84, height: h * 0.22),
                    cornerSize: CGSize(width: 4, height: 4)
                )
                context.stroke(zone, with: .color(accent), style: thick)
                // 수평 기준선
                var horizon = Path()
                horizon.move(to: CGPoint(x: 0, y: h * 0.62))
                horizon.addLine(to: CGPoint(x: w, y: h * 0.62))
                context.stroke(horizon, with: .color(faint), style: thin)
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Beginner Cheat Sheet (? 1-page sheet)

struct ProGuideCheatSheetView: View {
    @Environment(\.retroPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            palette.bodyBlack.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 8) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("PRO CHEAT SHEET")
                                .font(.system(size: 14, weight: .black, design: .monospaced))
                                .foregroundColor(palette.lcdBright)
                            Text("초보자용 1페이지 촬영 가이드")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(palette.amber)
                        }
                        Spacer()
                        Button("닫기") { dismiss() }
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(palette.amber)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: 5).fill(Color(hex: 0x1B1C1F)))
                    }

                    Text(ProGuideCheatSheet.introNote)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundColor(palette.lcdBright.opacity(0.9))
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Color(hex: 0x16181A)))
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(palette.amber.opacity(0.45), lineWidth: 1))

                    ForEach(ProCheatSheetCategory.allCases) { category in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 5) {
                                Image(systemName: category.symbolName)
                                    .font(.system(size: 11, weight: .bold))
                                Text(category.title)
                                    .font(.system(size: 11, weight: .heavy, design: .monospaced))
                            }
                            .foregroundColor(palette.amber)

                            ForEach(ProGuideCheatSheet.items(for: category)) { item in
                                HStack(alignment: .top, spacing: 8) {
                                    Text(item.value)
                                        .font(.system(size: 11, weight: .black, design: .monospaced))
                                        .foregroundColor(palette.lcdBright)
                                        .frame(width: 62, alignment: .leading)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(item.title)
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundColor(palette.paperWhite)
                                        Text(item.explanation)
                                            .font(.system(size: 10.5, weight: .medium))
                                            .foregroundColor(palette.textDim)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                }
                                .padding(8)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(RoundedRectangle(cornerRadius: 6).fill(Color(hex: 0x131416)))
                            }
                        }
                    }
                }
                .padding(16)
            }
        }
        .preferredColorScheme(.dark)
    }
}

#if DEBUG
// MARK: - Brand Skin Views (v2 DSLR brand skin)

/// 브랜드별 바디 스킨 배경 — 가죽 페블 패턴 · 브러시드 메탈 · 시그니처 스트라이프
struct BrandSkinBackground: View {
    let palette: RetroPalette

    var body: some View {
        let skin = palette.theme.bodySkin
        ZStack(alignment: .top) {
            LinearGradient(colors: skinColors(skin), startPoint: .top, endPoint: .bottom)
            if skin.usesLeatherTexture {
                Canvas { context, size in
                    let step: CGFloat = 7
                    let r: CGFloat = 1.4
                    var row = 0
                    var y: CGFloat = step * 0.5
                    while y < size.height + step {
                        var x: CGFloat = row % 2 == 0 ? step * 0.5 : step
                        while x < size.width + step {
                            let hiRect = CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)
                            context.fill(Path(ellipseIn: hiRect), with: .color(Color.white.opacity(0.055)))
                            let loRect = CGRect(x: x + step * 0.5 - r, y: y + step * 0.5 - r, width: r * 2, height: r * 2)
                            context.fill(Path(ellipseIn: loRect), with: .color(Color.black.opacity(0.36)))
                            x += step
                        }
                        y += step * 0.86
                        row += 1
                    }
                }
            }
            if skin.usesBrushedMetal {
                Canvas { context, size in
                    var y: CGFloat = 1
                    while y < size.height {
                        var line = Path()
                        line.move(to: CGPoint(x: 0, y: y))
                        line.addLine(to: CGPoint(x: size.width, y: y))
                        context.stroke(line, with: .color(Color.white.opacity(0.08)), lineWidth: 0.6)
                        y += 2.4
                    }
                }
            }
            BrandStripeStripView(stripe: palette.theme.stripeStyle, height: palette.theme.stripeStyle == .polaroidRainbow ? 12 : 3.5)
        }
    }

    private func skinColors(_ skin: BodySkin) -> [Color] {
        switch skin {
        case .silverChrome: return [Color(hex: 0xE7E8E4), Color(hex: 0xB2B5B2), Color(hex: 0xD8DAD6), Color(hex: 0x8C908E)]
        case .champagneTitanium: return [Color(hex: 0xE6D6AA), Color(hex: 0xB9A877), Color(hex: 0xD6C594), Color(hex: 0x8B7C52)]
        case .gunmetalTitanium: return [Color(hex: 0x4B4D4C), Color(hex: 0x2B2C2B), Color(hex: 0x3A3C3B), Color(hex: 0x171817)]
        case .ccdSilver: return [Color(hex: 0xD3DDE8), Color(hex: 0x94A6BA), Color(hex: 0xBAC9D9), Color(hex: 0x64758A)]
        case .chromeMedium: return [Color(hex: 0xDFE1DC), Color(hex: 0xA9AEA9), Color(hex: 0xCACDC8), Color(hex: 0x7D827E)]
        case .brownLeather: return [Color(hex: 0x5C3F29), Color(hex: 0x3C2818), Color(hex: 0x4C3320), Color(hex: 0x251910)]
        case .emeraldLeather: return [Color(hex: 0x1F3C33), Color(hex: 0x12261F), Color(hex: 0x1B352D), Color(hex: 0x0A1613)]
        case .goldLeather: return [Color(hex: 0x4C3C16), Color(hex: 0x2F250C), Color(hex: 0x40320F), Color(hex: 0x1B1506)]
        case .blackLeather: return [Color(hex: 0x2A2C2F), Color(hex: 0x121315), Color(hex: 0x1D1E21), Color(hex: 0x09090A)]
        }
    }
}

/// 브랜드 시그니처 스트라이프 (캐논 레드 · 니콘 옐로우 · 폴라로이드 레인보우 …)
struct BrandStripeStripView: View {
    let stripe: BrandStripe
    let height: CGFloat

    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            switch stripe {
            case .polaroidRainbow:
                let cols: [UInt32] = [0xE53935, 0xFB8C00, 0xFDD835, 0x43A047, 0x1E88E5]
                let bh = h / CGFloat(cols.count)
                for (i, hex) in cols.enumerated() {
                    context.fill(Path(CGRect(x: 0, y: CGFloat(i) * bh, width: w, height: bh + 0.6)), with: .color(Color(hex: hex)))
                }
            case .nikonYellow:
                context.fill(Path(CGRect(x: 0, y: 0, width: w, height: h * 0.56)), with: .color(Color(hex: 0xFFD400)))
                context.fill(Path(CGRect(x: 0, y: h * 0.8, width: w, height: h * 0.2)), with: .color(Color(hex: 0xFFD400).opacity(0.55)))
            case .canonRed:
                context.fill(Path(CGRect(x: 0, y: 0, width: w, height: h * 0.86)), with: .color(Color(hex: 0xE0281E)))
            case .leicaRedLine:
                context.fill(Path(CGRect(x: 0, y: 0, width: w, height: h)), with: .color(Color(hex: 0xD92B2B)))
            case .fujiEmerald:
                context.fill(Path(CGRect(x: 0, y: 0, width: w, height: h)), with: .color(Color(hex: 0x27D18F)))
            case .kodakGold:
                context.fill(Path(CGRect(x: 0, y: 0, width: w, height: h)), with: .color(Color(hex: 0xFFC928)))
            case .ccdBlue:
                context.fill(Path(CGRect(x: 0, y: 0, width: w, height: h)), with: .color(Color(hex: 0x5BC8FF)))
            case .hasselbladSilver:
                context.fill(Path(CGRect(x: 0, y: 0, width: w, height: h)), with: .color(Color(hex: 0xD8DDD6)))
            case .contaxGold:
                context.fill(Path(CGRect(x: 0, y: 0, width: w, height: h)), with: .color(Color(hex: 0xD9B761)))
            }
        }
        .frame(height: height)
        .allowsHitTesting(false)
    }
}

/// 브랜드 로고 엠블럼 (라이카 레드닷 · 캐논 레드 배지 · 니콘 옐로우 · 폴라로이드 레인보우 …)
struct BrandEmblemView: View {
    let palette: RetroPalette
    var size: CGFloat = 30

    var body: some View {
        ZStack {
            switch palette.theme {
            case .leica:
                Circle().fill(Color(hex: 0xD92B2B))
                    .overlay(Circle().stroke(Color(hex: 0x8F1B1B), lineWidth: 1))
                Text("Leica")
                    .font(.system(size: size * 0.32, weight: .black, design: .serif))
                    .italic()
                    .foregroundColor(.white)
                    .minimumScaleFactor(0.6)
            case .canon:
                RoundedRectangle(cornerRadius: 3).fill(Color(hex: 0xE0281E))
                Text("CANON")
                    .font(.system(size: size * 0.30, weight: .black, design: .monospaced))
                    .foregroundColor(.white)
                    .minimumScaleFactor(0.5)
            case .nikon:
                RoundedRectangle(cornerRadius: 3).fill(Color(hex: 0xFFD400))
                Text("Nikon")
                    .font(.system(size: size * 0.30, weight: .black, design: .serif))
                    .foregroundColor(Color(hex: 0x1B1B1B))
                    .minimumScaleFactor(0.5)
            case .fuji, .fujiX100:
                RoundedRectangle(cornerRadius: 3).fill(Color(hex: 0x27D18F))
                Text("FUJI")
                    .font(.system(size: size * 0.30, weight: .black, design: .monospaced))
                    .foregroundColor(Color(hex: 0x0E1F1A))
                    .minimumScaleFactor(0.5)
            case .kodak:
                RoundedRectangle(cornerRadius: 3).fill(Color(hex: 0xFFC928))
                Text("KODAK")
                    .font(.system(size: size * 0.26, weight: .black, design: .monospaced))
                    .foregroundColor(Color(hex: 0xD93B2B))
                    .minimumScaleFactor(0.5)
            case .retroCCD:
                RoundedRectangle(cornerRadius: 3).fill(Color(hex: 0x5BC8FF))
                Text("CCD")
                    .font(.system(size: size * 0.30, weight: .black, design: .monospaced))
                    .foregroundColor(Color(hex: 0x0B1724))
                    .minimumScaleFactor(0.5)
            case .hasselblad:
                RoundedRectangle(cornerRadius: 3).fill(Color(hex: 0xDDE0DA))
                Text("H")
                    .font(.system(size: size * 0.44, weight: .black, design: .monospaced))
                    .foregroundColor(Color(hex: 0x161816))
            case .contax:
                RoundedRectangle(cornerRadius: 3).fill(Color(hex: 0xD9B761))
                Text("CONTAX")
                    .font(.system(size: size * 0.24, weight: .black, design: .monospaced))
                    .foregroundColor(Color(hex: 0x221C0E))
                    .minimumScaleFactor(0.5)
            case .polaroid:
                VStack(spacing: 0) {
                    Rectangle().fill(Color(hex: 0xE53935))
                    Rectangle().fill(Color(hex: 0xFB8C00))
                    Rectangle().fill(Color(hex: 0xFDD835))
                    Rectangle().fill(Color(hex: 0x43A047))
                    Rectangle().fill(Color(hex: 0x1E88E5))
                }
                .clipShape(RoundedRectangle(cornerRadius: 4))
            }
        }
        .frame(width: size, height: size)
    }
}

/// 상단 LCD EV 눈금 바 (-2 .. 0 .. +2)
struct EVScaleBarView: View {
    @Environment(\.retroPalette) private var palette
    let ev: Double

    var body: some View {
        VStack(spacing: 0) {
            Canvas { context, size in
                let inset: CGFloat = 8
                let usable = max(1, size.width - inset * 2)
                let cy = size.height * 0.40
                let snapped = ExposureDial.snapped(ev)
                for stop in ExposureDial.stops {
                    let px = inset + CGFloat(ExposureDial.normalizedPosition(for: stop)) * usable
                    let isMajor = abs(stop - stop.rounded()) < 0.01
                    let isCenter = abs(stop) < 0.01
                    let active = abs(stop - snapped) < 0.17
                    let col: Color = active ? palette.lcdAmber : (isCenter ? palette.lcdAmber.opacity(0.92) : (isMajor ? palette.lcdInk.opacity(0.78) : palette.lcdInk.opacity(0.42)))
                    let th: CGFloat = isMajor ? size.height * 0.46 : size.height * 0.28
                    var path = Path()
                    path.move(to: CGPoint(x: px, y: cy - th / 2))
                    path.addLine(to: CGPoint(x: px, y: cy + th / 2))
                    context.stroke(path, with: .color(col), style: StrokeStyle(lineWidth: isMajor ? 1.9 : 1.1, lineCap: .round))
                }
                let ix = inset + CGFloat(ExposureDial.normalizedPosition(for: ev)) * usable
                var tri = Path()
                tri.move(to: CGPoint(x: ix - 4, y: size.height - 0.5))
                tri.addLine(to: CGPoint(x: ix + 4, y: size.height - 0.5))
                tri.addLine(to: CGPoint(x: ix, y: size.height - 5))
                tri.closeSubpath()
                context.fill(tri, with: .color(palette.lcdAmber))
            }
            .frame(height: 9)
            HStack(spacing: 0) {
                ForEach(["-2", "-1", "0", "+1", "+2"], id: \.self) { label in
                    Text(label)
                        .font(.system(size: 6.5, weight: .bold, design: .monospaced))
                        .foregroundColor(label == "0" && abs(ev) < 0.01 ? palette.lcdAmber : palette.lcdDim)
                    if label != "+2" { Spacer(minLength: 0) }
                }
            }
            .padding(.horizontal, 4)
        }
        .allowsHitTesting(false)
    }
}

/// 하단 데크 상판 모델 플레이트 (LEICA M6 · CANON AE-1 · NIKON FM2 …) + 시그니처 스트라이프
struct BrandDeckHeaderView: View {
    @Environment(\.retroPalette) private var palette

    var body: some View {
        VStack(spacing: 3) {
            HStack(spacing: 6) {
                BrandEmblemView(palette: palette, size: 22)
                VStack(alignment: .leading, spacing: 0) {
                    Text(palette.theme.modelBadge)
                        .font(.system(size: 11, weight: .black, design: .monospaced))
                        .foregroundColor(palette.plateText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text(palette.theme.plateSubtitle)
                        .font(.system(size: 6, weight: .bold, design: .monospaced))
                        .tracking(0.5)
                        .foregroundColor(palette.plateText.opacity(0.72))
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 2)
            BrandStripeStripView(stripe: palette.theme.stripeStyle, height: palette.theme.stripeStyle == .polaroidRainbow ? 9 : 3)
                .clipShape(RoundedRectangle(cornerRadius: 2))
        }
    }
}

/// 데크 빠른 전환: 4컷 포토부스 · 캠코더(PHOTO/VIDEO)
struct DeckQuickActionRow: View {
    @Environment(\.retroPalette) private var palette
    @ObservedObject var camera: CameraManager
    let onOpenBooth: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            DeckQuickChip(title: "▦ 4컷", active: false, accent: palette.amber, action: onOpenBooth)
            DeckQuickChip(
                title: camera.settings.captureMode == .video ? "● CAM" : "▶ PHOTO",
                active: camera.settings.captureMode == .video,
                accent: Color(hex: 0xFF3B30)
            ) {
                guard !camera.isRecording else { return }
                camera.settings.captureMode = camera.settings.captureMode == .video ? .photo : .video
            }
            Spacer(minLength: 0)
        }
    }
}

struct DeckQuickChip: View {
    @Environment(\.retroPalette) private var palette
    let title: String
    let active: Bool
    let accent: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 9, weight: .black, design: .monospaced))
                .foregroundColor(active ? palette.bodyBlack : palette.lcdBright)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    RoundedRectangle(cornerRadius: 5)
                        .fill(active ? accent : Color(hex: 0x1B1C1F))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 5)
                        .stroke(active ? Color.clear : accent.opacity(0.55), lineWidth: 0.8)
                )
        }
        .buttonStyle(.plain)
    }
}

/// 브랜드별 뷰파인더 프레임 가이드 (v2 브랜드 스킨: 라이카 측거창 · 캐논 AE-1 LED 스케일 · 니콘 스플릿 · 후지/코닥/CCD/콘탁스 코너 · 폴라로이드 1:1)
struct BrandFinderGuideView: View {
    @Environment(\.retroPalette) private var palette
    let settings: RetroSettings

    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            switch palette.theme.finderGuide {
            case .leicaRangefinder:
                let r = min(w, h) * 0.115
                let rect = CGRect(x: w / 2 - r, y: h / 2 - r, width: r * 2, height: r * 2)
                context.fill(Path(ellipseIn: rect), with: .color(Color.black.opacity(0.30)))
                context.stroke(Path(ellipseIn: rect), with: .color(Color.white.opacity(0.72)), lineWidth: 1.2)
                var split = Path()
                split.move(to: CGPoint(x: w / 2 - r * 0.96, y: h / 2 - r * 0.22))
                split.addLine(to: CGPoint(x: w / 2 + r * 0.96, y: h / 2 - r * 0.22))
                context.stroke(split, with: .color(Color.white.opacity(0.5)), lineWidth: 1)

            case .canonAeScale:
                let colRect = CGRect(x: w - 40, y: h * 0.18, width: 34, height: h * 0.64)
                context.fill(Path(roundedRect: colRect, cornerRadius: 3), with: .color(Color.black.opacity(0.55)))
                for i in 0..<11 {
                    let y = h * 0.22 + (h * 0.56) * CGFloat(i) / 10
                    let dotRect = CGRect(x: w - 20, y: y - 2, width: 4, height: 4)
                    context.fill(Path(ellipseIn: dotRect), with: .color(i == 5 ? Color(hex: 0xFF3B30) : Color(hex: 0xFF6B5E).opacity(0.45)))
                }

            case .nikonSplitMeter:
                let inset = min(w, h) * 0.09
                let arm = min(w, h) * 0.085
                var path = Path()
                path.move(to: CGPoint(x: inset, y: inset + arm)); path.addLine(to: CGPoint(x: inset, y: inset)); path.addLine(to: CGPoint(x: inset + arm, y: inset))
                path.move(to: CGPoint(x: w - inset - arm, y: inset)); path.addLine(to: CGPoint(x: w - inset, y: inset)); path.addLine(to: CGPoint(x: w - inset, y: inset + arm))
                path.move(to: CGPoint(x: w - inset, y: h - inset - arm)); path.addLine(to: CGPoint(x: w - inset, y: h - inset)); path.addLine(to: CGPoint(x: w - inset - arm, y: h - inset))
                path.move(to: CGPoint(x: inset + arm, y: h - inset)); path.addLine(to: CGPoint(x: inset, y: h - inset)); path.addLine(to: CGPoint(x: inset, y: h - inset - arm))
                context.stroke(path, with: .color(Color.white.opacity(0.88)), style: StrokeStyle(lineWidth: 1.7, lineCap: .square, lineJoin: .miter))
                let r = min(w, h) * 0.06
                let centerRect = CGRect(x: w / 2 - r, y: h / 2 - r, width: r * 2, height: r * 2)
                context.fill(Path(ellipseIn: centerRect), with: .color(Color.black.opacity(0.28)))
                context.stroke(Path(ellipseIn: centerRect), with: .color(Color.white.opacity(0.78)), lineWidth: 1.2)
                var line = Path()
                line.move(to: CGPoint(x: w / 2 - r, y: h / 2)); line.addLine(to: CGPoint(x: w / 2 + r, y: h / 2))
                context.stroke(line, with: .color(Color.white.opacity(0.78)), lineWidth: 1.1)
                let mx = w - 22
                var meter = Path()
                meter.move(to: CGPoint(x: mx, y: h * 0.32)); meter.addLine(to: CGPoint(x: mx, y: h * 0.68))
                context.stroke(meter, with: .color(Color.white.opacity(0.75)), lineWidth: 1.2)

            case .fujiX100Frame, .kodakFrame, .ccdFrame, .contaxFrame:
                let accent: Color
                switch palette.theme.finderGuide {
                case .fujiX100Frame: accent = Color(hex: 0x27D18F)
                case .kodakFrame: accent = Color(hex: 0xFFC928)
                case .ccdFrame: accent = Color(hex: 0x5BC8FF)
                default: accent = Color(hex: 0xD9B761)
                }
                let inset: CGFloat = 12
                let arm = min(w, h) * 0.12
                var path = Path()
                path.move(to: CGPoint(x: inset, y: inset + arm)); path.addLine(to: CGPoint(x: inset, y: inset)); path.addLine(to: CGPoint(x: inset + arm, y: inset))
                path.move(to: CGPoint(x: w - inset - arm, y: inset)); path.addLine(to: CGPoint(x: w - inset, y: inset)); path.addLine(to: CGPoint(x: w - inset, y: inset + arm))
                path.move(to: CGPoint(x: w - inset, y: h - inset - arm)); path.addLine(to: CGPoint(x: w - inset, y: h - inset)); path.addLine(to: CGPoint(x: w - inset - arm, y: h - inset))
                path.move(to: CGPoint(x: inset + arm, y: h - inset)); path.addLine(to: CGPoint(x: inset, y: h - inset)); path.addLine(to: CGPoint(x: inset, y: h - inset - arm))
                context.stroke(path, with: .color(accent.opacity(0.95)), style: StrokeStyle(lineWidth: 2, lineCap: .square, lineJoin: .miter))
                let frameRect = CGRect(x: inset, y: inset, width: w - inset * 2, height: h - inset * 2)
                context.stroke(Path(frameRect), with: .color(accent.opacity(0.42)), lineWidth: 0.8)

            case .polaroidSquare:
                let side = min(w, h) * 0.86
                let rect = CGRect(x: (w - side) / 2, y: (h - side) / 2, width: side, height: side)
                context.stroke(Path(roundedRect: rect, cornerRadius: 16), with: .color(Color.white.opacity(0.85)), lineWidth: 2.2)

            case .hasselbladWaistLevel:
                break
            }
        }
        .allowsHitTesting(false)
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .previewDevice("iPhone 15")
        ContentView()
            .previewDevice("iPhone 15")
            .previewInterfaceOrientation(.landscapeLeft)
    }
}
#endif
