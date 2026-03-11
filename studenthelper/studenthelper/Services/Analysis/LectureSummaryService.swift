import Foundation

protocol LectureSummaryService {
    func generateSummary(
        transcript: [TranscriptSegment],
        language: SupportedLanguage,
        onProgress: @escaping @Sendable (Double) -> Void
    ) async throws -> LectureSummary

    func generateTitle(
        transcript: [TranscriptSegment],
        language: SupportedLanguage
    ) async throws -> String
}

struct DefaultLectureSummaryService: LectureSummaryService {
    func generateSummary(
        transcript: [TranscriptSegment],
        language: SupportedLanguage,
        onProgress: @escaping @Sendable (Double) -> Void
    ) async throws -> LectureSummary {
        onProgress(0.25)
        let summary = localSummaryFallback(from: transcript)
        onProgress(1.0)
        return summary
    }

    func generateTitle(
        transcript: [TranscriptSegment],
        language: SupportedLanguage
    ) async throws -> String {
        localTitleFallback(from: transcript, language: language)
    }

    private func localSummaryFallback(from transcript: [TranscriptSegment]) -> LectureSummary {
        let text = transcript.map(\.text).joined(separator: " ")
        let sentences = text
            .components(separatedBy: CharacterSet(charactersIn: ".!?"))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let summary = sentences.prefix(6).joined(separator: ". ") + (sentences.isEmpty ? "" : ".")
        let words = text
            .lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count > 4 }
        let counts = Dictionary(grouping: words, by: { $0 }).mapValues(\.count)
        let topTerms = counts
            .sorted { lhs, rhs in
                if lhs.value == rhs.value { return lhs.key < rhs.key }
                return lhs.value > rhs.value
            }
            .prefix(10)
            .map(\.key)

        return LectureSummary(
            summary: summary.isEmpty ? "Summary is unavailable." : summary,
            keyConcepts: Array(topTerms.prefix(6)).map { $0.capitalized },
            mainIdeas: Array(sentences.prefix(5)),
            keywords: Array(topTerms)
        )
    }

    private func localTitleFallback(from transcript: [TranscriptSegment], language: SupportedLanguage) -> String {
        let text = transcript.map(\.text).joined(separator: " ")
        let words = text
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count > 5 }
            .prefix(3)

        let prefix: String
        switch language {
        case .russian:
            prefix = "Лекция"
        case .slovak:
            prefix = "Prednaska"
        case .english, .unknown:
            prefix = "Lecture"
        }

        if words.isEmpty {
            return prefix
        }

        return ([prefix] + words.map { $0.capitalized }).joined(separator: " - ")
    }
}

struct OpenRouterLectureSummaryService: LectureSummaryService {
    private let apiKey: String
    private let model: String
    private let session: URLSession
    private let fallbackModels: [String]

    init(
        apiKey: String,
        model: String = "microsoft/phi-3-mini-128k-instruct:free",
        session: URLSession = .shared
    ) {
        self.apiKey = apiKey
        self.model = model
        self.session = session
        self.fallbackModels = [
            model,
            "meta-llama/llama-3.2-3b-instruct:free",
            "google/gemma-2-9b-it:free",
            "qwen/qwen-2.5-7b-instruct:free"
        ]
    }

    func generateSummary(
        transcript: [TranscriptSegment],
        language: SupportedLanguage,
        onProgress: @escaping @Sendable (Double) -> Void
    ) async throws -> LectureSummary {
        let fullText = transcript.map(\.text).joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !fullText.isEmpty else {
            throw NSError(domain: "LectureSummary", code: 1, userInfo: [NSLocalizedDescriptionKey: "Transcript is empty"])
        }

        let languageInstruction = languageInstruction(for: language)
        let prompt = """
        You are an academic assistant helping a student understand a lecture.

        Analyze the following lecture transcript and generate:

        1) A concise summary (5-8 sentences)
        2) Key concepts discussed
        3) Important ideas
        4) Keywords for studying

        Focus on accuracy and clarity.
        \(languageInstruction)

        Return strict JSON with this shape:
        {
          "summary": "...",
          "keyConcepts": ["..."],
          "mainIdeas": ["..."],
          "keywords": ["..."]
        }

        Transcript:
        \(fullText.prefix(12000))
        """

        onProgress(0.2)
        do {
            let raw = try await callOpenRouter(prompt: prompt)
            onProgress(0.8)

            let parsed = parseSummary(from: raw)
            onProgress(1.0)
            return parsed
        } catch {
            onProgress(1.0)
            return localSummaryFallback(from: transcript)
        }
    }

    func generateTitle(
        transcript: [TranscriptSegment],
        language: SupportedLanguage
    ) async throws -> String {
        let fullText = transcript.map(\.text).joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !fullText.isEmpty else {
            return "Untitled Lecture"
        }

        let languageInstruction = languageInstruction(for: language)
        let prompt = """
        You are an academic assistant.
        Based on this lecture transcript, generate one concise and descriptive lecture title (max 10 words).
        Output only the title text, no quotes, no explanations.
        \(languageInstruction)

        Transcript:
        \(fullText.prefix(8000))
        """

        do {
            let raw = try await callOpenRouter(prompt: prompt)
            let title = raw
                .replacingOccurrences(of: "\"", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)

            return title.isEmpty ? "Untitled Lecture" : title
        } catch {
            return localTitleFallback(from: transcript, language: language)
        }
    }

    private func languageInstruction(for language: SupportedLanguage) -> String {
        switch language {
        case .slovak:
            return "Respond in Slovak."
        case .russian:
            return "Respond in Russian."
        case .english, .unknown:
            return "Respond in English."
        }
    }

    private func callOpenRouter(prompt: String) async throws -> String {
        let endpoint = URL(string: "https://openrouter.ai/api/v1/chat/completions")!
        var lastError: Error?

        for candidate in uniqueModels() {
            for attempt in 1...3 {
                var request = URLRequest(url: endpoint)
                request.httpMethod = "POST"
                request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
                request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                request.setValue("https://github.com/lecturemind", forHTTPHeaderField: "HTTP-Referer")
                request.setValue("LectureMind/1.0", forHTTPHeaderField: "X-Title")

                let payload: [String: Any] = [
                    "model": candidate,
                    "messages": [["role": "user", "content": prompt]],
                    "temperature": 0.4,
                    "max_tokens": 1800
                ]

                request.httpBody = try JSONSerialization.data(withJSONObject: payload)

                do {
                    let (data, response) = try await session.data(for: request)
                    guard let http = response as? HTTPURLResponse else {
                        throw NSError(domain: "OpenRouter", code: 1, userInfo: [NSLocalizedDescriptionKey: "Invalid response"])
                    }

                    if http.statusCode == 404 {
                        let errorMsg = String(data: data, encoding: .utf8) ?? "Model not found"
                        lastError = NSError(domain: "OpenRouter", code: 404, userInfo: [NSLocalizedDescriptionKey: "Model unavailable (\(candidate)): \(errorMsg)"])
                        break
                    }

                    if http.statusCode == 429 {
                        let errorMsg = String(data: data, encoding: .utf8) ?? "Rate limited"
                        lastError = NSError(domain: "OpenRouter", code: 429, userInfo: [NSLocalizedDescriptionKey: "Rate Limit (\(candidate)): \(errorMsg)"])

                        if attempt < 3 {
                            try await Task.sleep(nanoseconds: UInt64((2 * attempt) * 1_000_000_000))
                            continue
                        }
                        break
                    }

                    guard (200...299).contains(http.statusCode) else {
                        let errorMsg = String(data: data, encoding: .utf8) ?? "Request failed"
                        throw NSError(domain: "OpenRouter", code: 1, userInfo: [NSLocalizedDescriptionKey: "API Error: \(errorMsg)"])
                    }

                    let decoded = try JSONDecoder().decode(OpenRouterResponse.self, from: data)
                    guard let content = decoded.choices.first?.message.content else {
                        throw NSError(domain: "OpenRouter", code: 2, userInfo: [NSLocalizedDescriptionKey: "No response content"])
                    }
                    return content
                } catch {
                    lastError = error
                    if attempt == 3 {
                        break
                    }
                }
            }
        }

        throw lastError ?? NSError(domain: "OpenRouter", code: 3, userInfo: [NSLocalizedDescriptionKey: "All retry attempts failed"])
    }

    private func uniqueModels() -> [String] {
        var seen: Set<String> = []
        return fallbackModels.filter { seen.insert($0).inserted }
    }

    private func parseSummary(from raw: String) -> LectureSummary {
        if let jsonStart = raw.range(of: "{"),
           let jsonEnd = raw.range(of: "}", options: .backwards),
           jsonStart.lowerBound < jsonEnd.upperBound {
            let jsonString = String(raw[jsonStart.lowerBound...jsonEnd.upperBound])
            if let data = jsonString.data(using: .utf8),
               let parsed = try? JSONDecoder().decode(LectureSummary.self, from: data) {
                return parsed
            }
        }

        let fallback = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return LectureSummary(
            summary: fallback.isEmpty ? "Summary is unavailable." : fallback,
            keyConcepts: [],
            mainIdeas: [],
            keywords: []
        )
    }

    private func localSummaryFallback(from transcript: [TranscriptSegment]) -> LectureSummary {
        let text = transcript.map(\.text).joined(separator: " ")
        let sentences = text
            .components(separatedBy: CharacterSet(charactersIn: ".!?"))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let summary = sentences.prefix(6).joined(separator: ". ") + (sentences.isEmpty ? "" : ".")
        let words = text
            .lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count > 4 }
        let counts = Dictionary(grouping: words, by: { $0 }).mapValues(\.count)
        let topTerms = counts
            .sorted { lhs, rhs in
                if lhs.value == rhs.value { return lhs.key < rhs.key }
                return lhs.value > rhs.value
            }
            .prefix(10)
            .map(\.key)

        return LectureSummary(
            summary: summary.isEmpty ? "Summary is unavailable." : summary,
            keyConcepts: Array(topTerms.prefix(6)).map { $0.capitalized },
            mainIdeas: Array(sentences.prefix(5)),
            keywords: Array(topTerms)
        )
    }

    private func localTitleFallback(from transcript: [TranscriptSegment], language: SupportedLanguage) -> String {
        let text = transcript.map(\.text).joined(separator: " ")
        let words = text
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count > 5 }
            .prefix(3)

        let prefix: String
        switch language {
        case .russian:
            prefix = "Лекция"
        case .slovak:
            prefix = "Prednaska"
        case .english, .unknown:
            prefix = "Lecture"
        }

        if words.isEmpty {
            return prefix
        }

        return ([prefix] + words.map { $0.capitalized }).joined(separator: " - ")
    }
}

private struct OpenRouterResponse: Decodable {
    struct Choice: Decodable {
        struct Message: Decodable {
            let content: String
        }

        let message: Message
    }

    let choices: [Choice]
}
