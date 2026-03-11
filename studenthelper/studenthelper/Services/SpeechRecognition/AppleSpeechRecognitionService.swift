import Foundation
import Speech
import AVFoundation

struct AppleSpeechRecognitionService: SpeechRecognitionService {
    func transcribeAudio(
        fileURL: URL,
        preferredLanguages: [SupportedLanguage],
        onProgress: @escaping @Sendable (Double) -> Void
    ) async throws -> TranscriptResult {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            throw NSError(domain: "AppleSpeech", code: 404, userInfo: [NSLocalizedDescriptionKey: "Audio file not found at path: \(fileURL.path)"])
        }

        var lastError: Error?
        let locales = prioritizedLocales(from: preferredLanguages)

        for (index, locale) in locales.enumerated() {
            do {
                let result = try await transcribeWithLocale(
                    fileURL: fileURL,
                    locale: locale,
                    onProgress: { progress in
                        let weighted = (Double(index) + progress) / Double(max(locales.count, 1))
                        onProgress(min(0.98, weighted))
                    }
                )
                onProgress(1.0)
                return result
            } catch {
                lastError = error
            }
        }

        throw lastError ?? SpeechRecognitionError.localEngineNotAvailable
    }

    private func transcribeWithLocale(
        fileURL: URL,
        locale: Locale,
        onProgress: @escaping @Sendable (Double) -> Void
    ) async throws -> TranscriptResult {
        guard let recognizer = SFSpeechRecognizer(locale: locale) else {
            throw SpeechRecognitionError.localEngineNotAvailable
        }

        guard recognizer.isAvailable else {
            throw SpeechRecognitionError.localEngineNotAvailable
        }

        let request = SFSpeechURLRecognitionRequest(url: fileURL)
        request.shouldReportPartialResults = false
        request.requiresOnDeviceRecognition = false
        request.taskHint = .dictation
        if #available(iOS 16.0, *) {
            request.addsPunctuation = true
        }

        return try await withCheckedThrowingContinuation { continuation in
            var isResumed = false

            recognizer.recognitionTask(with: request) { result, error in
                if let error {
                    if !isResumed {
                        isResumed = true
                        let nsError = error as NSError
                        let detailedError = NSError(
                            domain: "AppleSpeech",
                            code: nsError.code,
                            userInfo: [
                                NSLocalizedDescriptionKey: "Speech recognition failed for locale \(locale.identifier): \(error.localizedDescription)",
                                NSUnderlyingErrorKey: error
                            ]
                        )
                        continuation.resume(throwing: detailedError)
                    }
                    return
                }

                guard let result else { return }

                if result.isFinal {
                    let segments = result.bestTranscription.segments.map { segment in
                        TranscriptSegment(
                            startTime: segment.timestamp,
                            endTime: segment.timestamp + segment.duration,
                            text: segment.substring,
                            confidenceScore: Double(segment.confidence)
                        )
                    }

                    let detectedLanguage = SupportedLanguage.detect(from: locale.languageCode)

                    if !isResumed {
                        isResumed = true
                        continuation.resume(returning: TranscriptResult(
                            detectedLanguage: detectedLanguage,
                            segments: segments.isEmpty ? [
                                TranscriptSegment(
                                    startTime: 0,
                                    endTime: 0,
                                    text: result.bestTranscription.formattedString,
                                    confidenceScore: 0.8
                                )
                            ] : segments
                        ))
                    }
                }

                onProgress(result.isFinal ? 1.0 : 0.6)
            }
        }
    }

    private func prioritizedLocales(from preferredLanguages: [SupportedLanguage]) -> [Locale] {
        var codes: [String] = []

        for language in preferredLanguages {
            switch language {
            case .russian:
                codes.append("ru-RU")
            case .english:
                codes.append(contentsOf: ["en-US", "en-GB"])
            case .slovak:
                codes.append("sk-SK")
            case .unknown:
                break
            }
        }

        // Add broad fallback locales for robustness.
        codes.append(contentsOf: ["en-US", "ru-RU", "sk-SK"])

        var seen: Set<String> = []
        return codes.compactMap { code in
            guard seen.insert(code).inserted else { return nil }
            return Locale(identifier: code)
        }
    }
}
