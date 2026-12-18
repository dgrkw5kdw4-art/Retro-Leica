import Foundation
import Combine
import AVFoundation
import CoreMedia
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

    private let session = AVCaptureSession()
    private let sessionQueue = DispatchQueue(label: "com.retroleicacam.session")
    private let videoQueue = DispatchQueue(label: "com.retroleicacam.video", qos: .userInitiated)
    private let photoQueue = DispatchQueue(label: "com.retroleicacam.photo", qos: .userInitiated)
    private let photoOutput = AVCapturePhotoOutput()
    private let videoOutput = AVCaptureVideoDataOutput()
    private let engine = RetroFilterEngine.shared

    private var isConfigured = false
    private var isSessionRunning = false
    private var currentInput: AVCaptureDeviceInput?
    private var activeDevice: AVCaptureDevice?
    private var isRenderingFrame = false
    private var lastPreviewTimestamp: CFTimeInterval = 0
    private let previewInterval: CFTimeInterval = 1.0 / 24.0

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

    deinit {
        if let observer = orientationObserver {
            NotificationCenter.default.removeObserver(observer)
        }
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
    }

    // MARK: - Lifecycle

    func start() {
        registerOrientationObserver()
        syncInterfaceOrientation()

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
        sessionQueue.async { [weak self] in
            guard let self, self.isSessionRunning else { return }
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
            videoOutput.connection(with: .video)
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
        if let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position) {
            return device
        }
        let types: [AVCaptureDevice.DeviceType] = position == .front
            ? [.builtInTrueDepthCamera, .builtInWideAngleCamera]
            : [.builtInDualWideCamera, .builtInDualCamera, .builtInWideAngleCamera]
        let discovery = AVCaptureDevice.DiscoverySession(deviceTypes: types, mediaType: .video, position: position)
        return discovery.devices.first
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
        if !session.outputs.contains(videoOutput), session.canAddOutput(videoOutput) {
            videoOutput.alwaysDiscardsLateVideoFrames = true
            videoOutput.videoSettings = [
                kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA)
            ]
            videoOutput.setSampleBufferDelegate(self, queue: videoQueue)
            session.addOutput(videoOutput)
        }

        configureConnections(position: position, orientation: orientation)
        session.commitConfiguration()

        DispatchQueue.main.async { self.cameraUnavailable = false }
        applyExposureBias(exposureEV)
    }

    private func configureConnections(position: CameraPosition, orientation: InterfaceOrientation) {
        let isFront = position == .front
        let connections = [
            photoOutput.connection(with: .video),
            videoOutput.connection(with: .video)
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
        session.commitConfiguration()
        applyExposureBias(exposureEV)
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

    // MARK: - User Actions

    func toggleCamera() {
        let next: CameraPosition = settings.cameraPosition == .back ? .front : .back
        settings.cameraPosition = next
    }

    func shutterTapped() {
        guard !permissionDenied, isSessionRunning else { return }
        if countdownRemaining != nil {
            cancelCountdown()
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
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        let flashMode = snapshot.flashMode.avFlashMode

        sessionQueue.async { [weak self] in
            guard let self, self.session.isRunning else { return }
            let photoSettings: AVCapturePhotoSettings
            if self.photoOutput.availablePhotoCodecTypes.contains(.jpeg) {
                photoSettings = AVCapturePhotoSettings(format: [AVVideoCodecKey: AVVideoCodecType.jpeg])
            } else {
                photoSettings = AVCapturePhotoSettings()
            }
            if let device = self.activeDevice, device.hasFlash,
               self.photoOutput.supportedFlashModes.contains(flashMode.rawValue as NSNumber) {
                photoSettings.flashMode = flashMode
            }
            self.photoOutput.capturePhoto(with: photoSettings, delegate: self)
        }
    }

    /// 탭한 지점(뷰 정규화 좌표 0...1, 좌상단 원점)으로 AF/AE 측거점을 옮긴다.
    func tapToFocus(atNormalized point: CGPoint) {
        let normalized = NormalizedPoint(x: Double(point.x), y: Double(point.y)).clamped
        focusPoint = CGPoint(x: normalized.x, y: normalized.y)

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

        DispatchQueue.main.async { self.isProcessing = true }
        photoQueue.async { [weak self] in
            guard let self else { return }
            let processed = self.engine.renderStill(image: raw, settings: snapshot, timestamp: timestamp)
            DispatchQueue.main.async {
                self.isProcessing = false
                if let processed = processed {
                    self.lastPhoto = processed
                } else {
                    self.statusMessage = "후처리 실패"
                }
            }
            guard let processed = processed else { return }
            self.saveToLibrary(processed) { success in
                if success {
                    self.setStatus("사진첩에 저장됨", clearAfter: 2.0)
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
        let image = engine.renderPreview(pixelBuffer: pixelBuffer, settings: snapshot, timestamp: Date())
        DispatchQueue.main.async { [weak self] in
            if let image = image {
                self?.previewImage = image
            }
            self?.isRenderingFrame = false
        }
    }
}
