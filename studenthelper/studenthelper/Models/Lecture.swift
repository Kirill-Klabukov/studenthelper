import Foundation

struct Lecture: Identifiable, Codable, Hashable {
    let id: UUID
    var title: String
    var notes: String
    let createdAt: Date
    var duration: TimeInterval
    var language: SupportedLanguage
    var audioFileName: String
    var transcriptSegments: [TranscriptSegment]
    var transcriptStatus: ProcessingStatus
    var analysisStatus: ProcessingStatus
    var report: LectureReport?
    var summary: LectureSummary?
    var bookmarks: [TimeInterval]

    init(
        id: UUID = UUID(),
        title: String,
        notes: String = "",
        createdAt: Date = Date(),
        duration: TimeInterval,
        language: SupportedLanguage = .unknown,
        audioFileName: String,
        transcriptSegments: [TranscriptSegment] = [],
        transcriptStatus: ProcessingStatus = .notStarted,
        analysisStatus: ProcessingStatus = .notStarted,
        report: LectureReport? = nil,
        summary: LectureSummary? = nil,
        bookmarks: [TimeInterval] = []
    ) {
        self.id = id
        self.title = title
        self.notes = notes
        self.createdAt = createdAt
        self.duration = duration
        self.language = language
        self.audioFileName = audioFileName
        self.transcriptSegments = transcriptSegments
        self.transcriptStatus = transcriptStatus
        self.analysisStatus = analysisStatus
        self.report = report
        self.summary = summary
        self.bookmarks = bookmarks
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case title
        case notes
        case createdAt
        case duration
        case language
        case audioFileName
        case transcriptSegments
        case transcriptStatus
        case analysisStatus
        case report
        case summary
        case bookmarks
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        id = try container.decode(UUID.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        notes = try container.decodeIfPresent(String.self, forKey: .notes) ?? ""
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        duration = try container.decode(TimeInterval.self, forKey: .duration)
        language = try container.decodeIfPresent(SupportedLanguage.self, forKey: .language) ?? .unknown
        audioFileName = try container.decode(String.self, forKey: .audioFileName)
        transcriptSegments = try container.decodeIfPresent([TranscriptSegment].self, forKey: .transcriptSegments) ?? []
        transcriptStatus = try container.decodeIfPresent(ProcessingStatus.self, forKey: .transcriptStatus) ?? .notStarted
        analysisStatus = try container.decodeIfPresent(ProcessingStatus.self, forKey: .analysisStatus) ?? .notStarted
        report = try container.decodeIfPresent(LectureReport.self, forKey: .report)
        summary = try container.decodeIfPresent(LectureSummary.self, forKey: .summary)
        bookmarks = try container.decodeIfPresent([TimeInterval].self, forKey: .bookmarks) ?? []
    }

    var transcriptText: String {
        transcriptSegments.map(\.text).joined(separator: " ")
    }
}
