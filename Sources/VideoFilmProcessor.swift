import Foundation
import AVFoundation
import CoreImage
import UIKit

/// 빈티지 캠코더로 녹화한 원본 동영상에 선택한 필름 룩 색감·그레인과
/// 90s 캠코더 타임코드/날짜 오버레이를 `AVMutableVideoComposition` + `CIFilter`로 입혀 저장한다.
enum VideoFilmProcessor {

    /// 녹화 원본 URL을 후처리해 새 mp4 URL을 반환한다. 실패하면 nil(호출부에서 원본 폴백).
    static func process(recordedURL: URL, settings: RetroSettings, timestamp: Date = Date()) -> URL? {
        let asset = AVURLAsset(url: recordedURL)
        let videoTracks = asset.tracks(withMediaType: .video)
        guard let track = videoTracks.first else { return nil }

        let naturalSize = track.naturalSize
        let transformed = naturalSize.applying(track.preferredTransform)
        let renderSize = CGSize(width: abs(transformed.width), height: abs(transformed.height))
        guard renderSize.width >= 2, renderSize.height >= 2 else { return nil }

        let recipe = VideoGradeRecipe.make(settings: settings, timestamp: timestamp)
        let engine = RetroFilterEngine.shared
        let overlayImage: CIImage? = {
            guard recipe.camcorderOverlayEnabled else { return nil }
            guard let overlayUIImage = CamcorderOverlayRenderer.makeOverlayImage(size: renderSize, lines: recipe.overlayLines) else {
                return nil
            }
            return CIImage(image: overlayUIImage)
        }()

        let composition = AVMutableVideoComposition(asset: asset) { request in
            let source = request.sourceImage
            let extent = source.extent
            let filtered = engine.applyFilmLook(
                to: source,
                look: recipe.look,
                grainStrength: recipe.grainStrength,
                vignetteStrength: recipe.vignetteStrength,
                exposureEV: recipe.exposureEV
            )
            var output = engine.blend(original: source, filtered: filtered, intensity: recipe.intensity)
            if let overlayImage = overlayImage {
                let aligned = overlayImage.transformed(by: CGAffineTransform(translationX: extent.minX, y: extent.minY))
                if let composited = CIFilter(name: "CISourceOverCompositing", parameters: [
                    kCIInputImageKey: aligned,
                    kCIInputBackgroundImageKey: output
                ])?.outputImage {
                    output = composited
                }
            }
            request.finish(with: output.cropped(to: extent), context: nil)
        }
        composition.renderSize = renderSize
        let fps = track.nominalFrameRate > 0 ? track.nominalFrameRate : 30.0
        composition.frameDuration = CMTime(value: 1, timescale: CMTimeScale(fps.rounded()))

        let outputURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("RetroLeicaCam-graded-\(UUID().uuidString).mp4")
        guard let exportSession = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetHighestQuality) else {
            return nil
        }
        exportSession.outputURL = outputURL
        exportSession.outputFileType = AVFileType.mp4
        exportSession.videoComposition = composition
        exportSession.shouldOptimizeForNetworkUse = true

        let semaphore = DispatchSemaphore(value: 0)
        exportSession.exportAsynchronously {
            semaphore.signal()
        }
        semaphore.wait()
        guard exportSession.status == .completed else { return nil }
        return outputURL
    }

    /// 동영상 길이(초)
    static func durationSeconds(of url: URL) -> Double {
        let asset = AVURLAsset(url: url)
        let seconds = CMTimeGetSeconds(asset.duration)
        return seconds.isFinite && seconds > 0 ? seconds : 0
    }

    /// 필름 롤 썸네일용 첫 프레임 JPEG 데이터
    static func thumbnailData(from url: URL, maxDimension: CGFloat = 640) -> Data? {
        let asset = AVURLAsset(url: url)
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: maxDimension, height: maxDimension)
        let time = CMTimeMakeWithSeconds(0.1, preferredTimescale: 600)
        guard let cgImage = try? generator.copyCGImage(at: time, actualTime: nil) else { return nil }
        let image = UIImage(cgImage: cgImage, scale: 1, orientation: .up)
        return image.jpegData(compressionQuality: 0.82)
    }
}
