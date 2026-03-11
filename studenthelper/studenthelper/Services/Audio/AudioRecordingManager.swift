import AVFoundation
import Combine
import Foundation

@MainActor
final class AudioRecordingManager: NSObject, ObservableObject {
    @Published private(set) var isRecording = false
    @Published private(set) var isPaused = false
    @Published private(set) var elapsedTime: TimeInterval = 0
    @Published private(set) var averagePowerSamples: [Float] = Array(repeating: -60, count: 40)

    let maxDuration: TimeInterval = 2 * 60 * 60

    private var recorder: AVAudioRecorder?
    private var timer: Timer?
    private var startedAt: Date?
    private var accumulatedBeforePause: TimeInterval = 0

    func requestPermissions() async -> Bool {
        await withCheckedContinuation { continuation in
            AVAudioSession.sharedInstance().requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
    }

    func startNewRecording(fileName: String) async throws -> URL {
        try configureSession()
        let outputURL = try recordingURL(fileName: fileName)

        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatLinearPCM),
            AVSampleRateKey: 16_000,
            AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsBigEndianKey: false,
            AVLinearPCMIsFloatKey: false
        ]

        recorder = try AVAudioRecorder(url: outputURL, settings: settings)
        recorder?.isMeteringEnabled = true
        recorder?.prepareToRecord()
        recorder?.record()

        startedAt = Date()
        accumulatedBeforePause = 0
        elapsedTime = 0
        isPaused = false
        isRecording = true
        startTimerLoop()
        return outputURL
    }

    func pause() {
        guard isRecording, !isPaused else { return }
        recorder?.pause()
        accumulatedBeforePause = elapsedTime
        isPaused = true
    }

    func resume() {
        guard isRecording, isPaused else { return }
        startedAt = Date()
        recorder?.record()
        isPaused = false
    }

    func stop() -> TimeInterval {
        timer?.invalidate()
        timer = nil
        recorder?.stop()
        recorder = nil

        isRecording = false
        isPaused = false
        let total = elapsedTime
        accumulatedBeforePause = 0
        startedAt = nil
        elapsedTime = 0
        return total
    }

    private func configureSession() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .spokenAudio, options: [.defaultToSpeaker, .allowBluetooth])
        try session.setPreferredSampleRate(16_000)
        try session.setPreferredInputNumberOfChannels(1)
        try session.setActive(true, options: .notifyOthersOnDeactivation)
    }

    private func recordingURL(fileName: String) throws -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
        guard let docs else {
            throw NSError(domain: "AudioRecordingManager", code: 1, userInfo: [NSLocalizedDescriptionKey: "Missing documents directory"])
        }
        return docs.appendingPathComponent(fileName).appendingPathExtension("caf")
    }

    private func startTimerLoop() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.updateMeters()
            }
        }
    }

    private func updateMeters() {
        guard isRecording else { return }

        if !isPaused, let startedAt {
            elapsedTime = accumulatedBeforePause + Date().timeIntervalSince(startedAt)
        }

        if elapsedTime >= maxDuration {
            _ = stop()
            return
        }

        recorder?.updateMeters()
        let power = recorder?.averagePower(forChannel: 0) ?? -60
        averagePowerSamples.append(power)
        if averagePowerSamples.count > 40 {
            averagePowerSamples.removeFirst(averagePowerSamples.count - 40)
        }
    }
}
