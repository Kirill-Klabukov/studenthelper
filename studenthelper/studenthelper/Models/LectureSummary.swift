import Foundation

struct LectureSummary: Codable, Hashable {
    var summary: String
    var keyConcepts: [String]
    var mainIdeas: [String]
    var keywords: [String]
}
