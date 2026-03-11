import Foundation

struct OpenAIWhisperSpeechRecognitionService: SpeechRecognitionService {
    private let apiKey: String
    private let session: URLSession
    private let chunker = AudioChunker()

    init(apiKey: String, session: URLSession = .shared) {
        self.apiKey = apiKey
        self.session = session
    }

    func transcribeAudio(
        fileURL: URL,
        preferredLanguages: [SupportedLanguage],
        onProgress: @escaping @Sendable (Double) -> Void
    ) async throws -> TranscriptResult {
        guard !apiKey.isEmpty else {
            throw SpeechRecognitionError.remoteAPIKeyMissing
        }

        let chunks = try await chunker.createChunks(from: fileURL)
        guard !chunks.isEmpty else { throw SpeechRecognitionError.noSegmentsProduced }

        var mergedSegments: [TranscriptSegment] = []
        var languageVotes: [SupportedLanguage: Int] = [:]

        for (index, chunk) in chunks.enumerated() {
            let partial = try await transcribeChunk(chunkURL: chunk.url)
            let shifted = partial.segments.map { seg in
                TranscriptSegment(
                    startTime: seg.startTime + chunk.startOffset,
                    endTime: seg.endTime + chunk.startOffset,
                    text: seg.text,
                    confidenceScore: seg.confidenceScore
                )
            }
            mergedSegments.append(contentsOf: shifted)
            languageVotes[partial.detectedLanguage, default: 0] += 1
            onProgress(Double(index + 1) / Double(chunks.count))
        }

        let language = languageVotes.max(by: { $0.value < $1.value })?.key ?? .unknown
        return TranscriptResult(detectedLanguage: language, segments: mergedSegments)
    }

    private func transcribeChunk(chunkURL: URL) async throws -> TranscriptResult {
        let endpoint = URL(string: "https://api.openai.com/v1/audio/transcriptions")!
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")

        let boundary = "Boundary-\(UUID().uuidString)"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        request.httpBody = try buildMultipartBody(fileURL: chunkURL, boundary: boundary)

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw NSError(domain: "OpenAIWhisper", code: 1, userInfo: [NSLocalizedDescriptionKey: String(data: data, encoding: .utf8) ?? "Transcription failed"])
        }

        let decoded = try JSONDecoder().decode(WhisperResponse.self, from: data)
        let language = SupportedLanguage.detect(from: decoded.language)
        let segments = decoded.segments?.map {
            TranscriptSegment(
                startTime: $0.start,
                endTime: $0.end,
                text: $0.text,
                confidenceScore: max(0.0, min(1.0, 1.0 - ($0.avgLogprob ?? -0.5).magnitude / 5.0))
            )
        } ?? [TranscriptSegment(startTime: 0, endTime: 0, text: decoded.text, confidenceScore: 0.6)]

        return TranscriptResult(detectedLanguage: language, segments: segments)
    }

    private func buildMultipartBody(fileURL: URL, boundary: String) throws -> Data {
        var body = Data()

        func append(_ string: String) {
            body.append(string.data(using: .utf8)!)
        }

        append("--\(boundary)\r\n")
        append("Content-Disposition: form-data; name=\"model\"\r\n\r\n")
        append("whisper-1\r\n")

        append("--\(boundary)\r\n")
        append("Content-Disposition: form-data; name=\"response_format\"\r\n\r\n")
        append("verbose_json\r\n")

        append("--\(boundary)\r\n")
        append("Content-Disposition: form-data; name=\"file\"; filename=\"\(fileURL.lastPathComponent)\"\r\n")
        append("Content-Type: audio/m4a\r\n\r\n")
        body.append(try Data(contentsOf: fileURL))
        append("\r\n")

        append("--\(boundary)--\r\n")
        return body
    }
}

private struct WhisperResponse: Decodable {
    struct Segment: Decodable {
        let start: TimeInterval
        let end: TimeInterval
        let text: String
        let avgLogprob: Double?
    }

    let text: String
    let language: String?
    let segments: [Segment]?
}
