import Foundation

enum Language: String, CaseIterable, Codable, Identifiable, Hashable {
    case pt, ru, en

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .pt: return "Portuguese"
        case .ru: return "Russian"
        case .en: return "English"
        }
    }

    static let source: Language = .pt
}
