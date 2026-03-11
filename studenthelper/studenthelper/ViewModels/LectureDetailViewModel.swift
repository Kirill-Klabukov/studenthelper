import Combine
import Foundation

@MainActor
final class LectureDetailViewModel: ObservableObject {
    @Published var lecture: Lecture
    @Published private(set) var formattedTranscript: [FormattedTranscriptBlock] = []
    @Published var transcriptionProgress: Double = 0
    @Published var analysisProgress: Double = 0
    @Published var isStartingProcessing = false
    @Published var isGeneratingSummary = false
    @Published var isGeneratingTitle = false
    @Published private(set) var isPlayingAudio = false
    @Published private(set) var audioDuration: TimeInterval = 0
    @Published private(set) var audioCurrentTime: TimeInterval = 0
    @Published var errorMessage: String?

    private let repository: LectureRepository
    private let processingQueue: LectureProcessingQueue
    private let summaryService: LectureSummaryService
    private let transcriptFormatter: TranscriptFormatter
    private let audioPlayer: AudioPlayerManager
    private var cancellables: Set<AnyCancellable> = []
    private var hasPreparedAudio = false

    init(
        lecture: Lecture,
        repository: LectureRepository,
        processingQueue: LectureProcessingQueue,
        summaryService: LectureSummaryService,
        transcriptFormatter: TranscriptFormatter,
        audioPlayer: AudioPlayerManager
    ) {
        self.lecture = lecture
        self.repository = repository
        self.processingQueue = processingQueue
        self.summaryService = summaryService
        self.transcriptFormatter = transcriptFormatter
        self.audioPlayer = audioPlayer
        self.formattedTranscript = transcriptFormatter.format(lecture.transcriptSegments)
        bindAudioState()
    }

    func startProcessing() async {
        guard !isStartingProcessing else { return }

        isStartingProcessing = true
        errorMessage = nil
        transcriptionProgress = 0
        analysisProgress = 0
        defer { isStartingProcessing = false }

        do {
            lecture = try await processingQueue.processLecture(
                lecture,
                onTranscriptionProgress: { progress in
                    Task { @MainActor in
                        self.transcriptionProgress = progress
                    }
                },
                onAnalysisProgress: { progress in
                    Task { @MainActor in
                        self.analysisProgress = progress
                    }
                }
            )
            refreshFormattedTranscript()
        } catch {
            await reloadLectureFromRepository()
            errorMessage = "Processing failed: \(error.localizedDescription)"
        }
    }

    func saveLectureEdits(title: String, notes: String, language: SupportedLanguage) async {
        lecture.title = title
        lecture.notes = notes
        lecture.language = language

        do {
            try await repository.updateLecture(lecture)
        } catch {
            errorMessage = "Failed to update lecture: \(error.localizedDescription)"
        }
    }

    func deleteLecture() async -> Bool {
        do {
            try await repository.deleteLecture(id: lecture.id)
            return true
        } catch {
            errorMessage = "Failed to delete lecture: \(error.localizedDescription)"
            return false
        }
    }

    func generateSummary() async {
        guard !lecture.transcriptSegments.isEmpty else {
            errorMessage = "Transcript is empty. Run transcription first."
            return
        }

        isGeneratingSummary = true
        errorMessage = nil

        do {
            let summary = try await summaryService.generateSummary(
                transcript: lecture.transcriptSegments,
                language: lecture.language,
                onProgress: { _ in }
            )
            lecture.summary = summary
            try await repository.updateLecture(lecture)
        } catch {
            errorMessage = "Failed to generate summary: \(error.localizedDescription)"
        }

        isGeneratingSummary = false
    }

    func generateTitleIfNeeded() async {
        let current = lecture.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard current.isEmpty || current == "Untitled Lecture" else { return }
        guard !lecture.transcriptSegments.isEmpty else { return }

        isGeneratingTitle = true
        errorMessage = nil

        do {
            let title = try await summaryService.generateTitle(
                transcript: lecture.transcriptSegments,
                language: lecture.language
            )
            lecture.title = title
            try await repository.updateLecture(lecture)
        } catch {
            errorMessage = "Failed to generate title: \(error.localizedDescription)"
        }

        isGeneratingTitle = false
    }

    func prepareAudio() async {
        guard !hasPreparedAudio else { return }
        hasPreparedAudio = true

        do {
            let audioURL = try await repository.resolveAudioURL(for: lecture)
            audioPlayer.load(url: audioURL)
        } catch {
            errorMessage = "Failed to load audio: \(error.localizedDescription)"
        }
    }

    func togglePlayback() {
        audioPlayer.togglePlayback()
    }

    func seek(to time: TimeInterval) {
        audioPlayer.seek(to: time)
    }

    func jumpToTimestamp(_ timestamp: TimeInterval) {
        audioPlayer.seek(to: timestamp)
        if !isPlayingAudio {
            audioPlayer.play()
        }
    }

    func addBookmark(at time: TimeInterval) async {
        if !lecture.bookmarks.contains(time) {
            lecture.bookmarks.append(time)
            try? await repository.updateLecture(lecture)
        }
    }

    func removeBookmark(at time: TimeInterval) async {
        lecture.bookmarks.removeAll(where: { $0 == time })
        try? await repository.updateLecture(lecture)
    }

    private func refreshFormattedTranscript() {
        formattedTranscript = transcriptFormatter.format(lecture.transcriptSegments)
    }

    private func reloadLectureFromRepository() async {
        do {
            let all = try await repository.fetchLectures()
            if let updated = all.first(where: { $0.id == lecture.id }) {
                lecture = updated
                refreshFormattedTranscript()
            }
        } catch {
            // Keep original lecture if refresh fails.
        }
    }

    private func bindAudioState() {
        audioPlayer.$isPlaying
            .sink { [weak self] value in
                self?.isPlayingAudio = value
            }
            .store(in: &cancellables)

        audioPlayer.$duration
            .sink { [weak self] value in
                self?.audioDuration = value
            }
            .store(in: &cancellables)

        audioPlayer.$currentTime
            .sink { [weak self] value in
                self?.audioCurrentTime = value
            }
            .store(in: &cancellables)
    }
}
