import Foundation

enum AppConfiguration {
    private static let openRouterKeyNames = ["OPENROUTER_API_KEY", "OpenRouterAPIKey"]

    static func openRouterAPIKey() -> String? {
        sanitizedValue(from: ProcessInfo.processInfo.environment, keys: openRouterKeyNames)
        ?? sanitizedValue(from: Bundle.main.infoDictionary, keys: openRouterKeyNames)
    }

    static func secureURLSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.urlCache = nil
        configuration.timeoutIntervalForRequest = 60
        configuration.timeoutIntervalForResource = 180
        configuration.waitsForConnectivity = true
        return URLSession(configuration: configuration)
    }

    private static func sanitizedValue(from dictionary: [String: Any]?, keys: [String]) -> String? {
        guard let dictionary else { return nil }

        for key in keys {
            if let value = dictionary[key] as? String {
                let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty {
                    return trimmed
                }
            }
        }

        return nil
    }
}