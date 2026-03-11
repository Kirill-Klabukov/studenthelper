import AVFoundation
import Combine
import Foundation

@MainActor
final class AudioPlayerManager: ObservableObject {
    @Published private(set) var isPlaying = false
    @Published private(set) var duration: TimeInterval = 0
    @Published private(set) var currentTime: TimeInterval = 0

    private var player: AVPlayer?
    private var timeObserverToken: Any?

    deinit {
        if let timeObserverToken {
            player?.removeTimeObserver(timeObserverToken)
        }
    }

    func load(url: URL) {
        if let timeObserverToken {
            player?.removeTimeObserver(timeObserverToken)
            self.timeObserverToken = nil
        }

        let item = AVPlayerItem(url: url)
        let newPlayer = AVPlayer(playerItem: item)
        player = newPlayer
        isPlaying = false
        currentTime = 0

        let loadedDuration = item.asset.duration.seconds
        duration = loadedDuration.isFinite ? loadedDuration : 0

        let interval = CMTime(seconds: 0.2, preferredTimescale: CMTimeScale(NSEC_PER_SEC))
        timeObserverToken = newPlayer.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            guard let self else { return }
            self.currentTime = time.seconds.isFinite ? max(0, time.seconds) : 0

            if let total = self.player?.currentItem?.duration.seconds, total.isFinite {
                self.duration = max(0, total)
            }
        }
    }

    func play() {
        player?.play()
        isPlaying = true
    }

    func pause() {
        player?.pause()
        isPlaying = false
    }

    func togglePlayback() {
        isPlaying ? pause() : play()
    }

    func seek(to time: TimeInterval) {
        let clamped = max(0, min(time, duration > 0 ? duration : time))
        player?.seek(to: CMTime(seconds: clamped, preferredTimescale: 600))
        currentTime = clamped
    }
}
