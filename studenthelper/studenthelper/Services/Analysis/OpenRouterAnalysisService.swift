import Foundation

struct OpenRouterAnalysisService: LectureAnalysisService {
    private let apiKey: String
    private let model: String
    private let session: URLSession
    private let fallbackModels: [String]
    
    init(apiKey: String, model: String = "microsoft/phi-3-mini-128k-instruct:free", session: URLSession = .shared) {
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
    
    func generateReport(
        titleHint: String,
        transcript: [TranscriptSegment],
        language: SupportedLanguage,
        onProgress: @escaping @Sendable (Double) -> Void
    ) async throws -> LectureReport {
        let processor = TranscriptProcessor()
        
        onProgress(0.1)
        let cleaned = processor.cleanTranscript(transcript)
        let transcriptText = cleaned.map(\.text).joined(separator: " ")
        
        onProgress(0.3)
        
        let prompt = buildPrompt(transcriptText: transcriptText, language: language)
        do {
            let response = try await callOpenRouter(prompt: prompt)
            onProgress(0.8)

            let report = parseResponse(response: response, titleHint: titleHint, language: language)
            onProgress(1.0)
            return report
        } catch {
            // If all remote models fail, continue with local heuristic report generation.
            return try await DefaultLectureAnalysisService(provider: .heuristic).generateReport(
                titleHint: titleHint,
                transcript: cleaned,
                language: language,
                onProgress: onProgress
            )
        }
    }
    
    private func buildPrompt(transcriptText: String, language: SupportedLanguage) -> String {
        let langInstruction: String
        switch language {
        case .slovak:
            langInstruction = "Please respond in Slovak language."
        case .russian:
            langInstruction = "Please respond in Russian language."
        case .english, .unknown:
            langInstruction = "Please respond in English language."
        }
        
        return """
        You are an expert educational assistant. Analyze the following lecture transcript and create a comprehensive study report.
        
        \(langInstruction)
        
        Provide a structured analysis with:
        1. A clear summary (2-3 sentences)
        2. Key concepts (list 5-10 main topics)
        3. Important definitions (extract any definitions mentioned)
        4. Important points (bullet points of crucial information)
        5. Potential exam questions (5-8 questions)
        6. Keywords (10-15 relevant terms)
        7. Flashcards (5-10 Q&A pairs for studying)
        
        Lecture transcript:
        \(transcriptText.prefix(8000))
        
        Format your response as JSON with this structure:
        {
          "title": "Suggested lecture title",
          "summary": "Brief summary",
          "keyConcepts": ["concept1", "concept2", ...],
          "definitions": ["definition1", "definition2", ...],
          "importantPoints": ["point1", "point2", ...],
          "examQuestions": ["question1", "question2", ...],
          "keywords": ["keyword1", "keyword2", ...],
          "flashcards": [
            {"question": "Q1", "answer": "A1"},
            {"question": "Q2", "answer": "A2"}
          ]
        }
        """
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
                    "messages": [
                        ["role": "user", "content": prompt]
                    ],
                    "temperature": 0.7,
                    "max_tokens": 4000
                ]

                request.httpBody = try JSONSerialization.data(withJSONObject: payload)

                do {
                    let (data, response) = try await session.data(for: request)
                    guard let http = response as? HTTPURLResponse else {
                        let errorMsg = String(data: data, encoding: .utf8) ?? "Request failed"
                        throw NSError(domain: "OpenRouter", code: 1, userInfo: [NSLocalizedDescriptionKey: "API Error: \(errorMsg)"])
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
                            let delay = TimeInterval(2 * attempt)
                            try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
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
    
    private func parseResponse(response: String, titleHint: String, language: SupportedLanguage) -> LectureReport {
        // Try to parse JSON response
        if let jsonStart = response.range(of: "{"),
           let jsonEnd = response.range(of: "}", options: .backwards),
           jsonStart.lowerBound < jsonEnd.upperBound {
            let jsonString = String(response[jsonStart.lowerBound...jsonEnd.upperBound])
            if let data = jsonString.data(using: .utf8),
               let parsed = try? JSONDecoder().decode(AIReportResponse.self, from: data) {
                let flashcards = parsed.flashcards.map {
                    Flashcard(question: $0.question, answer: $0.answer)
                }
                return LectureReport(
                    title: parsed.title.isEmpty ? (titleHint.isEmpty ? "Lecture" : titleHint) : parsed.title,
                    summary: parsed.summary,
                    keyConcepts: parsed.keyConcepts,
                    definitions: parsed.definitions,
                    importantPoints: parsed.importantPoints,
                    examQuestions: parsed.examQuestions,
                    keywords: parsed.keywords,
                    flashcards: flashcards
                )
            }
        }
        
        // Fallback: use heuristic parsing
        return DefaultLectureAnalysisService(provider: .heuristic).parseHeuristically(
            response: response,
            titleHint: titleHint,
            language: language
        )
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

private struct AIReportResponse: Decodable {
    struct FlashcardPair: Decodable {
        let question: String
        let answer: String
    }
    
    let title: String
    let summary: String
    let keyConcepts: [String]
    let definitions: [String]
    let importantPoints: [String]
    let examQuestions: [String]
    let keywords: [String]
    let flashcards: [FlashcardPair]
}

extension DefaultLectureAnalysisService {
    func parseHeuristically(response: String, titleHint: String, language: SupportedLanguage) -> LectureReport {
        let lines = response.components(separatedBy: .newlines).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        
        let fallbackTitle: String
        switch language {
        case .slovak: fallbackTitle = "Prednáška"
        case .russian: fallbackTitle = "Лекция"
        default: fallbackTitle = "Lecture"
        }
        
        return LectureReport(
            title: titleHint.isEmpty ? fallbackTitle : titleHint,
            summary: lines.prefix(3).joined(separator: " "),
            keyConcepts: Array(lines.prefix(8)),
            definitions: [],
            importantPoints: Array(lines.prefix(10)),
            examQuestions: [],
            keywords: [],
            flashcards: []
        )
    }
}
