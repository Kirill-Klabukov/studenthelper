import Foundation

struct HybridSpeechRecognitionService: SpeechRecognitionService {
    let localService: SpeechRecognitionService
    let cloudService: SpeechRecognitionService

    func transcribeAudio(
        fileURL: URL,
        preferredLanguages: [SupportedLanguage],
        onProgress: @escaping @Sendable (Double) -> Void
    ) async throws -> TranscriptResult {
        do {
            return try await localService.transcribeAudio(
                fileURL: fileURL,
                preferredLanguages: preferredLanguages,
                onProgress: onProgress
            )
        } catch {
            return try await cloudService.transcribeAudio(
                fileURL: fileURL,
                preferredLanguages: preferredLanguages,
                onProgress: onProgress
            )
        }
    }
}
