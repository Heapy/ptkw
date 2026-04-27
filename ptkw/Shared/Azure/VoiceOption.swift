import Foundation

enum PortugueseLocale: String, CaseIterable, Codable, Identifiable {
    case ptPT = "pt-PT"
    case ptBR = "pt-BR"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .ptPT: return "Portugal"
        case .ptBR: return "Brazil"
        }
    }
}

enum VoiceGender: String, Codable {
    case female, male

    var shortLabel: String {
        switch self {
        case .female: return "F"
        case .male: return "M"
        }
    }
}

struct VoiceOption: Equatable, Hashable, Identifiable {
    let locale: PortugueseLocale
    let voiceName: String
    let displayName: String
    let gender: VoiceGender

    var id: String { voiceName }

    static let catalog: [PortugueseLocale: [VoiceOption]] = [
        .ptPT: [
            VoiceOption(locale: .ptPT, voiceName: "pt-PT-RaquelNeural",   displayName: "Raquel",   gender: .female),
            VoiceOption(locale: .ptPT, voiceName: "pt-PT-DuarteNeural",   displayName: "Duarte",   gender: .male),
            VoiceOption(locale: .ptPT, voiceName: "pt-PT-FernandaNeural", displayName: "Fernanda", gender: .female),
        ],
        .ptBR: [
            VoiceOption(locale: .ptBR, voiceName: "pt-BR-FranciscaNeural", displayName: "Francisca", gender: .female),
            VoiceOption(locale: .ptBR, voiceName: "pt-BR-AntonioNeural",   displayName: "Antônio",   gender: .male),
            VoiceOption(locale: .ptBR, voiceName: "pt-BR-BrendaNeural",    displayName: "Brenda",    gender: .female),
            VoiceOption(locale: .ptBR, voiceName: "pt-BR-ElzaNeural",      displayName: "Elza",      gender: .female),
            VoiceOption(locale: .ptBR, voiceName: "pt-BR-FabioNeural",     displayName: "Fábio",     gender: .male),
            VoiceOption(locale: .ptBR, voiceName: "pt-BR-YaraNeural",      displayName: "Yara",      gender: .female),
        ],
    ]

    static func voices(for locale: PortugueseLocale) -> [VoiceOption] {
        catalog[locale] ?? []
    }

    static func `default`(for locale: PortugueseLocale) -> VoiceOption {
        catalog[locale]?.first ?? VoiceOption(
            locale: .ptPT,
            voiceName: "pt-PT-RaquelNeural",
            displayName: "Raquel",
            gender: .female
        )
    }

    static func find(voiceName: String) -> VoiceOption? {
        for voices in catalog.values {
            if let match = voices.first(where: { $0.voiceName == voiceName }) { return match }
        }
        return nil
    }
}
