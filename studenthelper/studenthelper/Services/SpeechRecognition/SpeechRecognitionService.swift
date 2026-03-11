import Foundation

protocol SpeechRecognitionService {
    func transcribeAudio(
        fileURL: URL,
        preferredLanguages: [SupportedLanguage],
        onProgress: @escaping @Sendable (Double) -> Void
    ) async throws -> TranscriptResult
}

enum SpeechRecognitionError: LocalizedError {
    case localEngineNotAvailable
    case remoteAPIKeyMissing
    case noSegmentsProduced

    var errorDescription: String? {
        switch self {
        case .localEngineNotAvailable:
            return "Local Whisper.cpp engine is not configured."
        case .remoteAPIKeyMissing:
            return "OpenAI API key missing. Set OPENAI_API_KEY in your app configuration."
        case .noSegmentsProduced:
            return "No transcript segments were produced."
        }
    }
}
