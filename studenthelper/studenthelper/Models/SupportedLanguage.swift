import Foundation

enum SupportedLanguage: String, Codable, CaseIterable, Identifiable {
    case slovak
    case english
    case russian
    case unknown

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .slovak:
            return "Slovak"
        case .english:
            return "English"
        case .russian:
            return "Russian"
        case .unknown:
            return "Auto"
        }
    }

    static func detect(from languageCode: String?) -> SupportedLanguage {
        guard let code = languageCode?.lowercased() else { return .unknown }
        if code.hasPrefix("sk") { return .slovak }
        if code.hasPrefix("en") { return .english }
        if code.hasPrefix("ru") { return .russian }
        return .unknown
    }
}
