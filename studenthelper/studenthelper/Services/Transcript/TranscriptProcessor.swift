import Foundation

struct ProcessedTranscript {
    let paragraphs: [String]
    let highlightedTerms: [String]
    let topicChangeIndices: [Int]
    let importantMoments: [TimeInterval]
}

struct TranscriptProcessor {
    func cleanTranscript(_ segments: [TranscriptSegment]) -> [TranscriptSegment] {
        let normalized = segments.compactMap { segment -> TranscriptSegment? in
            let cleanText = normalizeWhitespace(in: segment.text).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !cleanText.isEmpty else { return nil }

            return TranscriptSegment(
                id: segment.id,
                startTime: segment.startTime,
                endTime: segment.endTime,
                text: cleanText,
                confidenceScore: segment.confidenceScore
            )
        }

        return mergeIntoReadableSegments(normalized)
    }

    func process(segments: [TranscriptSegment]) -> ProcessedTranscript {
        let cleaned = cleanTranscript(segments)
        let paragraphs = paragraphSegmentation(cleaned)
        let terms = extractKeyTerms(from: cleaned)
        let topicChanges = detectTopicChanges(in: cleaned)
        let important = detectImportantMoments(in: cleaned)

        return ProcessedTranscript(
            paragraphs: paragraphs,
            highlightedTerms: terms,
            topicChangeIndices: topicChanges,
            importantMoments: important
        )
    }

    private func normalizeWhitespace(in text: String) -> String {
        text.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
    }

    private func mergeIntoReadableSegments(_ segments: [TranscriptSegment]) -> [TranscriptSegment] {
        guard !segments.isEmpty else { return [] }

        var merged: [TranscriptSegment] = []
        var bucket: [TranscriptSegment] = []
        let pauseThreshold: TimeInterval = 1.0

        func flushBucket() {
            guard !bucket.isEmpty else { return }
            let text = bucket
                .map(\.text)
                .joined(separator: " ")
                .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
                .trimmingCharacters(in: .whitespacesAndNewlines)

            guard !text.isEmpty else {
                bucket.removeAll()
                return
            }

            let punctuated: String
            if let last = text.last, [".", "?", "!"].contains(last) {
                punctuated = text
            } else {
                punctuated = text + "."
            }

            let avgConfidence = bucket.reduce(0) { $0 + $1.confidenceScore } / Double(max(bucket.count, 1))
            merged.append(
                TranscriptSegment(
                    startTime: bucket.first?.startTime ?? 0,
                    endTime: bucket.last?.endTime ?? 0,
                    text: punctuated,
                    confidenceScore: avgConfidence
                )
            )
            bucket.removeAll()
        }

        for segment in segments {
            if let previous = bucket.last {
                let pause = max(0, segment.startTime - previous.endTime)
                let shouldBreakByPause = pause >= pauseThreshold
                let shouldBreakByPunctuation = previous.text.last.map { [".", "?", "!", ";", ":"].contains($0) } ?? false
                let shouldBreakByLength = bucket.map(\.text).joined(separator: " ").count > 280

                if shouldBreakByPause || shouldBreakByPunctuation || shouldBreakByLength {
                    flushBucket()
                }
            }

            bucket.append(segment)
        }

        flushBucket()
        return merged
    }

    private func paragraphSegmentation(_ segments: [TranscriptSegment]) -> [String] {
        var paragraphs: [String] = []
        var current: [String] = []

        for segment in segments {
            current.append(segment.text)
            if current.joined(separator: " ").count > 450 {
                paragraphs.append(current.joined(separator: " "))
                current.removeAll()
            }
        }

        if !current.isEmpty {
            paragraphs.append(current.joined(separator: " "))
        }

        return paragraphs
    }

    private func extractKeyTerms(from segments: [TranscriptSegment]) -> [String] {
        let text = segments.map(\.text).joined(separator: " ").lowercased()
        let words = text
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count > 5 }
        let counts = Dictionary(grouping: words, by: { $0 }).mapValues(\.count)

        return counts
            .sorted { lhs, rhs in
                if lhs.value == rhs.value { return lhs.key < rhs.key }
                return lhs.value > rhs.value
            }
            .prefix(15)
            .map(\.key)
    }

    private func detectTopicChanges(in segments: [TranscriptSegment]) -> [Int] {
        guard segments.count > 3 else { return [] }
        var indices: [Int] = []

        for index in 1..<segments.count {
            let delta = abs(segments[index].confidenceScore - segments[index - 1].confidenceScore)
            if delta > 0.35 || segments[index].text.contains("next topic") {
                indices.append(index)
            }
        }

        return indices
    }

    private func detectImportantMoments(in segments: [TranscriptSegment]) -> [TimeInterval] {
        let markers = ["important", "exam", "definition", "remember", "key point"]
        return segments.compactMap { segment in
            let lower = segment.text.lowercased()
            if markers.contains(where: { lower.contains($0) }) {
                return segment.startTime
            }
            return nil
        }
    }
}
