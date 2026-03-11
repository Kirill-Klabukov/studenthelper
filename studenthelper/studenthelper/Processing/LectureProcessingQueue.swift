import Foundation

actor LectureProcessingQueue {
    private let repository: LectureRepository
    private let speechRecognition: SpeechRecognitionService
    private let analysisService: LectureAnalysisService

    init(
        repository: LectureRepository,
        speechRecognition: SpeechRecognitionService,
        analysisService: LectureAnalysisService
    ) {
        self.repository = repository
        self.speechRecognition = speechRecognition
        self.analysisService = analysisService
    }

    func processLecture(
        _ lecture: Lecture,
        onTranscriptionProgress: @escaping @Sendable (Double) -> Void,
        onAnalysisProgress: @escaping @Sendable (Double) -> Void
    ) async throws -> Lecture {
        var working = lecture
        working.transcriptStatus = .inProgress
        working.analysisStatus = .notStarted
        try await repository.updateLecture(working)

        let transcriptResult: TranscriptResult
        do {
            let preferredLanguages: [SupportedLanguage] = {
                if working.language == .unknown {
                    return [.english, .russian, .slovak]
                }
                return [working.language, .english, .russian, .slovak]
            }()

            let audioURL = try await repository.resolveAudioURL(for: working)
            transcriptResult = try await speechRecognition.transcribeAudio(
                fileURL: audioURL,
                preferredLanguages: preferredLanguages,
                onProgress: onTranscriptionProgress
            )
        } catch {
            working.transcriptStatus = .failed
            working.analysisStatus = .notStarted
            try? await repository.updateLecture(working)
            throw error
        }

        let transcriptProcessor = TranscriptProcessor()
        working.transcriptSegments = transcriptProcessor.cleanTranscript(transcriptResult.segments)
        if working.language == .unknown {
            working.language = transcriptResult.detectedLanguage
        }
        working.transcriptStatus = .completed
        working.analysisStatus = .inProgress
        working.bookmarks = transcriptProcessor.process(segments: working.transcriptSegments).importantMoments

        try await repository.updateLecture(working)

        let report: LectureReport
        do {
            report = try await analysisService.generateReport(
                titleHint: working.title,
                transcript: working.transcriptSegments,
                language: working.language,
                onProgress: onAnalysisProgress
            )
        } catch {
            working.analysisStatus = .failed
            try? await repository.updateLecture(working)
            throw error
        }

        working.report = report
        working.analysisStatus = .completed
        if working.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            working.title = report.title
        }

        try await repository.updateLecture(working)
        return working
    }
}
