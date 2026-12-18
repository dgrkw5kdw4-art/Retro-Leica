import Foundation
import Combine
import AVFoundation
import CoreMedia
import CoreVideo
import QuartzCore
import UIKit
import Photos

extension CameraPosition {
    var avPosition: AVCaptureDevice.Position {
        switch self {
        case .back: return .back
        case .front: return .front
        }
    }
}

extension FlashMode {
    var avFlashMode: AVCaptureDevice.FlashMode {
        switch self {
        case .auto: return .auto
        case .on: return .on
        case .off: return .off
        }
    }
}

extension InterfaceOrientation {
    init(interfaceOrientation: UIInterfaceOrientation) {
        switch interfaceOrientation {
        case .landscapeLeft: self = .landscapeLeft
        case .landscapeRight: self = .landscapeRight
        default: self = .portrait
        }
    }
}

/// AVFoundation 카메라 세션 + 실시간 CoreImage 프리뷰 + 촬영/저장/갤러리 가져오기를 담당한다.
final class CameraManager: NSObject, ObservableObject {

    @Published var settings = RetroSettings() {
        didSet { settingsDidChange(from: oldValue) }
    }
    @Published var previewImage: UIImage?
    @Published var lastPhoto: UIImage?
    @Published var countdownRemaining: Int?
    @Published var focusPoint: CGPoint?
    @Published var permissionDenied = false
    @Published var cameraUnavailable = false
    @Published var statusMessage: String?
    @Published var isProcessing = false
    /// 빈티지 캠코더 녹화 상태
    @Published var isRecording = false
    @Published var recordingElapsed: TimeInterval = 0
    /// 녹화 후처리(필름 색감·90s 오버레이·사진첩 저장) 진행 중
    @Published var isProcessingVideo = false
    /// 실시간 센서 판독값 (device.iso / device.exposureDuration) — 상단 LCD 실시간 표시용
    @Published var liveExposure: LiveExposureReading?
    /// 프리뷰 프레임에서 계산한 32빈 휘도 히스토그램
    @Published var histogram: LuminanceHistogram?
    /// 현재 활성 기기(24mm 메인)가 실제 물리 가변 조리개 제어를 지원하는지 여부
    @Published var physicalApertureSupported = false
    /// 기기가 노출한 실제 물리 조리개 스톱 목록
    @Published var supportedPhysicalApertures: [PhysicalAperture] = []
    /// 활성 포맷이 지원하는 최대 해상도 (MP)
    @Published var maxPhotoMegapixels: Double = 12
    /// 현재 기기에서 선택 가능한 광학 줌 단계
    @Published var availableZoomLevels: [OpticalZoomLevel] = OpticalZoomLevel.allCases

    private let session = AVCaptureSession()
    private let sessionQueue = DispatchQueue(label: "com.retroleicacam.session")
    private let videoQueue = DispatchQueue(label: "com.retroleicacam.video", qos: .userInitiated)
    private let photoQueue = DispatchQueue(label: "com.retroleicacam.photo", qos: .userInitiated)
    private let photoOutput = AVCapturePhotoOutput()
    private let videoOutput = AVCaptureVideoDataOutput()
    private let movieOutput = AVCaptureMovieFileOutput()
    private let engine = RetroFilterEngine.shared
    private let soundEngine = ShutterSoundEngine.shared
    private let locationStampProvider = LocationStampProvider.shared

    private var audioInput: AVCaptureDeviceInput?
    private var recordingTimer: Timer?
    private var recordingSettings: RetroSettings?
    private var recordingTimestamp: Date?
    private var isMovieRecording = false

    private var isConfigured = false
    private var isSessionRunning = false
    private var currentInput: AVCaptureDeviceInput?
    private var activeDevice: AVCaptureDevice?
    private var isRenderingFrame = false
    private var lastPreviewTimestamp: CFTimeInterval = 0
    private let previewInterval: CFTimeInterval = 1.0 / 24.0
    private var lastExposurePollTimestamp: CFTimeInterval = 0
    private let exposurePollInterval: CFTimeInterval = 0.2

    private let capabilityLock = NSLock()
    private var physicalApertureSupportedStorage = false
    private var maxPhotoMegapixelsStorage: Double = 12

    private var pendingPhotoSettings: RetroSettings?
    private var pendingPhotoTimestamp: Date?
    private var countdownWorkItem: DispatchWorkItem?
    private var countdownToken = UUID()
    private var statusClearItem: DispatchWorkItem?
    private var orientationObserver: NSObjectProtocol?

    private let snapshotLock = NSLock()
    private var snapshotStorage = RetroSettings()

    private let orientationLock = NSLock()
    private var orientationStorage: InterfaceOrientation = .portrait

    private let focusPointLock = NSLock()
    private var focusPointStorage: CGPoint?

    deinit {
        if let observer = orientationObserver {
            NotificationCenter.default.removeObserver(observer)
        }
        recordingTimer?.invalidate()
    }

    // MARK: - Thread-safe snapshots

    var currentSettingsSnapshot: RetroSettings {
        snapshotLock.lock()
        defer { snapshotLock.unlock() }
        return snapshotStorage
    }

    var currentInterfaceOrientation: InterfaceOrientation {
        orientationLock.lock()
        defer { orientationLock.unlock() }
        return orientationStorage
    }

    /// 탭한 초점 포인트(뷰 정규화 좌표)의 스레드 안전 스냅샷 — nil이면 중앙(0.5, 0.5).
    var currentFocusPointSnapshot: CGPoint? {
        focusPointLock.lock()
        defer { focusPointLock.unlock() }
        return focusPointStorage
    }

    private func storeFocusPoint(_ point: CGPoint?) {
        focusPointLock.lock()
        focusPointStorage = point
        focusPointLock.unlock()
    }

    private var currentPhysicalApertureSupported: Bool {
        capabilityLock.lock()
        defer { capabilityLock.unlock() }
        return physicalApertureSupportedStorage
    }

    private func settingsDidChange(from oldValue: RetroSettings) {
        snapshotLock.lock()
        snapshotStorage = settings
        snapshotLock.unlock()

        if abs(oldValue.exposureEV - settings.exposureEV) > 0.0001 {
            let ev = settings.exposureEV
            sessionQueue.async { [weak self] in
                self?.applyExposureBias(ev)
            }
        }
        if oldValue.cameraPosition != settings.cameraPosition {
            let position = settings.cameraPosition
            let ev = settings.exposureEV
            let orientation = currentInterfaceOrientation
            sessionQueue.async { [weak self] in
                self?.reconfigureInput(position: position, exposureEV: ev, orientation: orientation)
            }
        }
        if oldValue.torch != settings.torch {
            sessionQueue.async { [weak self] in
                self?.applyTorch()
            }
        }
        // iPhone 18 Pro 하드웨어 스펙: 광학 줌 전환
        if oldValue.zoomLevel != settings.zoomLevel {
            let level = settings.zoomLevel
            sessionQueue.async { [weak self] in
                self?.applyZoom(level)
            }
            applyPhysicalApertureFallbackIfNeeded()
        }
        // 물리 가변 조리개 선택/폴백
        if oldValue.physicalAperture != settings.physicalAperture {
            applyPhysicalApertureFallbackIfNeeded()
            sessionQueue.async { [weak self] in
                self?.applyExposureControl()
            }
        }
        // 수동 노출(AUTO / M) · 셔터스피드 · ISO
        if oldValue.exposureMode != settings.exposureMode
            || abs(oldValue.manualShutterSeconds - settings.manualShutterSeconds) > 1e-9
            || abs(oldValue.manualISO - settings.manualISO) > 0.0001 {
            sessionQueue.async { [weak self] in
                self?.applyExposureControl()
            }
        }
        // 고해상도 촬영 (12MP / 24MP / 48MP)
        if oldValue.photoResolution != settings.photoResolution {
            sessionQueue.async { [weak self] in
                self?.applyPhotoResolution()
            }
        }
        // PHOTO ↔ VIDEO 촬영 모드 전환
        if oldValue.captureMode != settings.captureMode {
            let mode = settings.captureMode
            sessionQueue.async { [weak self] in
                self?.applyCaptureMode(mode)
            }
        }
        // 다이얼/필터/줌/조리개 등 조작 변경 시 기계식 클릭 틱 + 햅틱
        if didChangeDialOrFilterControls(from: oldValue) {
            soundEngine.playDialClickWithHaptic(enabled: settings.soundEffectsEnabled)
        }
        // 장소 각인 옵션을 켜면 현재 위치의 짧은 지역명을 갱신한다.
        if !oldValue.locationStampEnabled && settings.locationStampEnabled {
            refreshLocationIfNeeded(force: true)
        }
    }

    /// 촬영 장소 각인 옵션이 켜져 있을 때 현재 위치의 짧은 지역명을 비동기로 갱신한다.
    /// 위치 권한이 없거나 조회에 실패해도 조용히 지나가며 촬영/저장을 막지 않는다.
    func refreshLocationIfNeeded(force: Bool = false) {
        guard settings.locationStampEnabled else { return }
        locationStampProvider.requestCurrentPlace(force: force) { [weak self] label in
            guard let self, let label, !label.isEmpty else { return }
            DispatchQueue.main.async {
                if self.settings.locationLabel != label {
                    self.settings.locationLabel = label
                }
            }
        }
    }

    /// 다이얼/필터/줌/조리개/노출 등 사용자 조작으로 간주하는 설정 변경 여부.
    /// (카메라 전면/후면 전환·사운드 토글 자체는 제외하고 별도로 처리한다.)
    private func didChangeDialOrFilterControls(from oldValue: RetroSettings) -> Bool {
        oldValue.bodyMode != settings.bodyMode
            || oldValue.leicaPreset != settings.leicaPreset
            || oldValue.ccdPreset != settings.ccdPreset
            || oldValue.canonPreset != settings.canonPreset
            || oldValue.nikonPreset != settings.nikonPreset
            || oldValue.fujiPreset != settings.fujiPreset
            || oldValue.focalLength != settings.focalLength
            || oldValue.aspectRatio != settings.aspectRatio
            || abs(oldValue.exposureEV - settings.exposureEV) > 0.0001
            || oldValue.flashMode != settings.flashMode
            || oldValue.timer != settings.timer
            || oldValue.torch != settings.torch
            || oldValue.apertureBlur != settings.apertureBlur
            || oldValue.physicalAperture != settings.physicalAperture
            || oldValue.zoomLevel != settings.zoomLevel
            || oldValue.photoResolution != settings.photoResolution
            || oldValue.exposureMode != settings.exposureMode
            || abs(oldValue.manualShutterSeconds - settings.manualShutterSeconds) > 1e-9
            || abs(oldValue.manualISO - settings.manualISO) > 0.0001
            || abs(oldValue.ccdGrainStrength - settings.ccdGrainStrength) > 0.0001
            || abs(oldValue.ccdVignetteStrength - settings.ccdVignetteStrength) > 0.0001
            || oldValue.ccdDateStampYearStyle != settings.ccdDateStampYearStyle
            || oldValue.captureMode != settings.captureMode
            || oldValue.leicaWatermarkEnabled != settings.leicaWatermarkEnabled
            || oldValue.leicaFrameLinesEnabled != settings.leicaFrameLinesEnabled
            || oldValue.leicaGridEnabled != settings.leicaGridEnabled
            || oldValue.leicaHorizonEnabled != settings.leicaHorizonEnabled
            || oldValue.ccdDateStampEnabled != settings.ccdDateStampEnabled
            || oldValue.polaroidFrameEnabled != settings.polaroidFrameEnabled
            || oldValue.camcorderOverlayEnabled != settings.camcorderOverlayEnabled
            || oldValue.histogramEnabled != settings.histogramEnabled
    }

    /// Q 퀵메뉴에서 사운드를 ON으로 전환했을 때 미리듣기 클릭을 재생한다.
    func playSoundTogglePreview() {
        guard settings.soundEffectsEnabled else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        soundEngine.playTogglePreview(enabled: true)
    }

    /// 물리 조리개를 지원하지 않는 렌즈/기기(예: 1x 외 줌, 전면 카메라, 구형 아이폰)에서는
    /// 선택한 물리 조리개에 맞는 소프트웨어 보케(SIM)로 자동 폴백한다.
    private func applyPhysicalApertureFallbackIfNeeded() {
        let snapshot = settings
        guard snapshot.physicalAperture != .auto else { return }
        let effectiveSupport = currentPhysicalApertureSupported
            && snapshot.zoomLevel.supportsPhysicalVariableAperture
            && snapshot.cameraPosition == .back
        guard !effectiveSupport else { return }
        let fallback = snapshot.physicalAperture.suggestedBokehFallback
        guard snapshot.apertureBlur != fallback else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self, self.settings.apertureBlur != fallback else { return }
            self.settings.apertureBlur = fallback
        }
    }

    // MARK: - Lifecycle

    func start() {
        registerOrientationObserver()
        syncInterfaceOrientation()
        refreshLocationIfNeeded()

        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            configureAndStart()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    guard let self else { return }
                    if granted {
                        self.configureAndStart()
                    } else {
                        self.permissionDenied = true
                    }
                }
            }
        default:
            permissionDenied = true
        }
    }

    func stop() {
        cancelCountdown()
        if isRecording || isMovieRecording {
            stopRecording()
        }
        sessionQueue.async { [weak self] in
            guard let self, self.isSessionRunning else { return }
            // 화면을 떠날 때는 지속광 라이트를 반드시 끈다.
            self.setTorchMode(false)
            self.session.stopRunning()
            self.isSessionRunning = false
        }
    }

    private func configureAndStart() {
        snapshotLock.lock()
        snapshotStorage = settings
        let position = settings.cameraPosition
        let ev = settings.exposureEV
        snapshotLock.unlock()
        let orientation = currentInterfaceOrientation

        sessionQueue.async { [weak self] in
            guard let self else { return }
            if !self.isConfigured {
                self.configureSession(position: position, orientation: orientation, exposureEV: ev)
                self.isConfigured = true
            }
            if !self.session.isRunning {
                self.session.startRunning()
                self.isSessionRunning = true
            }
            self.applyConnectionRotation(orientation)
            self.applyExposureBias(ev)
            self.applyTorch()
            if self.currentSettingsSnapshot.captureMode == .video {
                self.applyCaptureMode(.video)
            }
        }
    }

    // MARK: - Orientation Sync (Portrait / Landscape)

    private func registerOrientationObserver() {
        guard orientationObserver == nil else { return }
        UIDevice.current.beginGeneratingDeviceOrientationNotifications()
        orientationObserver = NotificationCenter.default.addObserver(
            forName: UIDevice.orientationDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.syncInterfaceOrientation()
        }
    }

    /// 현재 활성 윈도우 씬의 인터페이스 방향을 읽어 캡처 연결 회전각에 반영한다.
    func syncInterfaceOrientation() {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first
        let orientation = scene.map { InterfaceOrientation(interfaceOrientation: $0.interfaceOrientation) } ?? .portrait
        setInterfaceOrientation(orientation)
    }

    func setInterfaceOrientation(_ orientation: InterfaceOrientation) {
        orientationLock.lock()
        let changed = orientationStorage != orientation
        orientationStorage = orientation
        orientationLock.unlock()
        guard changed else { return }
        sessionQueue.async { [weak self] in
            self?.applyConnectionRotation(orientation)
        }
    }

    private func applyConnectionRotation(_ orientation: InterfaceOrientation) {
        let connections = [
            photoOutput.connection(with: .video),
            videoOutput.connection(with: .video),
            movieOutput.connection(with: .video)
        ].compactMap { $0 }
        for connection in connections {
            applyRotation(orientation, to: connection)
        }
    }

    private func applyRotation(_ orientation: InterfaceOrientation, to connection: AVCaptureConnection) {
        if #available(iOS 17.0, *) {
            let angle = CGFloat(orientation.videoRotationAngle)
            if connection.isVideoRotationAngleSupported(angle) {
                connection.videoRotationAngle = angle
                return
            }
        }
        if connection.isVideoOrientationSupported,
           let videoOrientation = AVCaptureVideoOrientation(rawValue: orientation.captureVideoOrientationRawValue) {
            connection.videoOrientation = videoOrientation
        }
    }

    // MARK: - Session Configuration

    private static func makeDevice(position: AVCaptureDevice.Position) -> AVCaptureDevice? {
        // 멀티 렌즈(0.5x Ultra Wide ~ 4x/8x Telephoto)를 한 세션에서 전환할 수 있도록
        // 후면은 Triple → DualWide → Dual → WideAngle 순으로 우선 탐색한다.
        let types: [AVCaptureDevice.DeviceType] = position == .front
            ? [.builtInTrueDepthCamera, .builtInWideAngleCamera]
            : [.builtInTripleCamera, .builtInDualWideCamera, .builtInDualCamera, .builtInWideAngleCamera]
        let discovery = AVCaptureDevice.DiscoverySession(deviceTypes: types, mediaType: .video, position: position)
        for type in types {
            if let device = discovery.devices.first(where: { $0.deviceType == type }) {
                return device
            }
        }
        if let first = discovery.devices.first {
            return first
        }
        return AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position)
    }

    private func configureSession(position: CameraPosition, orientation: InterfaceOrientation, exposureEV: Double) {
        session.beginConfiguration()
        session.sessionPreset = .photo

        guard let device = Self.makeDevice(position: position.avPosition),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else {
            session.commitConfiguration()
            DispatchQueue.main.async { self.cameraUnavailable = true }
            return
        }
        session.addInput(input)
        currentInput = input
        activeDevice = device

        if !session.outputs.contains(photoOutput), session.canAddOutput(photoOutput) {
            session.addOutput(photoOutput)
        }
        // 활성 기기의 물리 조리개 · 최대 해상도 · 광학 줌 범위를 탐색한다.
        probeCapabilities(for: device)
        // 아웃포커싱 보케용 깊이 데이터: 지원되는 기기·렌즈일 때만 안전하게 활성화한다.
        if session.outputs.contains(photoOutput) {
            if photoOutput.isDepthDataDeliverySupported {
                photoOutput.isDepthDataDeliveryEnabled = true
            } else {
                photoOutput.isDepthDataDeliveryEnabled = false
            }
        }
        if !session.outputs.contains(videoOutput), session.canAddOutput(videoOutput) {
            videoOutput.alwaysDiscardsLateVideoFrames = true
            videoOutput.videoSettings = [
                kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA)
            ]
            videoOutput.setSampleBufferDelegate(self, queue: videoQueue)
            session.addOutput(videoOutput)
        }
        // 빈티지 캠코더 동영상 녹화 출력(오디오 입력은 VIDEO 모드 진입 시 추가)
        if !session.outputs.contains(movieOutput), session.canAddOutput(movieOutput) {
            session.addOutput(movieOutput)
        }

        configureConnections(position: position, orientation: orientation)
        session.commitConfiguration()

        DispatchQueue.main.async { self.cameraUnavailable = false }
        applyExposureBias(exposureEV)
        applyDeviceHardwareSettings()
    }

    private func configureConnections(position: CameraPosition, orientation: InterfaceOrientation) {
        let isFront = position == .front
        let connections = [
            photoOutput.connection(with: .video),
            videoOutput.connection(with: .video),
            movieOutput.connection(with: .video)
        ].compactMap { $0 }
        for connection in connections {
            if connection.isVideoMirroringSupported {
                connection.automaticallyAdjustsVideoMirroring = false
                connection.isVideoMirrored = isFront
            }
            applyRotation(orientation, to: connection)
        }
    }

    private func reconfigureInput(position: CameraPosition, exposureEV: Double, orientation: InterfaceOrientation) {
        // 녹화 중에는 입력/세션 구성을 바꿀 수 없다.
        guard !isMovieRecording else { return }
        session.beginConfiguration()
        if let currentInput = currentInput {
            session.removeInput(currentInput)
            self.currentInput = nil
        }
        if let device = Self.makeDevice(position: position.avPosition),
           let input = try? AVCaptureDeviceInput(device: device),
           session.canAddInput(input) {
            session.addInput(input)
            currentInput = input
            activeDevice = device
            configureConnections(position: position, orientation: orientation)
            DispatchQueue.main.async { self.cameraUnavailable = false }
        } else if let device = Self.makeDevice(position: position == .front ? .back : .front),
                  let input = try? AVCaptureDeviceInput(device: device),
                  session.canAddInput(input) {
            // 요청한 카메라를 열지 못하면 반대쪽으로 복구한다.
            session.addInput(input)
            currentInput = input
            activeDevice = device
            let fallbackPosition: CameraPosition = position == .front ? .back : .front
            configureConnections(position: fallbackPosition, orientation: orientation)
            DispatchQueue.main.async {
                self.cameraUnavailable = true
                self.settings.cameraPosition = fallbackPosition
            }
        }
        // 입력(전·후면 카메라)이 바뀌면 깊이 데이터 지원 여부도 다시 확인해 안전하게 맞춘다.
        if session.outputs.contains(photoOutput) {
            if photoOutput.isDepthDataDeliverySupported {
                photoOutput.isDepthDataDeliveryEnabled = true
            } else {
                photoOutput.isDepthDataDeliveryEnabled = false
            }
        }
        if let device = activeDevice {
            probeCapabilities(for: device)
        }
        session.commitConfiguration()
        applyExposureBias(exposureEV)
        // 전·후면 카메라 전환 후 유효 토치 상태를 다시 적용한다(전면이면 자동 off).
        applyTorch()
        applyDeviceHardwareSettings()
        // 전면/다른 렌즈로 바뀌어 물리 조리개를 못 쓰게 되면 소프트웨어 보케(SIM)로 폴백한다.
        DispatchQueue.main.async { [weak self] in
            self?.applyPhysicalApertureFallbackIfNeeded()
        }
    }

    // MARK: - iPhone 18 Pro Hardware (Variable Aperture · Zoom · High-Res · Manual Exposure)

    /// 활성 기기의 물리 조리개 지원 여부·지원 조리개 스톱·최대 해상도·광학 줌 범위를 탐색한다.
    /// 반드시 sessionQueue에서 호출한다.
    private func probeCapabilities(for device: AVCaptureDevice) {
        let isBack = device.position == .back
        let apertureSupported = isBack && PhysicalApertureBridge.isSupported(by: device)
        let apertureStops = apertureSupported ? PhysicalApertureBridge.availableApertures(on: device) : []

        let supportedDimensions = Self.photoDimensions(from: device.activeFormat.supportedMaxPhotoDimensions)
        let maxMP = supportedDimensions.map { $0.megapixels }.max() ?? 12

        let minZoom = Double(device.minAvailableVideoZoomFactor)
        let maxZoom = Double(device.maxAvailableVideoZoomFactor)
        let levels = OpticalZoomLevel.availableLevels(minZoom: minZoom, maxZoom: maxZoom)

        capabilityLock.lock()
        physicalApertureSupportedStorage = apertureSupported
        maxPhotoMegapixelsStorage = maxMP
        capabilityLock.unlock()

        DispatchQueue.main.async {
            self.physicalApertureSupported = apertureSupported
            self.supportedPhysicalApertures = apertureStops
            self.maxPhotoMegapixels = maxMP
            self.availableZoomLevels = levels.isEmpty ? [.x1] : levels
        }
    }

    private static func photoDimensions(from dimensions: [CMVideoDimensions]) -> [PhotoDimensions] {
        dimensions.map { PhotoDimensions(width: Int($0.width), height: Int($0.height)) }
    }

    /// 세션 구성/전환 직후 광학 줌·노출/조리개·해상도 설정을 현재 설정값으로 다시 적용한다.
    private func applyDeviceHardwareSettings() {
        let snapshot = currentSettingsSnapshot
        applyZoom(snapshot.zoomLevel)
        applyExposureControl()
        applyPhotoResolution()
    }

    /// 선택한 광학 줌 단계를 `videoZoomFactor`로 적용한다.
    /// 가상 멀티카메라의 광학 전환 지점(`virtualDeviceSwitchOverVideoZoomFactors`)에 가까우면 그 지점으로 스냅한다.
    private func applyZoom(_ level: OpticalZoomLevel) {
        guard let device = activeDevice else { return }
        let minZoom = Double(device.minAvailableVideoZoomFactor)
        let maxZoom = Double(device.maxAvailableVideoZoomFactor)
        let switchFactors = device.virtualDeviceSwitchOverVideoZoomFactors.map { $0.doubleValue }
        let target = OpticalZoomMapping.resolvedZoomFactor(
            for: level,
            switchOverFactors: switchFactors,
            minZoom: minZoom,
            maxZoom: maxZoom
        )
        guard device.videoZoomFactor != CGFloat(target) else { return }
        do {
            try device.lockForConfiguration()
            device.videoZoomFactor = CGFloat(target)
            device.unlockForConfiguration()
        } catch {
            // 시뮬레이터/일부 기기에서는 줌 제어를 지원하지 않을 수 있으므로 무시한다.
        }
    }

    /// 수동 노출(AUTO / M)과 물리 가변 조리개를 적용한다.
    /// - 물리 조리개가 지원되고 선택돼 있으면 iOS 27 셀렉터(`setExposureModeCustomWithDuration:iso:lensAperture:completionHandler:`)를
    ///   런타임 브리지로 호출한다(미지원 기기에서는 표준 `setExposureModeCustom(duration:iso:)`로 폴백).
    private func applyExposureControl() {
        guard let device = activeDevice else { return }
        let snapshot = currentSettingsSnapshot
        let isManual = snapshot.exposureMode == .manual
        let physical = snapshot.physicalAperture
        let physicalEffective = currentPhysicalApertureSupported
            && physical != .auto
            && snapshot.zoomLevel.supportsPhysicalVariableAperture
            && snapshot.cameraPosition == .back

        do {
            try device.lockForConfiguration()
        } catch {
            return
        }

        // 1) AUTO 노출 + AUTO 조리개 → 연속 자동 노출
        if !isManual && !physicalEffective {
            if device.isExposureModeSupported(.continuousAutoExposure) {
                device.exposureMode = .continuousAutoExposure
            }
            device.unlockForConfiguration()
            return
        }

        // 2) 목표 셔터스피드 / ISO (자동 노출에서 물리 조리개만 고정할 때는 현재 센서값을 유지)
        let durationSeconds: Double
        let isoValue: Float
        if isManual {
            durationSeconds = ManualExposure.clampedShutter(snapshot.manualShutterSeconds)
            isoValue = Float(ManualExposure.clampedISO(snapshot.manualISO))
        } else {
            let currentSeconds = CMTimeGetSeconds(device.exposureDuration)
            durationSeconds = currentSeconds.isFinite && currentSeconds > 0 ? currentSeconds : 1.0 / 125.0
            isoValue = device.iso > 0 ? device.iso : 100
        }
        let duration = CMTimeMakeWithSeconds(durationSeconds, preferredTimescale: 1_000_000)

        // 3) 실제 물리 가변 조리개 적용 (실기기 iOS 27+)
        if physicalEffective, let fNumber = physical.fNumber {
            let applied = PhysicalApertureBridge.apply(
                aperture: Float(fNumber),
                duration: duration,
                iso: isoValue,
                on: device
            )
            if applied {
                device.unlockForConfiguration()
                return
            }
        }

        // 4) 폴백: 표준 수동 노출 또는 자동 노출
        if isManual {
            device.setExposureModeCustom(duration: duration, iso: isoValue, completionHandler: nil)
        } else if device.isExposureModeSupported(.continuousAutoExposure) {
            device.exposureMode = .continuousAutoExposure
        }
        device.unlockForConfiguration()
    }

    /// 선택한 해상도(12/24/48MP)를 활성 포맷이 지원하는 최대 사진 크기 안에서 클램프해 적용한다.
    private func applyPhotoResolution() {
        guard let device = activeDevice, session.outputs.contains(photoOutput) else { return }
        let supported = Self.photoDimensions(from: device.activeFormat.supportedMaxPhotoDimensions)
        let desired = currentSettingsSnapshot.photoResolution
        guard let selected = PhotoResolutionPolicy.selectDimensions(desired, from: supported) else { return }
        let target = CMVideoDimensions(width: Int32(selected.width), height: Int32(selected.height))
        if photoOutput.maxPhotoDimensions.width != target.width || photoOutput.maxPhotoDimensions.height != target.height {
            photoOutput.maxPhotoDimensions = target
        }
    }

    /// `device.iso` / `device.exposureDuration`를 읽어 상단 LCD 실시간 판독값을 갱신한다.
    private func publishLiveExposure() {
        guard let device = activeDevice else { return }
        let isoValue = Double(device.iso)
        let seconds = CMTimeGetSeconds(device.exposureDuration)
        guard isoValue > 0, seconds.isFinite, seconds > 0 else { return }
        let manual = currentSettingsSnapshot.exposureMode == .manual
        let reading = LiveExposureReading(iso: isoValue, shutterSeconds: seconds, isManual: manual)
        DispatchQueue.main.async { [weak self] in
            self?.liveExposure = reading
        }
    }

    // MARK: - Torch (지속광 라이트)

    /// 설정의 유효 토치 상태를 현재 활성 기기에 반영한다.
    /// 전면 카메라·토치 미지원 기기에서는 안전하게 무시하고, 후면 카메라에서만 켠다.
    /// 반드시 sessionQueue에서 호출한다.
    private func applyTorch() {
        guard let device = activeDevice, device.hasTorch else { return }
        let snapshot = currentSettingsSnapshot
        let wantOn = snapshot.effectiveTorchMode(hasTorch: device.hasTorch) == .on
        setTorchMode(wantOn, device: device)
    }

    private func setTorchMode(_ on: Bool, device: AVCaptureDevice? = nil) {
        guard let device = device ?? activeDevice, device.hasTorch else { return }
        let target: AVCaptureDevice.TorchMode = on ? .on : .off
        guard device.isTorchModeSupported(target), device.torchMode != target else { return }
        do {
            try device.lockForConfiguration()
            device.torchMode = target
            device.unlockForConfiguration()
        } catch {
            // 시뮬레이터/일부 기기에서는 토치 제어를 지원하지 않을 수 있으므로 무시한다.
        }
    }

    private func applyExposureBias(_ ev: Double) {
        guard let device = activeDevice, device.isExposureTargetBiasSupported else { return }
        let clamped = max(device.minExposureTargetBias, min(device.maxExposureTargetBias, Float(ev)))
        do {
            try device.lockForConfiguration()
            device.setExposureTargetBias(clamped, completionHandler: nil)
            device.unlockForConfiguration()
        } catch {
            // 시뮬레이터/일부 기기에서는 노출 보정을 지원하지 않을 수 있으므로 무시한다.
        }
    }

    // MARK: - Capture Mode & Vintage Camcorder Recording

    /// PHOTO ↔ VIDEO 모드에 따라 세션 프리셋과 마이크 오디오 입력을 전환한다.
    /// 반드시 sessionQueue에서 호출한다.
    private func applyCaptureMode(_ mode: CaptureMode) {
        session.beginConfiguration()
        if mode == .video {
            ensureAudioInput()
            if session.canSetSessionPreset(.high) {
                session.sessionPreset = .high
            }
        } else {
            if let audioInput = audioInput {
                session.removeInput(audioInput)
                self.audioInput = nil
            }
            if session.canSetSessionPreset(.photo) {
                session.sessionPreset = .photo
            }
        }
        configureConnections(position: currentSettingsSnapshot.cameraPosition, orientation: currentInterfaceOrientation)
        session.commitConfiguration()
        applyDeviceHardwareSettings()
    }

    /// 마이크 오디오 입력을 세션에 추가한다 (이미 있으면 유지).
    private func ensureAudioInput() {
        guard audioInput == nil else { return }
        guard let audioDevice = AVCaptureDevice.default(for: .audio),
              let input = try? AVCaptureDeviceInput(device: audioDevice),
              session.canAddInput(input) else { return }
        session.addInput(input)
        audioInput = input
    }

    private func startRecording() {
        guard !permissionDenied, isSessionRunning else { return }
        soundEngine.playDialClickWithHaptic(enabled: currentSettingsSnapshot.soundEffectsEnabled)
        let snapshot = currentSettingsSnapshot
        let timestamp = Date()
        let begin: () -> Void = { [weak self] in
            self?.sessionQueue.async { [weak self] in
                guard let self else { return }
                self.ensureAudioInput()
                self.beginMovieRecording(settings: snapshot, timestamp: timestamp)
            }
        }
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized:
            begin()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .audio) { [weak self] granted in
                if !granted {
                    self?.setStatus("마이크 권한이 없어 무음으로 녹화합니다", clearAfter: 2.5)
                }
                begin()
            }
        default:
            setStatus("마이크 권한이 없어 무음으로 녹화합니다", clearAfter: 2.5)
            begin()
        }
    }

    /// 반드시 sessionQueue에서 호출한다.
    private func beginMovieRecording(settings: RetroSettings, timestamp: Date) {
        guard session.isRunning, !movieOutput.isRecording else { return }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("RetroLeicaCam-raw-\(UUID().uuidString).mov")
        recordingSettings = settings
        recordingTimestamp = timestamp
        isMovieRecording = true
        if let connection = movieOutput.connection(with: .video) {
            applyRotation(currentInterfaceOrientation, to: connection)
            if connection.isVideoMirroringSupported {
                connection.automaticallyAdjustsVideoMirroring = false
                connection.isVideoMirrored = settings.cameraPosition == .front
            }
        }
        movieOutput.startRecording(to: url, recordingDelegate: self)
        DispatchQueue.main.async { [weak self] in
            self?.recordingElapsed = 0
            self?.isRecording = true
            self?.startRecordingTimer()
        }
    }

    func stopRecording() {
        guard isRecording || isMovieRecording else { return }
        soundEngine.playDialClickWithHaptic(enabled: currentSettingsSnapshot.soundEffectsEnabled)
        stopRecordingTimer()
        DispatchQueue.main.async { [weak self] in
            self?.isRecording = false
        }
        sessionQueue.async { [weak self] in
            guard let self, self.movieOutput.isRecording else { return }
            self.movieOutput.stopRecording()
        }
    }

    private func startRecordingTimer() {
        stopRecordingTimer()
        let start = Date()
        let timer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
            guard let self, self.isRecording else { return }
            self.recordingElapsed = Date().timeIntervalSince(start)
        }
        recordingTimer = timer
    }

    private func stopRecordingTimer() {
        recordingTimer?.invalidate()
        recordingTimer = nil
    }

    // MARK: - User Actions

    func toggleCamera() {
        guard !isRecording, !isMovieRecording else {
            setStatus("녹화 중에는 카메라를 전환할 수 없습니다", clearAfter: 2.0)
            return
        }
        let next: CameraPosition = settings.cameraPosition == .back ? .front : .back
        settings.cameraPosition = next
        soundEngine.playDialClickWithHaptic(enabled: settings.soundEffectsEnabled)
    }

    func shutterTapped() {
        guard !permissionDenied, isSessionRunning else { return }
        if countdownRemaining != nil {
            cancelCountdown()
            return
        }
        // VIDEO 모드: 셔터 탭으로 녹화 시작/정지 (REC 타이머)
        if settings.captureMode == .video {
            if isRecording || isMovieRecording {
                stopRecording()
            } else {
                startRecording()
            }
            return
        }
        switch settings.timer {
        case .off:
            captureNow()
        case .three, .ten:
            startCountdown(seconds: settings.timer.seconds)
        }
    }

    func cancelCountdown() {
        countdownToken = UUID()
        countdownWorkItem?.cancel()
        countdownWorkItem = nil
        countdownRemaining = nil
    }

    private func startCountdown(seconds: Int) {
        cancelCountdown()
        let token = UUID()
        countdownToken = token
        for offset in 0..<seconds {
            let remaining = seconds - offset
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(offset)) { [weak self] in
                guard let self, self.countdownToken == token else { return }
                self.countdownRemaining = remaining
            }
        }
        let item = DispatchWorkItem { [weak self] in
            guard let self, self.countdownToken == token else { return }
            self.countdownWorkItem = nil
            self.countdownRemaining = nil
            self.captureNow()
        }
        countdownWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + Double(seconds), execute: item)
    }

    func captureNow() {
        guard !permissionDenied else { return }
        let snapshot = currentSettingsSnapshot
        pendingPhotoSettings = snapshot
        pendingPhotoTimestamp = Date()
        // 브랜드별 기계식 셔터음 + 햅틱 (Leica tchak · Canon/Nikon/Fuji ka-chak · Hasselblad klunk · Polaroid chik-whir)
        soundEngine.playShutterWithHaptic(for: snapshot.brandTheme, enabled: snapshot.soundEffectsEnabled)
        let flashMode = snapshot.flashMode.avFlashMode
        let torchEffectiveOn = snapshot.effectiveTorchMode(hasTorch: true) == .on

        sessionQueue.async { [weak self] in
            guard let self, self.session.isRunning else { return }
            let photoSettings: AVCapturePhotoSettings
            if self.photoOutput.availablePhotoCodecTypes.contains(.jpeg) {
                photoSettings = AVCapturePhotoSettings(format: [AVVideoCodecKey: AVVideoCodecType.jpeg])
            } else {
                photoSettings = AVCapturePhotoSettings()
            }
            // 지속광 라이트가 켜져 있으면 플래시는 사용하지 않는다(이중 발광 방지).
            let torchOn = torchEffectiveOn && (self.activeDevice?.hasTorch ?? false)
            if !torchOn, let device = self.activeDevice, device.hasFlash,
               self.photoOutput.supportedFlashModes.contains(flashMode.rawValue as NSNumber) {
                photoSettings.flashMode = flashMode
            }
            // 깊이 데이터 전달이 활성화된 경우에만 사진 설정에도 요청한다(미지원 시 false 유지).
            if self.photoOutput.isDepthDataDeliveryEnabled {
                photoSettings.isDepthDataDeliveryEnabled = true
            }
            // 고해상도 촬영(24MP/48MP): 출력에 설정한 최대 사진 크기를 촬영 설정에도 반영한다.
            let maxDimensions = self.photoOutput.maxPhotoDimensions
            if maxDimensions.width > 0 && maxDimensions.height > 0 {
                photoSettings.maxPhotoDimensions = maxDimensions
            }
            self.photoOutput.capturePhoto(with: photoSettings, delegate: self)
        }
    }

    /// 탭한 지점(뷰 정규화 좌표 0...1, 좌상단 원점)으로 AF/AE 측거점을 옮긴다.
    func tapToFocus(atNormalized point: CGPoint) {
        let normalized = NormalizedPoint(x: Double(point.x), y: Double(point.y)).clamped
        focusPoint = CGPoint(x: normalized.x, y: normalized.y)
        storeFocusPoint(CGPoint(x: normalized.x, y: normalized.y))

        let snapshot = currentSettingsSnapshot
        let orientation = currentInterfaceOrientation
        let devicePoint = FocusPointMapper.devicePoint(
            fromViewPoint: normalized,
            orientation: orientation,
            position: snapshot.cameraPosition
        )

        sessionQueue.async { [weak self] in
            guard let self, let device = self.activeDevice else { return }
            do {
                try device.lockForConfiguration()
                if device.isFocusPointOfInterestSupported {
                    device.focusPointOfInterest = CGPoint(x: devicePoint.x, y: devicePoint.y)
                    if device.isFocusModeSupported(.autoFocus) {
                        device.focusMode = .autoFocus
                    }
                }
                if device.isExposurePointOfInterestSupported {
                    device.exposurePointOfInterest = CGPoint(x: devicePoint.x, y: devicePoint.y)
                    if device.isExposureModeSupported(.autoExpose) {
                        device.exposureMode = .autoExpose
                    }
                }
                device.unlockForConfiguration()
            } catch {
                // 포커스 설정 실패는 무시
            }
            self.sessionQueue.asyncAfter(deadline: .now() + 1.6) { [weak self] in
                guard let self, let device = self.activeDevice else { return }
                guard (try? device.lockForConfiguration()) != nil else { return }
                if device.isFocusModeSupported(.continuousAutoFocus) {
                    device.focusMode = .continuousAutoFocus
                }
                if device.isExposureModeSupported(.continuousAutoExposure) {
                    device.exposureMode = .continuousAutoExposure
                }
                device.unlockForConfiguration()
            }
        }

        let target = normalized
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
            guard let self, let current = self.focusPoint else { return }
            if abs(Double(current.x) - target.x) < 0.001 && abs(Double(current.y) - target.y) < 0.001 {
                self.focusPoint = nil
                self.storeFocusPoint(nil)
            }
        }
    }

    // MARK: - Saving / Gallery Import

    func saveToLibrary(_ image: UIImage, completion: ((Bool) -> Void)? = nil) {
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { [weak self] status in
            guard status == .authorized || status == .limited else {
                DispatchQueue.main.async {
                    self?.statusMessage = "사진첩 접근 권한이 없습니다 (설정 > RetroLeicaCam > 사진)"
                    completion?(false)
                }
                return
            }
            PHPhotoLibrary.shared().performChanges({
                _ = PHAssetChangeRequest.creationRequestForAsset(from: image)
            }, completionHandler: { success, error in
                DispatchQueue.main.async {
                    if success {
                        self?.statusMessage = nil
                    } else {
                        self?.statusMessage = "저장 실패: \(error?.localizedDescription ?? "알 수 없는 오류")"
                    }
                    completion?(success)
                }
            })
        }
    }

    /// 동영상을 사진첩에 저장한다.
    func saveVideoToLibrary(_ fileURL: URL, completion: ((Bool) -> Void)? = nil) {
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { [weak self] status in
            guard status == .authorized || status == .limited else {
                DispatchQueue.main.async {
                    self?.isProcessingVideo = false
                    self?.statusMessage = "사진첩 접근 권한이 없습니다 (설정 > RetroLeicaCam > 사진)"
                    completion?(false)
                }
                return
            }
            PHPhotoLibrary.shared().performChanges({
                _ = PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: fileURL)
            }, completionHandler: { success, error in
                DispatchQueue.main.async {
                    if !success {
                        self?.statusMessage = "동영상 저장 실패: \(error?.localizedDescription ?? "알 수 없는 오류")"
                    }
                    completion?(success)
                }
            })
        }
    }

    /// 촬영·저장된 사진을 필름 롤(밀착 인화지)에 스펙과 함께 기록한다.
    private func recordFilmRollPhoto(_ image: UIImage, settings: RetroSettings, timestamp: Date) {
        guard let fullData = image.jpegData(compressionQuality: 0.95) else { return }
        let thumbnail = Self.makeThumbnailData(from: image, maxDimension: 640)
        let metadata = FilmRollMetadata.make(settings: settings)
        do {
            _ = try FilmRollStore.shared.addPhoto(
                imageData: fullData,
                thumbnailData: thumbnail,
                metadata: metadata,
                createdAt: timestamp
            )
        } catch {
            // 필름 롤 기록 실패는 사진첩 저장을 막지 않는다.
        }
    }

    private func recordFilmRollVideo(_ videoURL: URL, settings: RetroSettings, timestamp: Date) {
        let thumbnail = VideoFilmProcessor.thumbnailData(from: videoURL, maxDimension: 640)
        let duration = VideoFilmProcessor.durationSeconds(of: videoURL)
        let metadata = FilmRollMetadata.make(settings: settings)
        do {
            _ = try FilmRollStore.shared.addVideo(
                videoURL: videoURL,
                thumbnailData: thumbnail,
                metadata: metadata,
                durationSeconds: duration,
                createdAt: timestamp
            )
        } catch {
            // 기록 실패는 저장을 막지 않는다.
        }
    }

    /// 필름 롤 썸네일용 축소 JPEG 데이터를 만든다.
    static func makeThumbnailData(from image: UIImage, maxDimension: CGFloat = 640) -> Data? {
        let size = image.size
        let longest = max(size.width, size.height)
        guard longest > 0 else { return nil }
        let scale = min(1.0, maxDimension / longest)
        let target = CGSize(width: max(1, size.width * scale), height: max(1, size.height * scale))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: target, format: format)
        let thumbnail = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
        return thumbnail.jpegData(compressionQuality: 0.82)
    }

    /// 갤러리에서 불러온 사진에 현재 바디/필터/프레임 설정을 입혀 반환한다.
    func processImportedImage(_ image: UIImage, completion: @escaping (UIImage?) -> Void) {
        let snapshot = currentSettingsSnapshot
        let timestamp = Date()
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else {
                DispatchQueue.main.async { completion(nil) }
                return
            }
            let rendered = self.engine.renderStill(image: image, settings: snapshot, timestamp: timestamp)
            DispatchQueue.main.async {
                if let rendered = rendered {
                    self.lastPhoto = rendered
                }
                completion(rendered)
            }
        }
    }

    private func setStatus(_ message: String?, clearAfter seconds: Double? = nil) {
        DispatchQueue.main.async {
            self.statusMessage = message
            self.statusClearItem?.cancel()
            self.statusClearItem = nil
            guard let seconds = seconds, message != nil else { return }
            let item = DispatchWorkItem { [weak self] in
                self?.statusMessage = nil
            }
            self.statusClearItem = item
            DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: item)
        }
    }
}

// MARK: - AVCapturePhotoCaptureDelegate

extension CameraManager: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        if let error = error {
            pendingPhotoSettings = nil
            pendingPhotoTimestamp = nil
            setStatus("촬영 실패: \(error.localizedDescription)", clearAfter: 3)
            return
        }
        guard let data = photo.fileDataRepresentation(), let raw = UIImage(data: data) else {
            pendingPhotoSettings = nil
            pendingPhotoTimestamp = nil
            setStatus("사진 데이터를 읽지 못했습니다", clearAfter: 3)
            return
        }
        let snapshot = pendingPhotoSettings ?? currentSettingsSnapshot
        let timestamp = pendingPhotoTimestamp ?? Date()
        pendingPhotoSettings = nil
        pendingPhotoTimestamp = nil
        // 깊이 데이터가 함께 전달됐으면 깊이 마스크 보케에 사용하고, 없으면 초점 포인트 방사형 폴백을 쓴다.
        let depthData: AVDepthData? = photoOutput.isDepthDataDeliveryEnabled ? photo.depthData : nil
        let focusPoint = currentFocusPointSnapshot

        DispatchQueue.main.async { self.isProcessing = true }
        photoQueue.async { [weak self] in
            guard let self else { return }
            let processed = self.engine.renderStill(
                image: raw,
                settings: snapshot,
                timestamp: timestamp,
                depthData: depthData,
                focusPoint: focusPoint
            )
            DispatchQueue.main.async {
                self.isProcessing = false
                if let processed = processed {
                    self.lastPhoto = processed
                } else {
                    self.statusMessage = "후처리 실패"
                }
            }
            guard let processed = processed else { return }
            // 필름 롤에 촬영 스펙과 함께 자동 기록
            self.recordFilmRollPhoto(processed, settings: snapshot, timestamp: timestamp)
            self.saveToLibrary(processed) { success in
                if success {
                    self.setStatus("사진첩에 저장됨", clearAfter: 2.0)
                }
            }
        }
    }
}

// MARK: - AVCaptureFileOutputRecordingDelegate (빈티지 캠코더 녹화)

extension CameraManager: AVCaptureFileOutputRecordingDelegate {
    func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo outputFileURL: URL, from connections: [AVCaptureConnection], error: Error?) {
        let settings = recordingSettings ?? currentSettingsSnapshot
        let timestamp = recordingTimestamp ?? Date()
        recordingSettings = nil
        recordingTimestamp = nil
        isMovieRecording = false
        stopRecordingTimer()
        DispatchQueue.main.async { [weak self] in
            self?.isRecording = false
            self?.recordingElapsed = 0
        }
        if let error = error {
            let nsError = error as NSError
            let finishedSuccessfully = (nsError.userInfo[AVErrorRecordingSuccessfullyFinishedKey] as? Bool) ?? false
            if !finishedSuccessfully {
                setStatus("녹화 실패: \(error.localizedDescription)", clearAfter: 3)
                return
            }
        }
        DispatchQueue.main.async { self.isProcessingVideo = true }
        photoQueue.async { [weak self] in
            guard let self else { return }
            let processedURL = VideoFilmProcessor.process(recordedURL: outputFileURL, settings: settings, timestamp: timestamp)
            let finalURL = processedURL ?? outputFileURL
            self.recordFilmRollVideo(finalURL, settings: settings, timestamp: timestamp)
            self.saveVideoToLibrary(finalURL) { success in
                DispatchQueue.main.async {
                    self.isProcessingVideo = false
                    if success {
                        self.setStatus("동영상이 사진첩에 저장됨", clearAfter: 2.5)
                    }
                }
            }
        }
    }
}

// MARK: - AVCaptureVideoDataOutputSampleBufferDelegate

extension CameraManager: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        let now = CACurrentMediaTime()
        guard now - lastPreviewTimestamp >= previewInterval else { return }
        guard !isRenderingFrame else { return }
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        isRenderingFrame = true
        lastPreviewTimestamp = now

        let snapshot = currentSettingsSnapshot
        let focusPoint = currentFocusPointSnapshot

        // 실시간 노출 히스토그램: 프리뷰 프레임(32BGRA)에서 가벼운 stride 샘플링으로 32빈 계산
        if snapshot.histogramEnabled, let computed = Self.makeHistogram(from: pixelBuffer) {
            DispatchQueue.main.async { [weak self] in
                self?.histogram = computed
            }
        }

        // 실시간 센서 ISO / 셔터스피드 판독 (0.2초 간격)
        if now - lastExposurePollTimestamp >= exposurePollInterval {
            lastExposurePollTimestamp = now
            sessionQueue.async { [weak self] in
                self?.publishLiveExposure()
            }
        }

        let image = engine.renderPreview(
            pixelBuffer: pixelBuffer,
            settings: snapshot,
            timestamp: Date(),
            focusPoint: focusPoint
        )
        DispatchQueue.main.async { [weak self] in
            if let image = image {
                self?.previewImage = image
            }
            self?.isRenderingFrame = false
        }
    }

    /// 32BGRA `CVPixelBuffer`에서 32빈 휘도 히스토그램을 계산한다.
    private static func makeHistogram(from pixelBuffer: CVPixelBuffer) -> LuminanceHistogram? {
        _ = CVPixelBufferLockBaseAddress(pixelBuffer, .readOnly)
        defer { _ = CVPixelBufferUnlockBaseAddress(pixelBuffer, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(pixelBuffer) else { return nil }
        let width = CVPixelBufferGetWidth(pixelBuffer)
        let height = CVPixelBufferGetHeight(pixelBuffer)
        let bytesPerRow = CVPixelBufferGetBytesPerRow(pixelBuffer)
        let bytes = base.assumingMemoryBound(to: UInt8.self)
        return HistogramCalculator.compute(
            fromBGRA: bytes,
            width: width,
            height: height,
            bytesPerRow: bytesPerRow,
            sampleStride: 16
        )
    }
}
