import Foundation

enum AzureError: Error, LocalizedError {
    case http(status: Int, body: String)
    case decoding(String)
    case missingConfig(String)
    case ocrEmpty
    case translationEmpty
    case synthesisFailed(String)

    var errorDescription: String? {
        switch self {
        case .http(let status, let body):
            return "HTTP \(status): \(body)"
        case .decoding(let detail):
            return "Could not decode response: \(detail)"
        case .missingConfig(let key):
            return "Missing configuration: \(key)"
        case .ocrEmpty:
            return "No text was found in the image."
        case .translationEmpty:
            return "Translator returned no results."
        case .synthesisFailed(let reason):
            return "Speech synthesis failed: \(reason)"
        }
    }
}
