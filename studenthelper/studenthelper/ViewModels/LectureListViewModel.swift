import Combine
import Foundation

@MainActor
final class LectureListViewModel: ObservableObject {
    @Published private(set) var lectures: [Lecture] = []
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?

    private let repository: LectureRepository
    private var hasLoadedOnce = false

    init(repository: LectureRepository) {
        self.repository = repository
    }

    func loadLecturesIfNeeded() async {
        guard !hasLoadedOnce else { return }
        await loadLectures(showLoadingIndicator: true)
        hasLoadedOnce = true
    }

    func refreshLectures() async {
        await loadLectures(showLoadingIndicator: false)
        hasLoadedOnce = true
    }

    private func loadLectures(showLoadingIndicator: Bool) async {
        if showLoadingIndicator {
            isLoading = true
        }
        errorMessage = nil

        do {
            lectures = try await repository.fetchLectures()
        } catch {
            errorMessage = "Failed to load lectures: \(error.localizedDescription)"
        }

        if showLoadingIndicator {
            isLoading = false
        }
    }

    func deleteLecture(id: UUID) async {
        do {
            try await repository.deleteLecture(id: id)
            lectures.removeAll(where: { $0.id == id })
        } catch {
            errorMessage = "Failed to delete lecture: \(error.localizedDescription)"
        }
    }

    func getLecture(by id: UUID) -> Lecture? {
        lectures.first(where: { $0.id == id })
    }

    func removeLectureLocally(id: UUID) {
        lectures.removeAll(where: { $0.id == id })
    }
}
