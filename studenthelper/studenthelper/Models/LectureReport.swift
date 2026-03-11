import Foundation

struct LectureReport: Identifiable, Codable, Hashable {
    let id: UUID
    var title: String
    var summary: String
    var keyConcepts: [String]
    var definitions: [String]
    var importantPoints: [String]
    var examQuestions: [String]
    var keywords: [String]
    var flashcards: [Flashcard]

    init(
        id: UUID = UUID(),
        title: String,
        summary: String,
        keyConcepts: [String],
        definitions: [String],
        importantPoints: [String],
        examQuestions: [String],
        keywords: [String],
        flashcards: [Flashcard]
    ) {
        self.id = id
        self.title = title
        self.summary = summary
        self.keyConcepts = keyConcepts
        self.definitions = definitions
        self.importantPoints = importantPoints
        self.examQuestions = examQuestions
        self.keywords = keywords
        self.flashcards = flashcards
    }

    static let empty = LectureReport(
        title: "Untitled Lecture",
        summary: "",
        keyConcepts: [],
        definitions: [],
        importantPoints: [],
        examQuestions: [],
        keywords: [],
        flashcards: []
    )
}
