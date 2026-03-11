import Foundation

struct FormattedTranscriptBlock: Identifiable, Hashable {
    let id: UUID
    let startTime: TimeInterval
    let endTime: TimeInterval
    let text: String

    init(
        id: UUID = UUID(),
        startTime: TimeInterval,
        endTime: TimeInterval,
        text: String
    ) {
        self.id = id
        self.startTime = startTime
        self.endTime = endTime
        self.text = text
    }
}

struct TranscriptFormatter {
    private let pauseThreshold: TimeInterval = 1.0
    private let maxWordsPerBlock = 40

    func format(_ segments: [TranscriptSegment]) -> [FormattedTranscriptBlock] {
        guard !segments.isEmpty else { return [] }

        var blocks: [FormattedTranscriptBlock] = []
        var bucket: [TranscriptSegment] = []

        for segment in segments {
            let normalized = normalizeSegmentText(segment.text)
            guard !normalized.isEmpty else { continue }

            let safeSegment = TranscriptSegment(
                id: segment.id,
                startTime: segment.startTime,
                endTime: segment.endTime,
                text: normalized,
                confidenceScore: segment.confidenceScore
            )

            if bucket.isEmpty {
                bucket.append(safeSegment)
                continue
            }

            let previous = bucket[bucket.count - 1]
            let pause = max(0, safeSegment.startTime - previous.endTime)
            let shouldBreakByPause = pause >= pauseThreshold
            let shouldBreakByPunctuation = endsSentence(previous.text)
            let shouldBreakByLength = wordCount(in: bucket) >= maxWordsPerBlock

            if shouldBreakByPause || shouldBreakByPunctuation || shouldBreakByLength {
                blocks.append(makeBlock(from: bucket))
                bucket = [safeSegment]
            } else {
                bucket.append(safeSegment)
            }
        }

        if !bucket.isEmpty {
            blocks.append(makeBlock(from: bucket))
        }

        return blocks
    }

    private func normalizeSegmentText(_ text: String) -> String {
        text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
    }

    private func makeBlock(from segments: [TranscriptSegment]) -> FormattedTranscriptBlock {
        let joined = segments
            .map(\.text)
            .joined(separator: " ")
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)

        let punctuated = autoPunctuate(joined)

        return FormattedTranscriptBlock(
            startTime: segments.first?.startTime ?? 0,
            endTime: segments.last?.endTime ?? 0,
            text: punctuated
        )
    }

    private func endsSentence(_ text: String) -> Bool {
        guard let last = text.trimmingCharacters(in: .whitespacesAndNewlines).last else {
            return false
        }
        return [".", "?", "!", ";", ":"].contains(last)
    }

    private func autoPunctuate(_ text: String) -> String {
        guard let last = text.last else { return text }
        if [".", "?", "!"].contains(last) {
            return text
        }
        return text + "."
    }

    private func wordCount(in segments: [TranscriptSegment]) -> Int {
        segments.reduce(0) { partial, segment in
            partial + segment.text.split(separator: " ").count
        }
    }
}
