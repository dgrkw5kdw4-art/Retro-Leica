import Foundation
import AVFoundation
import UIKit
import QuartzCore

/// 외부 음원 파일 없이 메모리 상에서 합성한 16-bit PCM WAV `Data`를
/// `AVAudioPlayer(data:)`로 재생하는 기계식 사운드 엔진.
///
/// - 브랜드(`CameraBrandTheme`)별 셔터음: Leica `tchak` · Canon/Nikon/Fuji/Contax `ka-chak` ·
///   Hasselblad `klunk` · Polaroid `chik-whir` · CCD `click`
/// - 다이얼/필터/줌/조리개 변경 시 짧은 기계식 클릭 틱 + `UIImpactFeedbackGenerator` 햅틱
final class ShutterSoundEngine {

    static let shared = ShutterSoundEngine()

    private let playerQueue = DispatchQueue(label: "com.retroleicacam.sound", qos: .userInteractive)
    private var wavCache: [String: Data] = [:]
    private var activePlayers: [AVAudioPlayer] = []
    private var lastDialTickTime: CFTimeInterval = 0
    private let dialThrottleInterval: CFTimeInterval = 0.04

    private init() {}

    // MARK: - Public API

    /// 브랜드 테마에 맞는 기계식 셔터음을 재생한다.
    func playShutter(for theme: CameraBrandTheme, enabled: Bool) {
        guard enabled else { return }
        let profile = ShutterSoundCatalog.profile(for: theme)
        play(profile: profile)
    }

    /// 필름 룩에 맞는 셔터음을 재생한다 (룩 → 브랜드 테마 매핑).
    func playShutter(for look: FilmLook, enabled: Bool) {
        playShutter(for: look.brandTheme, enabled: enabled)
    }

    /// 셔터음 + 묵직함에 맞는 햅틱 (Hasselblad는 heavy, 나머지는 medium)
    func playShutterWithHaptic(for theme: CameraBrandTheme, enabled: Bool) {
        guard enabled else { return }
        let style: UIImpactFeedbackGenerator.FeedbackStyle = theme == .hasselblad ? .heavy : .medium
        UIImpactFeedbackGenerator(style: style).impactOccurred()
        playShutter(for: theme, enabled: enabled)
    }

    /// 다이얼/필터/줌/조리개 변경 시 짧은 기계식 클릭 틱 (스로틀로 연속 드래그 소음 방지)
    func playDialClick(enabled: Bool) {
        guard enabled else { return }
        let now = CACurrentMediaTime()
        guard now - lastDialTickTime >= dialThrottleInterval else { return }
        lastDialTickTime = now
        play(profile: ShutterSoundCatalog.dialClick, volume: 0.55)
    }

    /// 다이얼 클릭 틱 + 가벼운 햅틱
    func playDialClickWithHaptic(enabled: Bool) {
        guard enabled else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        playDialClick(enabled: enabled)
    }

    /// 사운드 ON 전환 직후 미리듣기용 클릭 (스로틀 무시)
    func playTogglePreview(enabled: Bool) {
        guard enabled else { return }
        lastDialTickTime = 0
        play(profile: ShutterSoundCatalog.dialClick, volume: 0.65)
    }

    // MARK: - Playback

    private func play(profile: ShutterSoundProfile, volume: Float = 0.95) {
        playerQueue.async { [weak self] in
            guard let self else { return }
            let cacheKey = "\(profile.style.rawValue)-\(profile.displayName)"
            let data: Data
            if let cached = self.wavCache[cacheKey] {
                data = cached
            } else {
                let synthesized = ShutterSoundSynthesizer.wavData(for: profile)
                self.wavCache[cacheKey] = synthesized
                data = synthesized
            }
            do {
                let player = try AVAudioPlayer(data: data)
                player.volume = volume
                player.prepareToPlay()
                player.play()
                DispatchQueue.main.async {
                    self.activePlayers.append(player)
                    if self.activePlayers.count > 6 {
                        self.activePlayers.removeFirst(self.activePlayers.count - 6)
                    }
                }
            } catch {
                // 오디오 재생 실패(무음 모드/오디오 세션 오류 등)는 조용히 무시한다.
            }
        }
    }
}
