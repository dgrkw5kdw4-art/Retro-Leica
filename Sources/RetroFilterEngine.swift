import Foundation
import UIKit
import CoreImage
import Metal
import AVFoundation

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
    /// 아웃포커싱은 깊이 데이터 없이 `focusPoint`(기본 중앙) 중심의 방사형(radial) 보케 폴백으로 적용한다.
    func renderPreview(
        pixelBuffer: CVPixelBuffer,
        settings: RetroSettings,
        timestamp: Date = Date(),
        maxDimension: CGFloat = 960,
        focusPoint: CGPoint? = nil
    ) -> UIImage? {
        let source = CIImage(cvPixelBuffer: pixelBuffer)
        return render(
            source: source,
            settings: settings,
            maxDimension: maxDimension,
            applyOverlays: false,
            timestamp: timestamp,
            depthData: nil,
            focusPoint: focusPoint
        )
    }

    /// 고화질 스틸 렌더링(촬영본 또는 갤러리 사진). 비율 크롭 → 필터 → (아웃포커싱) → 워터마크 프레임/날짜 스탬프.
    /// `depthData`가 있으면 깊이 마스크(`CIMaskedVariableBlur`)로 피사체 뒤 배경만 흐리고,
    /// 없으면(지원되지 않는 렌즈·갤러리 사진) `focusPoint` 중심의 방사형 폴백을 사용한다.
    /// `intensity`(0.0~1.0)로 필터 결과와 원본을 블렌딩하고, `lookOverride`로 현재 설정 대신 특정 `FilmLook`을 입힐 수 있다.
    func renderStill(
        image: UIImage,
        settings: RetroSettings,
        timestamp: Date = Date(),
        applyOverlays: Bool = true,
        depthData: AVDepthData? = nil,
        focusPoint: CGPoint? = nil,
        intensity: Double = 1.0,
        lookOverride: FilmLook? = nil
    ) -> UIImage? {
        guard let source = CIImage(image: image, options: [CIImageOption.applyOrientationProperty: true]) else {
            return nil
        }
        return render(
            source: source,
            settings: settings,
            maxDimension: nil,
            applyOverlays: applyOverlays,
            timestamp: timestamp,
            depthData: depthData,
            focusPoint: focusPoint,
            intensity: intensity,
            lookOverride: lookOverride
        )
    }

    /// 후편집·4컷 포토부스용: 비율 크롭 없이 원본 비율 그대로 `FilmLook` 색감을 `intensity`(0~1)만큼 입힌다.
    /// 프레임/워터마크 같은 오버레이는 별도 렌더러가 합성한다.
    func renderEdited(
        image: UIImage,
        look: FilmLook,
        intensity: Double = 1.0,
        grainStrength: Double = 0.55,
        vignetteStrength: Double = 0.45,
        exposureEV: Double = 0.0,
        maxDimension: CGFloat? = nil
    ) -> UIImage? {
        guard let source = CIImage(image: image, options: [CIImageOption.applyOrientationProperty: true]) else {
            return nil
        }
        var working = source
        var extent = working.extent.integral
        guard extent.width >= 1, extent.height >= 1 else { return nil }
        if let maxDimension = maxDimension {
            let longest = max(extent.width, extent.height)
            if longest > maxDimension {
                let factor = maxDimension / longest
                working = working.transformed(by: CGAffineTransform(scaleX: factor, y: factor))
                extent = working.extent.integral
            }
        }
        let origin = extent.origin
        if origin.x != 0 || origin.y != 0 {
            working = working.transformed(by: CGAffineTransform(translationX: -origin.x, y: -origin.y))
        }
        let normalized = working.extent.integral
        extent = CGRect(x: 0, y: 0, width: max(1, floor(normalized.width)), height: max(1, floor(normalized.height)))
        let original = working.cropped(to: extent)
        let filtered = applyFilmLook(
            to: original,
            look: look,
            grainStrength: grainStrength,
            vignetteStrength: vignetteStrength,
            exposureEV: exposureEV
        )
        let blended = blend(original: original, filtered: filtered, intensity: intensity).cropped(to: extent)
        guard let cgImage = ciContext.createCGImage(blended, from: extent, format: .RGBA8, colorSpace: outputColorSpace) else {
            return nil
        }
        return UIImage(cgImage: cgImage, scale: 1, orientation: .up)
    }

    // MARK: - Film Look Application (Still / Photo Booth / Video)

    /// `FilmLook` 필터 파이프라인(LUT 컬러 그레이딩 → 블룸 → 할레이션 → 비네팅 → 그레인)을 적용한다.
    /// 원본 해상도/비율을 유지하며 프레임·워터마크는 적용하지 않는다.
    func applyFilmLook(
        to image: CIImage,
        look: FilmLook,
        grainStrength: Double = 0.55,
        vignetteStrength: Double = 0.45,
        exposureEV: Double = 0.0
    ) -> CIImage {
        let params = look.filterParameters(
            grainStrength: grainStrength,
            vignetteStrength: vignetteStrength,
            exposureEV: exposureEV
        )
        let extent = image.extent.integral
        guard extent.width >= 1, extent.height >= 1 else { return image }
        var output = image.cropped(to: extent)

        // 1) 3D LUT 컬러 그레이딩
        if let lut = colorCubeData(for: params) {
            if let cube = CIFilter(name: "CIColorCube", parameters: [
                "inputCubeDimension": cubeDimension,
                "inputCubeData": lut,
                kCIInputImageKey: output
            ])?.outputImage {
                output = cube.cropped(to: extent)
            }
        }

        // 2) 블룸
        if params.bloomIntensity > 0.001 {
            let minSide = min(extent.width, extent.height)
            let radius = max(2.0, minSide * CGFloat(params.bloomRadiusPercent) / 100.0)
            if let bloomed = CIFilter(name: "CIBloom", parameters: [
                kCIInputImageKey: output,
                kCIInputIntensityKey: params.bloomIntensity,
                kCIInputRadiusKey: radius
            ])?.outputImage {
                output = bloomed.cropped(to: extent)
            }
        }

        // 3) 할레이션
        if params.halationIntensity > 0.001 {
            output = applyHalation(to: output, extent: extent, intensity: Float(params.halationIntensity))
        }

        // 4) 비네팅
        if params.vignetteIntensity > 0.001 {
            let center = CIVector(x: extent.midX, y: extent.midY, z: 0, w: 0)
            let radius = min(extent.width, extent.height) * 0.72
            if let vignetted = CIFilter(name: "CIVignetteEffect", parameters: [
                kCIInputImageKey: output,
                kCIInputCenterKey: center,
                kCIInputRadiusKey: radius,
                kCIInputIntensityKey: params.vignetteIntensity
            ])?.outputImage {
                output = vignetted.cropped(to: extent)
            }
        }

        // 5) 그레인
        if params.grainStrength > 0.001 {
            output = applyGrain(to: output, extent: extent, strength: Float(params.grainStrength))
        }

        return output.cropped(to: extent)
    }

    /// 원본과 필터 결과를 `intensity`(0.0~1.0) 비율로 블렌딩한다: filtered*t + original*(1-t)
    func blend(original: CIImage, filtered: CIImage, intensity: Double) -> CIImage {
        let t = FilterIntensity.clamped(intensity)
        if t >= 0.999 { return filtered }
        if t <= 0.001 { return original }
        guard let tinted = CIFilter(name: "CIColorMatrix", parameters: [
            kCIInputImageKey: filtered,
            "inputRVector": CIVector(x: 1, y: 0, z: 0, w: 0),
            "inputGVector": CIVector(x: 0, y: 1, z: 0, w: 0),
            "inputBVector": CIVector(x: 0, y: 0, z: 1, w: 0),
            "inputAVector": CIVector(x: 0, y: 0, z: 0, w: CGFloat(t)),
            "inputBiasVector": CIVector(x: 0, y: 0, z: 0, w: 0)
        ])?.outputImage else {
            return filtered
        }
        guard let composited = CIFilter(name: "CISourceOverCompositing", parameters: [
            kCIInputImageKey: tinted,
            kCIInputBackgroundImageKey: original
        ])?.outputImage else {
            return filtered
        }
        return composited
    }

    // MARK: - Pipeline

    private func render(
        source: CIImage,
        settings: RetroSettings,
        maxDimension: CGFloat?,
        applyOverlays: Bool,
        timestamp: Date,
        depthData: AVDepthData?,
        focusPoint: CGPoint?,
        intensity: Double = 1.0,
        lookOverride: FilmLook? = nil
    ) -> UIImage? {
        let params: FilterParameters
        if let lookOverride = lookOverride {
            params = lookOverride.filterParameters(
                grainStrength: settings.ccdGrainStrength,
                vignetteStrength: settings.ccdVignetteStrength,
                exposureEV: settings.exposureEV
            )
        } else {
            params = settings.resolvedFilterParameters()
        }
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
        // 필터 적용 전 원본(강도 0~100% 블렌딩용)
        let unfiltered = image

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

        // 6.5) 선택한 F값 아웃포커싱 (깊이 마스크 → 방사형 폴백 순서)
        if settings.apertureBlur.blurStrength > 0.001 {
            image = applyOutOfFocus(
                to: image,
                extent: extent,
                aperture: settings.apertureBlur,
                depthData: depthData,
                focusPoint: focusPoint,
                radiusScale: maxDimension == nil ? 1.0 : 0.85
            )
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

        // 8.5) 필터 강도(0~100%) 블렌딩 — 원본과 필터 결과를 intensity 비율로 섞는다.
        let blendAmount = FilterIntensity.clamped(intensity)
        if blendAmount < 0.999 {
            image = blend(original: unfiltered, filtered: image.cropped(to: extent), intensity: blendAmount)
        }

        image = image.cropped(to: extent)

        guard let cgImage = ciContext.createCGImage(image, from: extent, format: .RGBA8, colorSpace: outputColorSpace) else {
            return nil
        }
        var result = UIImage(cgImage: cgImage, scale: 1, orientation: .up)

        // 9) 출력 오버레이 (촬영본/갤러리 가져오기만)
        if applyOverlays {
            let calendar = DateStampFormatter.defaultCalendar()
            let stampLine = settings.stampLine(for: timestamp, calendar: calendar)
            switch settings.bodyMode {
            case .leica where settings.leicaWatermarkEnabled:
                let metadata = settings.leicaMetadata(for: timestamp, calendar: calendar)
                result = LeicaFrameRenderer.compose(photo: result, metadata: metadata)
            case .ccd where settings.ccdDateStampEnabled:
                let stampText = settings.ccdDateStampText(for: timestamp, calendar: calendar)
                result = DateStampRenderer.compose(photo: result, text: stampText, extraLine: stampLine)
            case .polaroid where settings.polaroidFrameEnabled:
                let metadata = PolaroidFrameMetadata.make(caption: "", date: timestamp, calendar: calendar, stampLine: stampLine)
                result = PolaroidFrameRenderer.compose(photo: result, metadata: metadata)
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

    // MARK: - Out-of-Focus (Simulated Aperture Bokeh)

    /// 선택한 F값(`ApertureBlur`)에 맞춰 배경을 흐린다.
    /// - 깊이 데이터가 있으면: 깊이 맵을 마스크로 쓴 `CIMaskedVariableBlur` (가까운 피사체는 선명, 먼 배경만 흐림).
    /// - 깊이 데이터가 없으면: 탭한 초점 포인트(기본 중앙 0.5, 0.5) 중심의 `CIRadialGradient` 마스크로
    ///   중앙은 선명하게 두고 주변부를 부드럽게 흐리는 광학 렌즈 보케 폴백.
    func applyOutOfFocus(
        to image: CIImage,
        extent: CGRect,
        aperture: ApertureBlur,
        depthData: AVDepthData? = nil,
        focusPoint: CGPoint? = nil,
        radiusScale: CGFloat = 1.0
    ) -> CIImage {
        let strength = aperture.blurStrength
        guard strength > 0.001, extent.width >= 2, extent.height >= 2 else { return image }

        let minSide = min(extent.width, extent.height)
        let radius = max(1.0, aperture.blurRadius(forMinSide: minSide) * max(0.1, radiusScale))

        let mask: CIImage?
        if let depthData = depthData, let depthMask = depthMask(from: depthData, targetExtent: extent) {
            mask = depthMask
        } else {
            mask = radialFocusMask(extent: extent, focusPoint: focusPoint)
        }
        guard let maskImage = mask?.cropped(to: extent) else { return image }

        guard let blurred = CIFilter(name: "CIMaskedVariableBlur", parameters: [
            kCIInputImageKey: image.clampedToExtent(),
            "inputMask": maskImage.clampedToExtent(),
            kCIInputRadiusKey: radius
        ])?.outputImage?.cropped(to: extent) else {
            return image
        }
        return blurred
    }

    /// `AVDepthData` → 배경 영역이 흰색인 블러 마스크.
    /// `CIImage(depthData:)`는 가까운 피사체일수록 밝은(흰색) 그레이스케일 맵을 만들므로,
    /// 배경만 흐리기 위해 반전(`CIColorInvert`)한 뒤 대비를 올려 피사체 경계를 선명하게 만든다.
    private func depthMask(from depthData: AVDepthData, targetExtent: CGRect) -> CIImage? {
        guard let rawDepth = CIImage(depthData: depthData, options: nil) else { return nil }
        var mask = rawDepth
        let depthExtent = rawDepth.extent
        guard depthExtent.width > 1, depthExtent.height > 1 else { return nil }
        let scaleX = targetExtent.width / depthExtent.width
        let scaleY = targetExtent.height / depthExtent.height
        mask = mask.transformed(by: CGAffineTransform(scaleX: scaleX, y: scaleY))
        let scaledExtent = mask.extent
        mask = mask.transformed(by: CGAffineTransform(
            translationX: targetExtent.minX - scaledExtent.minX,
            y: targetExtent.minY - scaledExtent.minY
        ))
        if let inverted = CIFilter(name: "CIColorInvert", parameters: [kCIInputImageKey: mask])?.outputImage {
            mask = inverted
        }
        if let adjusted = CIFilter(name: "CIColorControls", parameters: [
            kCIInputImageKey: mask,
            kCIInputSaturationKey: 0.0,
            kCIInputContrastKey: 1.6,
            kCIInputBrightnessKey: 0.05
        ])?.outputImage {
            mask = adjusted
        }
        return mask.cropped(to: targetExtent)
    }

    /// 초점 포인트 중심의 방사형 폴백 마스크 (중앙 검정 = 선명, 주변 흰색 = 흐림).
    /// `focusPoint`는 뷰에서 탭한 정규화 좌표(0...1, 좌상단 원점)이며 기본값은 중앙(0.5, 0.5).
    private func radialFocusMask(extent: CGRect, focusPoint: CGPoint?) -> CIImage? {
        let point = focusPoint ?? CGPoint(x: 0.5, y: 0.5)
        let nx = min(1.0, max(0.0, point.x))
        let ny = min(1.0, max(0.0, point.y))
        // 뷰 좌표(좌상단 원점) → Core Image 좌표(좌하단 원점)
        let center = CIVector(
            x: extent.minX + nx * extent.width,
            y: extent.minY + (1.0 - ny) * extent.height,
            z: 0,
            w: 0
        )
        let minSide = min(extent.width, extent.height)
        let innerRadius = minSide * 0.16
        let outerRadius = minSide * 0.52
        guard let gradient = CIFilter(name: "CIRadialGradient", parameters: [
            kCIInputCenterKey: center,
            "inputRadius0": innerRadius,
            "inputRadius1": outerRadius,
            "inputColor0": CIColor(red: 0, green: 0, blue: 0, alpha: 1),
            "inputColor1": CIColor(red: 1, green: 1, blue: 1, alpha: 1)
        ])?.outputImage else {
            return nil
        }
        return gradient.cropped(to: extent)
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
