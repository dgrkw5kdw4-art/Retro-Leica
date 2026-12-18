import Foundation
import AVFoundation
import CoreMedia
#if canImport(ObjectiveC)
import ObjectiveC
#endif

/// iPhone 18 Pro(iOS 27+) 6날 물리 가변 조리개 제어 브리지.
///
/// iOS 27 SDK에 추가된 `lensAperture` API는 아직 Xcode SDK에 심볼이 없을 수 있으므로
/// 컴파일 타임 심볼을 직접 참조하지 않고 Objective-C 런타임 셀렉터(`responds(to:)`)와
/// KVC(`value(forKey:)`)로만 접근한다. 지원 여부를 항상 런타임에 확인하므로
/// 어떤 Xcode / GitHub Actions `macos-latest` SDK에서도 안전하게 빌드된다.
enum PhysicalApertureBridge {

    /// iOS 27 `AVCaptureDevice`의 조리개 포함 커스텀 노출 설정 셀렉터
    static let customExposureWithApertureSelectorName = "setExposureModeCustomWithDuration:iso:lensAperture:completionHandler:"
    /// KVC로 노출되는 추천/지원 조리개 스톱 키
    static let recommendedLensAperturesKey = "recommendedLensApertures"
    static let supportedLensAperturesKey = "supportedLensApertures"

    /// 이 기기·렌즈가 실제 물리 가변 조리개 제어를 지원하는지 런타임에 확인한다.
    static func isSupported(by device: AVCaptureDevice) -> Bool {
        #if canImport(ObjectiveC)
        let selector = NSSelectorFromString(customExposureWithApertureSelectorName)
        guard device.responds(to: selector) else { return false }
        // 스톱 목록을 노출하지 않더라도 커스텀 셀렉터 자체가 있으면 조리개 제어 가능 기기로 본다.
        return true
        #else
        return false
        #endif
    }

    /// 기기가 노출한 조리개 스톱 중 iPhone 18 Pro 하드웨어 스톱과 일치하는 목록.
    static func availableApertures(on device: AVCaptureDevice) -> [PhysicalAperture] {
        #if canImport(ObjectiveC)
        let values = availableApertureValues(on: device)
        let matched = PhysicalAperture.matching(fNumbers: values)
        if !matched.isEmpty { return matched }
        // 추천값이 단일 스톱으로만 노출되는 경우 가장 가까운 하드웨어 스톱으로 매핑한다.
        var nearest: [PhysicalAperture] = []
        for value in values {
            if let stop = PhysicalAperture.iPhone18ProStops.min(by: {
                abs(($0.fNumber ?? 0) - value) < abs(($1.fNumber ?? 0) - value)
            }) {
                nearest.append(stop)
            }
        }
        let unique = Set(nearest)
        return PhysicalAperture.iPhone18ProStops.filter { unique.contains($0) }
        #else
        return []
        #endif
    }

    #if canImport(ObjectiveC)
    private static func availableApertureValues(on device: AVCaptureDevice) -> [Double] {
        // KVC 키가 없으면 NSUnknownKeyException이 나므로 responds(to:)로 먼저 걸러낸다.
        for key in [recommendedLensAperturesKey, supportedLensAperturesKey] {
            guard device.responds(to: NSSelectorFromString(key)) else { continue }
            guard let raw = device.value(forKey: key) else { continue }
            let values = extractDoubles(from: raw)
            if !values.isEmpty { return values }
        }
        return []
    }

    private static func extractDoubles(from raw: Any) -> [Double] {
        if let numbers = raw as? [NSNumber] { return numbers.map { $0.doubleValue } }
        if let doubles = raw as? [Double] { return doubles }
        if let number = raw as? NSNumber { return [number.doubleValue] }
        if let array = raw as? NSArray {
            return array.compactMap { ($0 as? NSNumber)?.doubleValue }
        }
        return []
    }

    /// `-setExposureModeCustomWithDuration:iso:lensAperture:completionHandler:`의 C 함수 포인터 타입.
    /// 완료 핸들러는 사용하지 않으므로(nil) 블록 포인터 자리는 ABI가 같은 `AnyObject?`로 받는다.
    private typealias SetExposureCustomWithApertureIMP = @convention(c) (
        AnyObject,
        Selector,
        CMTime,
        Float,
        Float,
        AnyObject?
    ) -> Void

    /// 실기기(iOS 27+)에서 물리 조리개를 적용한다. 셀렉터가 없으면 아무것도 하지 않고 false.
    /// 호출 전 `device.lockForConfiguration()`이 걸려 있어야 한다.
    @discardableResult
    static func apply(aperture: Float, duration: CMTime, iso: Float, on device: AVCaptureDevice) -> Bool {
        let selector = NSSelectorFromString(customExposureWithApertureSelectorName)
        guard device.responds(to: selector),
              let method = class_getInstanceMethod(type(of: device), selector) else {
            return false
        }
        let imp = method_getImplementation(method)
        let function = unsafeBitCast(imp, to: SetExposureCustomWithApertureIMP.self)
        function(device, selector, duration, iso, aperture, nil)
        return true
    }
    #else
    @discardableResult
    static func apply(aperture: Float, duration: CMTime, iso: Float, on device: AVCaptureDevice) -> Bool {
        return false
    }
    #endif
}
