import Foundation

struct Flashcard: Identifiable, Codable, Hashable {
    let id: UUID
    let question: String
    let answer: String
    var isMarkedImportant: Bool

    init(
        id: UUID = UUID(),
        question: String,
        answer: String,
        isMarkedImportant: Bool = false
    ) {
        self.id = id
        self.question = question
        self.answer = answer
        self.isMarkedImportant = isMarkedImportant
    }
}
