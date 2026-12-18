import Foundation
import CoreLocation

/// 촬영 장소 각인용 위치 조회 + 역지오코딩(읽기 좋은 짧은 지역명) 캐시.
/// 권한이 없거나 위치를 못 구해도 조용히 nil을 돌려주어 촬영/저장을 막지 않는다.
final class LocationStampProvider: NSObject, CLLocationManagerDelegate {

    /// 앱 전역에서 공유하는 위치 조회기 (후편집 EXIF GPS 지역명 조회에도 사용)
    static let shared = LocationStampProvider()

    private let manager = CLLocationManager()
    private let geocoder = CLGeocoder()
    private var pendingCompletions: [(String?) -> Void] = []
    private var isRequestingLocation = false
    private var lastRequestedAt: Date?
    private var lastResolvedCoordinate: CLLocationCoordinate2D?

    /// 마지막으로 조회한 읽기 좋은 지역명
    private(set) var cachedLabel: String?

    /// 같은 위치에 대한 재조회를 줄이기 위한 최소 간격(초) · 최소 이동 거리(m)
    private let minRefreshInterval: TimeInterval = 120
    private let minRefreshDistance: CLLocationDistance = 300
    /// 마지막 위치 정보가 이보다 오래되면 새로 요청한다.
    private let staleLocationAge: TimeInterval = 300

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    /// 위치 권한이 허용되어 있는지 (when-in-use / always)
    var hasPermission: Bool {
        let status = manager.authorizationStatus
        return status == .authorizedWhenInUse || status == .authorizedAlways
    }

    /// 현재/마지막 위치의 짧은 지역명을 비동기 조회한다. 결과가 없으면 nil.
    /// 권한이 거부되어 있으면 즉시 nil로 완료된다.
    func requestCurrentPlace(force: Bool = false, completion: @escaping (String?) -> Void) {
        let status = manager.authorizationStatus
        switch status {
        case .notDetermined:
            pendingCompletions.append(completion)
            manager.requestWhenInUseAuthorization()
            return
        case .denied, .restricted:
            completion(nil)
            return
        case .authorizedWhenInUse, .authorizedAlways:
            break
        @unknown default:
            completion(nil)
            return
        }

        // 잠시 전에 같은 위치에서 조회한 지역명이 있으면 캐시를 바로 돌려준다.
        if !force,
           let label = cachedLabel,
           let requestedAt = lastRequestedAt,
           Date().timeIntervalSince(requestedAt) < minRefreshInterval,
           let current = manager.location,
           let last = lastResolvedCoordinate {
            let lastLocation = CLLocation(latitude: last.latitude, longitude: last.longitude)
            if current.distance(from: lastLocation) < minRefreshDistance {
                completion(label)
                return
            }
        }

        pendingCompletions.append(completion)
        guard !isRequestingLocation else { return }
        isRequestingLocation = true
        lastRequestedAt = Date()

        if let location = manager.location, location.horizontalAccuracy >= 0,
           Date().timeIntervalSince(location.timestamp) < staleLocationAge {
            resolve(location: location)
        } else {
            manager.requestLocation()
        }
    }

    /// 좌표 → 짧은 지역명을 비동기로 조회한다. (후편집 EXIF GPS 좌표용)
    func resolvePlace(latitude: Double, longitude: Double, completion: @escaping (String?) -> Void) {
        let location = CLLocation(latitude: latitude, longitude: longitude)
        geocoder.reverseGeocodeLocation(location, preferredLocale: Locale(identifier: "ko_KR")) { [weak self] placemarks, _ in
            let label = placemarks?.first.flatMap { Self.formatShortPlace($0) }
            if let label = label {
                self?.cachedLabel = label
            }
            DispatchQueue.main.async {
                completion(label)
            }
        }
    }

    private func resolve(location: CLLocation) {
        lastResolvedCoordinate = location.coordinate
        geocoder.reverseGeocodeLocation(location, preferredLocale: Locale(identifier: "ko_KR")) { [weak self] placemarks, _ in
            guard let self else { return }
            let label = placemarks?.first.flatMap { Self.formatShortPlace($0) }
            if let label = label {
                self.cachedLabel = label
            }
            self.isRequestingLocation = false
            let completions = self.pendingCompletions
            self.pendingCompletions = []
            let result = label ?? self.cachedLabel
            DispatchQueue.main.async {
                for completion in completions {
                    completion(result)
                }
            }
        }
    }

    private func finishWithCached() {
        isRequestingLocation = false
        let completions = pendingCompletions
        pendingCompletions = []
        let label = cachedLabel
        DispatchQueue.main.async {
            for completion in completions {
                completion(label)
            }
        }
    }

    // MARK: - CLLocationManagerDelegate

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            if !pendingCompletions.isEmpty && !isRequestingLocation {
                isRequestingLocation = true
                lastRequestedAt = Date()
                manager.requestLocation()
            }
        case .denied, .restricted:
            finishWithCached()
        case .notDetermined:
            break
        @unknown default:
            finishWithCached()
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else {
            finishWithCached()
            return
        }
        resolve(location: location)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        finishWithCached()
    }

    // MARK: - Place formatting

    private static let metroSuffixes = ["특별자치시", "특별자치도", "특별시", "광역시", "도"]
    private static let metroAdminKeywords = ["서울", "부산", "대구", "인천", "광주", "대전", "울산", "세종"]

    /// CLPlacemark → 읽기 좋은 짧은 지역명 (예: "이천시 신둔면", "부산 수영구 광안동").
    static func formatShortPlace(_ placemark: CLPlacemark) -> String? {
        let adminRaw = (placemark.administrativeArea ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let locality = (placemark.locality ?? placemark.subAdministrativeArea ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let sub = (placemark.subLocality ?? placemark.thoroughfare ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let adminShort = shortenAdmin(adminRaw)

        var parts: [String] = []
        // "경기도 이천시"처럼 도 아래의 시라면 도 이름은 생략하고 "이천시 신둔면"으로.
        // "부산광역시 수영구"처럼 광역시 아래의 구라면 "부산 수영구"로.
        let isMetroAdmin = metroAdminKeywords.contains { adminShort.contains($0) }
        let skipAdmin = locality.hasSuffix("시") && !isMetroAdmin
        if !adminShort.isEmpty && !skipAdmin {
            parts.append(adminShort)
        }
        if !locality.isEmpty && locality != adminShort {
            parts.append(locality)
        }
        if !sub.isEmpty && sub != locality && sub != adminShort {
            parts.append(sub)
        }

        if parts.isEmpty {
            let fallback = (placemark.name ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !fallback.isEmpty else { return nil }
            return String(fallback.prefix(40))
        }
        return StampFormatter.normalizePlace(parts.joined(separator: " "))
    }

    private static func shortenAdmin(_ admin: String) -> String {
        guard !admin.isEmpty else { return "" }
        for suffix in metroSuffixes where admin.hasSuffix(suffix) {
            return String(admin.dropLast(suffix.count))
        }
        return admin
    }
}
