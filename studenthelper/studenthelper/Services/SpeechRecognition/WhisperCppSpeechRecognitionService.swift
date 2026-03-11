import Foundation

struct WhisperCppSpeechRecognitionService: SpeechRecognitionService {
    // This callback can be wired to a real whisper.cpp bridge later.
    let localInference: ((URL, [SupportedLanguage]) async throws -> TranscriptResult)?

    init(localInference: ((URL, [SupportedLanguage]) async throws -> TranscriptResult)? = nil) {
        self.localInference = localInference
    }

    func transcribeAudio(
        fileURL: URL,
        preferredLanguages: [SupportedLanguage],
        onProgress: @escaping @Sendable (Double) -> Void
    ) async throws -> TranscriptResult {
        guard let localInference else {
            throw SpeechRecognitionError.localEngineNotAvailable
        }

        onProgress(0.1)
        let result = try await localInference(fileURL, preferredLanguages)
        onProgress(1.0)
        return result
    }
}
