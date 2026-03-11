import Combine
import Foundation

@MainActor
final class StudyModeViewModel: ObservableObject {
    @Published var flashcards: [Flashcard]
    @Published var currentCardIndex = 0
    @Published var showAnswer = false
    @Published var markedImportantCount = 0

    init(flashcards: [Flashcard]) {
        self.flashcards = flashcards
        updateMarkedCount()
    }

    var currentCard: Flashcard? {
        guard !flashcards.isEmpty, currentCardIndex < flashcards.count else { return nil }
        return flashcards[currentCardIndex]
    }

    func nextCard() {
        guard currentCardIndex < flashcards.count - 1 else { return }
        currentCardIndex += 1
        showAnswer = false
    }

    func previousCard() {
        guard currentCardIndex > 0 else { return }
        currentCardIndex -= 1
        showAnswer = false
    }

    func toggleAnswer() {
        showAnswer.toggle()
    }

    func toggleImportant() {
        guard let card = currentCard else { return }
        if let index = flashcards.firstIndex(where: { $0.id == card.id }) {
            flashcards[index].isMarkedImportant.toggle()
            updateMarkedCount()
        }
    }

    func shuffleCards() {
        flashcards.shuffle()
        currentCardIndex = 0
        showAnswer = false
    }

    private func updateMarkedCount() {
        markedImportantCount = flashcards.filter(\.isMarkedImportant).count
    }
}
