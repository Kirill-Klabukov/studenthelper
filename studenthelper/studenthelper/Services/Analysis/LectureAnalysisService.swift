import Foundation

protocol LectureAnalysisService {
    func generateReport(
        titleHint: String,
        transcript: [TranscriptSegment],
        language: SupportedLanguage,
        onProgress: @escaping @Sendable (Double) -> Void
    ) async throws -> LectureReport
}

enum AnalysisProvider {
    case openAI
    case gemini
    case localLLM
    case heuristic
}

struct DefaultLectureAnalysisService: LectureAnalysisService {
    let provider: AnalysisProvider

    func generateReport(
        titleHint: String,
        transcript: [TranscriptSegment],
        language: SupportedLanguage,
        onProgress: @escaping @Sendable (Double) -> Void
    ) async throws -> LectureReport {
        let processor = TranscriptProcessor()

        onProgress(0.2)
        let cleaned = processor.cleanTranscript(transcript)

        onProgress(0.4)
        let structure = detectStructure(in: cleaned)

        onProgress(0.6)
        let concepts = extractMainConcepts(from: cleaned)

        onProgress(0.85)
        let report = buildReport(
            titleHint: titleHint,
            cleanedTranscript: cleaned,
            structure: structure,
            concepts: concepts,
            language: language
        )

        onProgress(1.0)
        return report
    }

    private func detectStructure(in transcript: [TranscriptSegment]) -> [String] {
        let joined = transcript.map(\.text).joined(separator: " ")
        let sections = joined
            .split(separator: ".")
            .map(String.init)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        return Array(sections.prefix(8))
    }

    private func extractMainConcepts(from transcript: [TranscriptSegment]) -> [String] {
        let text = transcript.map(\.text).joined(separator: " ").lowercased()
        let words = text.components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count > 6 }
        let counts = Dictionary(grouping: words, by: { $0 }).mapValues(\.count)

        return counts.sorted(by: { $0.value > $1.value }).prefix(10).map(\.key)
    }

    private func buildReport(
        titleHint: String,
        cleanedTranscript: [TranscriptSegment],
        structure: [String],
        concepts: [String],
        language: SupportedLanguage
    ) -> LectureReport {
        let transcriptText = cleanedTranscript.map(\.text).joined(separator: " ")
        let summarySentences = structure.prefix(5)
        let summary = summarySentences.joined(separator: ". ") + "."

        let definitions = structure.filter { sentence in
            let lower = sentence.lowercased()
            return lower.contains(" is ") || lower.contains(" means ") || lower.contains(" defined")
        }

        let importantPoints = structure.prefix(10).map { "- \($0)" }
        let examQuestions = concepts.prefix(6).map { "Explain the role of \($0) in this lecture." }
        let keywords = concepts
        let flashcards = concepts.prefix(8).map {
            Flashcard(
                question: "What is \($0)?",
                answer: "\($0) is a key concept discussed in the lecture."
            )
        }

        let generatedTitle = titleHint.isEmpty ? autoTitle(from: transcriptText, language: language) : titleHint

        return LectureReport(
            title: generatedTitle,
            summary: summary,
            keyConcepts: concepts,
            definitions: definitions,
            importantPoints: importantPoints,
            examQuestions: examQuestions,
            keywords: keywords,
            flashcards: flashcards
        )
    }

    private func autoTitle(from text: String, language: SupportedLanguage) -> String {
        let fallback: String
        switch language {
        case .slovak:
            fallback = "Prednaska"
        case .english:
            fallback = "Lecture"
        case .russian:
            fallback = "Lektsiya"
        case .unknown:
            fallback = "Lecture"
        }

        let words = text
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count > 5 }
            .prefix(3)

        if words.isEmpty { return fallback }
        return ([fallback] + words.map { $0.capitalized }).joined(separator: " - ")
    }
}
