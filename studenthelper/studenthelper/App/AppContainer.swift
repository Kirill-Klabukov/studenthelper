import Combine
import Foundation

@MainActor
final class AppContainer: ObservableObject {
    // Core Services
    let audioManager: AudioRecordingManager
    let speechRecognition: SpeechRecognitionService
    let analysisService: LectureAnalysisService
    let summaryService: LectureSummaryService
    let transcriptFormatter: TranscriptFormatter

    // Repository
    let repository: LectureRepository

    // Processing
    let processingQueue: LectureProcessingQueue

    init() {
        // Initialize core services
        self.audioManager = AudioRecordingManager()

        // Initialize repository
        self.repository = LocalLectureRepository()

        // Initialize speech recognition using Apple's built-in Speech framework
        let appleSpeech = AppleSpeechRecognitionService()
        self.speechRecognition = appleSpeech

        // Read the OpenRouter API key from the environment or Info.plist.
        if let openRouterKey = AppConfiguration.openRouterAPIKey() {
            let networkSession = AppConfiguration.secureURLSession()
            self.analysisService = OpenRouterAnalysisService(
                apiKey: openRouterKey,
                model: "meta-llama/llama-3.2-3b-instruct:free",
                session: networkSession
            )
            self.summaryService = OpenRouterLectureSummaryService(
                apiKey: openRouterKey,
                model: "meta-llama/llama-3.2-3b-instruct:free",
                session: networkSession
            )
        } else {
            self.analysisService = DefaultLectureAnalysisService(provider: .heuristic)
            self.summaryService = DefaultLectureSummaryService()
        }
        self.transcriptFormatter = TranscriptFormatter()

        // Initialize processing queue
        self.processingQueue = LectureProcessingQueue(
            repository: repository,
            speechRecognition: speechRecognition,
            analysisService: analysisService
        )
    }

    // Factory methods for ViewModels
    func makeLectureListViewModel() -> LectureListViewModel {
        LectureListViewModel(repository: repository)
    }

    func makeRecordingViewModel() -> RecordingViewModel {
        RecordingViewModel(audioManager: audioManager, repository: repository)
    }

    func makeLectureDetailViewModel(lecture: Lecture) -> LectureDetailViewModel {
        LectureDetailViewModel(
            lecture: lecture,
            repository: repository,
            processingQueue: processingQueue,
            summaryService: summaryService,
            transcriptFormatter: transcriptFormatter,
            audioPlayer: AudioPlayerManager()
        )
    }
}
