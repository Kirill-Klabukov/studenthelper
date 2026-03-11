import Foundation

enum ProcessingStatus: String, Codable {
    case notStarted
    case inProgress
    case completed
    case failed
}
