import Foundation
import UIKit
import CoreImage
import Metal

/// CoreImage + Metal 기반 실시간 프리뷰/고화질 스틸 렌더링 엔진.
///
/// 컬러 그레이딩은 `Models.swift`의 순수 함수(`FilterParameters.applyPixel`)로 만든
/// 32³ 3D LUT(`CIColorCube`)를 GPU에서 적용하므로, 단위 테스트한 픽셀 변환과 실제 결과가 같다.
/// 그 위에 블룸/할레이션(`CIBloom` + 웜 글로우), 비네팅(`CIVignetteEffect`),
/// 센서 그레인(`CIRandomGenerator` + 소프트라이트), 라이카 하단 프레임/CCD 날짜 스탬프를 얹는다.
final class RetroFilterEngine {

    static let shared = RetroFilterEngine()

    private let ciContext: CIContext
    private let outputColorSpace: CGColorSpace
    private let cubeDimension = 32
    private let maxCachedLUTs = 10

    private let lutLock = NSLock()
    private var lutCache: [FilterParameters: Data] = [:]
    private var lutOrder: [FilterParameters] = []

    init() {
        let sRGB = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        outputColorSpace = sRGB
        let options: [CIContextOption: Any] = [
            .workingColorSpace: sRGB,
            .outputColorSpace: sRGB,
            .cacheIntermediates: false
        ]
        if let device = MTLCreateSystemDefaultDevice() {
            ciContext = CIContext(mtlDevice: device, options: options)
        } else {
            ciContext = CIContext(options: options)
        }
    }

    // MARK: - Public API

    /// 카메라 실시간 프리뷰(픽셀 버퍼 → 필터 적용된 UIImage). 프레임/스탬프 오버레이는 뷰파인더에서 따로 그린다.
    func renderPreview(
        pixelBuffer: CVPixelBuffer,
        settings: RetroSettings,
        timestamp: Date = Date(),
        maxDimension: CGFloat = 960
    ) -> UIImage? {
        let source = CIImage(cvPixelBuffer: pixelBuffer)
        return render(
            source: source,
            settings: settings,
            maxDimension: maxDimension,
            applyOverlays: false,
            timestamp: timestamp
        )
    }

    /// 고화질 스틸 렌더링(촬영본 또는 갤러리 사진). 비율 크롭 → 필터 → 워터마크 프레임/날짜 스탬프.
    func renderStill(
        image: UIImage,
        settings: RetroSettings,
        timestamp: Date = Date(),
        applyOverlays: Bool = true
    ) -> UIImage? {
        guard let source = CIImage(image: image, options: [CIImageOption.applyOrientationProperty: true]) else {
            return nil
        }
        return render(
            source: source,
            settings: settings,
            maxDimension: nil,
            applyOverlays: applyOverlays,
            timestamp: timestamp
        )
    }

    // MARK: - Pipeline

    private func render(
        source: CIImage,
        settings: RetroSettings,
        maxDimension: CGFloat?,
        applyOverlays: Bool,
        timestamp: Date
    ) -> UIImage? {
        let params = settings.resolvedFilterParameters()
        var image = source

        // 1) 선택한 비율로 중앙 크롭
        image = crop(image, to: settings.aspectRatio)

        var extent = image.extent.integral
        guard extent.width >= 1, extent.height >= 1 else { return nil }

        // 2) 프리뷰는 최대 변 길이로 축소해 GPU 부담을 줄인다
        if let maxDimension = maxDimension {
            let longest = max(extent.width, extent.height)
            if longest > maxDimension {
                let factor = maxDimension / longest
                image = image.transformed(by: CGAffineTransform(scaleX: factor, y: factor))
                extent = image.extent.integral
            }
        }

        // 3) 원점을 (0,0)으로 정규화
        let origin = extent.origin
        if origin.x != 0 || origin.y != 0 {
            image = image.transformed(by: CGAffineTransform(translationX: -origin.x, y: -origin.y))
            extent = CGRect(x: 0, y: 0, width: extent.width, height: extent.height)
        }
        extent = CGRect(x: 0, y: 0, width: floor(extent.width), height: floor(extent.height))
        image = image.cropped(to: extent)

        // 4) 3D LUT 컬러 그레이딩 (노출/매트릭스/채도/대비/분할톤 전부 포함)
        if let lut = colorCubeData(for: params) {
            if let cube = CIFilter(name: "CIColorCube", parameters: [
                "inputCubeDimension": cubeDimension,
                "inputCubeData": lut,
                kCIInputImageKey: image
            ])?.outputImage {
                image = cube.cropped(to: extent)
            }
        }

        // 5) 블룸 (SOFT GLOW 등)
        if params.bloomIntensity > 0.001 {
            let minSide = min(extent.width, extent.height)
            let radius = max(2.0, minSide * CGFloat(params.bloomRadiusPercent) / 100.0)
            if let bloomed = CIFilter(name: "CIBloom", parameters: [
                kCIInputImageKey: image,
                kCIInputIntensityKey: params.bloomIntensity,
                kCIInputRadiusKey: radius
            ])?.outputImage {
                image = bloomed.cropped(to: extent)
            }
        }

        // 6) 따뜻한 할레이션 (하이라이트 주변 붉은 기운)
        if params.halationIntensity > 0.001 {
            image = applyHalation(to: image, extent: extent, intensity: Float(params.halationIntensity))
        }

        // 7) 비네팅
        if params.vignetteIntensity > 0.001 {
            let center = CIVector(x: extent.midX, y: extent.midY, z: 0, w: 0)
            let radius = min(extent.width, extent.height) * 0.72
            if let vignetted = CIFilter(name: "CIVignetteEffect", parameters: [
                kCIInputImageKey: image,
                kCIInputCenterKey: center,
                kCIInputRadiusKey: radius,
                kCIInputIntensityKey: params.vignetteIntensity
            ])?.outputImage {
                image = vignetted.cropped(to: extent)
            }
        }

        // 8) 미세 센서 그레인
        if params.grainStrength > 0.001 {
            image = applyGrain(to: image, extent: extent, strength: Float(params.grainStrength))
        }

        image = image.cropped(to: extent)

        guard let cgImage = ciContext.createCGImage(image, from: extent, format: .RGBA8, colorSpace: outputColorSpace) else {
            return nil
        }
        var result = UIImage(cgImage: cgImage, scale: 1, orientation: .up)

        // 9) 출력 오버레이 (촬영본/갤러리 가져오기만)
        if applyOverlays {
            let calendar = DateStampFormatter.defaultCalendar()
            switch settings.bodyMode {
            case .leica where settings.leicaWatermarkEnabled:
                let metadata = settings.leicaMetadata(for: timestamp, calendar: calendar)
                result = LeicaFrameRenderer.compose(photo: result, metadata: metadata)
            case .ccd where settings.ccdDateStampEnabled:
                let stampText = settings.ccdDateStampText(for: timestamp, calendar: calendar)
                result = DateStampRenderer.compose(photo: result, text: stampText)
            default:
                break
            }
        }

        return result
    }

    private func crop(_ image: CIImage, to aspect: AspectRatio) -> CIImage {
        let extent = image.extent.integral
        let width = Int(extent.width)
        let height = Int(extent.height)
        guard width > 0, height > 0 else { return image }
        let rect = CropCalculator.centeredCropRect(imageWidth: width, imageHeight: height, aspect: aspect)
        if rect.x == 0 && rect.y == 0 && rect.width == width && rect.height == height {
            return image
        }
        // 픽셀 좌표(좌상단 원점) → CoreImage 좌표(좌하단 원점)
        let ciRect = CGRect(
            x: extent.minX + CGFloat(rect.x),
            y: extent.minY + CGFloat(height - rect.maxY),
            width: CGFloat(rect.width),
            height: CGFloat(rect.height)
        )
        return image.cropped(to: ciRect)
    }

    // MARK: - LUT

    private func colorCubeData(for params: FilterParameters) -> Data? {
        lutLock.lock()
        if let cached = lutCache[params] {
            lutLock.unlock()
            return cached
        }
        lutLock.unlock()

        let dim = cubeDimension
        let denom = Double(dim - 1)
        var values = [Float](repeating: 0, count: dim * dim * dim * 4)
        var index = 0
        // CIColorCube 데이터 순서: R이 가장 빠르게, 다음 G, 다음 B
        for bIndex in 0..<dim {
            let b = Double(bIndex) / denom
            for gIndex in 0..<dim {
                let g = Double(gIndex) / denom
                for rIndex in 0..<dim {
                    let r = Double(rIndex) / denom
                    let out = params.applyPixel(r: r, g: g, b: b)
                    values[index] = Float(out.r)
                    values[index + 1] = Float(out.g)
                    values[index + 2] = Float(out.b)
                    values[index + 3] = 1.0
                    index += 4
                }
            }
        }
        let data = values.withUnsafeBufferPointer { Data(buffer: $0) }

        lutLock.lock()
        lutCache[params] = data
        lutOrder.append(params)
        while lutOrder.count > maxCachedLUTs {
            let oldest = lutOrder.removeFirst()
            lutCache.removeValue(forKey: oldest)
        }
        lutLock.unlock()
        return data
    }

    // MARK: - Halation & Grain

    private func applyHalation(to image: CIImage, extent: CGRect, intensity: Float) -> CIImage {
        let minSide = Float(min(extent.width, extent.height))
        let blurRadius = max(2.0, minSide * 0.012)
        guard let blurred = CIFilter(name: "CIGaussianBlur", parameters: [
            kCIInputImageKey: image.clampedToExtent(),
            kCIInputRadiusKey: blurRadius
        ])?.outputImage?.cropped(to: extent) else {
            return image
        }
        let amount = CGFloat(min(max(intensity, 0), 1))
        guard let tinted = CIFilter(name: "CIColorMatrix", parameters: [
            kCIInputImageKey: blurred,
            "inputRVector": CIVector(x: 1.25, y: 0, z: 0, w: 0),
            "inputGVector": CIVector(x: 0, y: 0.68, z: 0, w: 0),
            "inputBVector": CIVector(x: 0, y: 0, z: 0.44, w: 0),
            "inputAVector": CIVector(x: 0, y: 0, z: 0, w: amount * 0.9),
            "inputBiasVector": CIVector(x: 0, y: 0, z: 0, w: 0)
        ])?.outputImage else {
            return image
        }
        guard let blended = CIFilter(name: "CIScreenBlendMode", parameters: [
            kCIInputImageKey: tinted,
            kCIInputBackgroundImageKey: image
        ])?.outputImage?.cropped(to: extent) else {
            return image
        }
        return blended
    }

    private func applyGrain(to image: CIImage, extent: CGRect, strength: Float) -> CIImage {
        let amount = CGFloat(min(max(strength, 0), 1))
        guard let noise = CIFilter(name: "CIRandomGenerator")?.outputImage?.cropped(to: extent) else {
            return image
        }
        guard let mono = CIFilter(name: "CIColorControls", parameters: [
            kCIInputImageKey: noise,
            kCIInputSaturationKey: 0.0,
            kCIInputContrastKey: 1.9,
            kCIInputBrightnessKey: 0.0
        ])?.outputImage else {
            return image
        }
        guard let speckle = CIFilter(name: "CIColorMatrix", parameters: [
            kCIInputImageKey: mono,
            "inputRVector": CIVector(x: 1, y: 0, z: 0, w: 0),
            "inputGVector": CIVector(x: 0, y: 1, z: 0, w: 0),
            "inputBVector": CIVector(x: 0, y: 0, z: 1, w: 0),
            "inputAVector": CIVector(x: 0, y: 0, z: 0, w: 0),
            "inputBiasVector": CIVector(x: 0, y: 0, z: 0, w: amount * 0.30)
        ])?.outputImage else {
            return image
        }
        guard let blended = CIFilter(name: "CISoftLightBlendMode", parameters: [
            kCIInputImageKey: speckle,
            kCIInputBackgroundImageKey: image
        ])?.outputImage?.cropped(to: extent) else {
            return image
        }
        return blended
    }
}
