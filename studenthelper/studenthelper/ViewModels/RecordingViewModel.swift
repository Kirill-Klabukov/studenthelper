import AVFoundation
import Combine
import Foundation

@MainActor
final class RecordingViewModel: ObservableObject {
    @Published var isRecording = false
    @Published var isPaused = false
    @Published var elapsedTime: TimeInterval = 0
    @Published var waveformLevels: [Float] = []
    @Published var selectedLanguage: SupportedLanguage = .unknown
    @Published var permissionDenied = false
    @Published var errorMessage: String?

    private let audioManager: AudioRecordingManager
    private let repository: LectureRepository
    private var currentRecordingURL: URL?

    init(audioManager: AudioRecordingManager, repository: LectureRepository) {
        self.audioManager = audioManager
        self.repository = repository
    }

    func checkPermissionsAndStart() async {
        let granted = await audioManager.requestPermissions()
        if !granted {
            permissionDenied = true
            return
        }

        await startRecording()
    }

    func startRecording() async {
        errorMessage = nil
        let fileName = "lecture_\(Date().timeIntervalSince1970)"

        do {
            currentRecordingURL = try await audioManager.startNewRecording(fileName: fileName)
            isRecording = true
            observeAudioManager()
        } catch {
            errorMessage = "Failed to start recording: \(error.localizedDescription)"
        }
    }

    func pauseRecording() {
        audioManager.pause()
        isPaused = audioManager.isPaused
    }

    func resumeRecording() {
        audioManager.resume()
        isPaused = audioManager.isPaused
    }

    func stopRecording() async -> Lecture? {
        let duration = audioManager.stop()
        isRecording = false
        isPaused = false

        guard let url = currentRecordingURL else { return nil }

        let lecture = Lecture(
            title: "",
            duration: duration,
            language: selectedLanguage,
            audioFileName: url.deletingPathExtension().lastPathComponent
        )

        do {
            try await repository.saveLecture(lecture)
            currentRecordingURL = nil
            return lecture
        } catch {
            errorMessage = "Failed to save lecture: \(error.localizedDescription)"
            return nil
        }
    }

    private func observeAudioManager() {
        Task {
            while isRecording {
                try? await Task.sleep(nanoseconds: 100_000_000)
                elapsedTime = audioManager.elapsedTime
                waveformLevels = audioManager.averagePowerSamples
            }
        }
    }
}
