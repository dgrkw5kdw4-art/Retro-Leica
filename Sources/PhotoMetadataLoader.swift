import Foundation
import ImageIO
import UIKit

/// 앨범 사진 EXIF에서 읽은 스펙 + GPS 좌표.
struct LoadedPhotoMetadata {
    let metadata: PhotoEXIFMetadata
    let latitude: Double?
    let longitude: Double?
}

/// 앨범 사진 데이터(JPEG/HEIC 등)의 EXIF에서 초점거리·조리개·셔터·ISO·촬영일시·GPS 좌표를 읽어온다.
/// 값이 없으면 nil로 두어 PostEditorSheet에서 사용자가 직접 편집할 수 있게 한다.
enum PhotoMetadataLoader {

    static func load(from data: Data) -> LoadedPhotoMetadata {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] else {
            return LoadedPhotoMetadata(metadata: .empty, latitude: nil, longitude: nil)
        }
        let exif = properties[kCGImagePropertyExifDictionary] as? [CFString: Any] ?? [:]
        let tiff = properties[kCGImagePropertyTIFFDictionary] as? [CFString: Any] ?? [:]
        let gps = properties[kCGImagePropertyGPSDictionary] as? [CFString: Any] ?? [:]

        let focal = doubleValue(exif[kCGImagePropertyExifFocalLenIn35mmFilm])
            ?? doubleValue(exif[kCGImagePropertyExifFocalLength])
        let aperture = doubleValue(exif[kCGImagePropertyExifFNumber])
        let exposure = doubleValue(exif[kCGImagePropertyExifExposureTime])
        let iso = isoValue(exif[kCGImagePropertyExifISOSpeedRatings])
        let dateString = (exif[kCGImagePropertyExifDateTimeOriginal] as? String)
            ?? (tiff[kCGImagePropertyTIFFDateTime] as? String)
        let captureDate = dateString.flatMap { PhotoEXIFMetadata.parseExifDateString($0) }

        let latitudeRaw = doubleValue(gps[kCGImagePropertyGPSLatitude])
        let latRef = (gps[kCGImagePropertyGPSLatitudeRef] as? String)?.uppercased()
        let longitudeRaw = doubleValue(gps[kCGImagePropertyGPSLongitude])
        let lonRef = (gps[kCGImagePropertyGPSLongitudeRef] as? String)?.uppercased()
        let latitude = latitudeRaw.map { latRef == "S" ? -abs($0) : abs($0) }
        let longitude = longitudeRaw.map { lonRef == "W" ? -abs($0) : abs($0) }

        let metadata = PhotoEXIFMetadata(
            focalLengthMM: focal,
            aperture: aperture,
            exposureSeconds: exposure,
            iso: iso,
            captureDate: captureDate
        )
        return LoadedPhotoMetadata(metadata: metadata, latitude: latitude, longitude: longitude)
    }

    private static func doubleValue(_ raw: Any?) -> Double? {
        if let value = raw as? Double { return value }
        if let number = raw as? NSNumber { return number.doubleValue }
        if let text = raw as? String { return Double(text) }
        return nil
    }

    private static func isoValue(_ raw: Any?) -> Int? {
        if let numbers = raw as? [NSNumber], let first = numbers.first {
            return first.intValue
        }
        if let number = raw as? NSNumber {
            return number.intValue
        }
        if let values = raw as? [Double], let first = values.first {
            return Int(first.rounded())
        }
        if let text = raw as? String {
            return PhotoEXIFMetadata.parseISO(text)
        }
        return nil
    }
}
