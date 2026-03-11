import Foundation

struct TranscriptResult: Sendable {
    let detectedLanguage: SupportedLanguage
    let segments: [TranscriptSegment]
}

enum SpeechRecognitionMode {
    case localWhisperCpp
    case openAIWhisperAPI
}

struct AudioChunk: Identifiable {
    let id = UUID()
    let url: URL
    let startOffset: TimeInterval
}
