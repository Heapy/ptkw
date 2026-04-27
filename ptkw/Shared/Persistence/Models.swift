import Foundation
import SwiftData

enum Source: String, Codable {
    case typed, ocr
}

@Model
final class PhraseEntry {
    @Attribute(.unique) var id: UUID
    var text: String
    var localeRaw: String
    var ipa: String
    var lastVoiceName: String
    var lastRate: Double
    var audioByVoiceJSON: Data
    var translationsJSON: Data
    var sourceRaw: String
    var phraseTrivia: String?
    var wordGlossesJSON: Data?
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \WordEntry.phrase)
    var words: [WordEntry] = []

    var locale: PortugueseLocale {
        get { PortugueseLocale(rawValue: localeRaw) ?? .ptPT }
        set { localeRaw = newValue.rawValue }
    }

    var source: Source {
        get { Source(rawValue: sourceRaw) ?? .typed }
        set { sourceRaw = newValue.rawValue }
    }

    var translations: [Language: String] {
        get {
            guard let dict = try? JSONDecoder().decode([String: String].self, from: translationsJSON) else { return [:] }
            var out: [Language: String] = [:]
            for (k, v) in dict { if let lang = Language(rawValue: k) { out[lang] = v } }
            return out
        }
        set {
            let dict = Dictionary(uniqueKeysWithValues: newValue.map { ($0.key.rawValue, $0.value) })
            translationsJSON = (try? JSONEncoder().encode(dict)) ?? Data()
        }
    }

    var audioByVoice: [String: Data] {
        get {
            guard !audioByVoiceJSON.isEmpty,
                  let dict = try? JSONDecoder().decode([String: Data].self, from: audioByVoiceJSON) else {
                return [:]
            }
            return dict
        }
        set {
            audioByVoiceJSON = (try? JSONEncoder().encode(newValue)) ?? Data()
        }
    }

    func audio(for voiceName: String) -> Data? { audioByVoice[voiceName] }

    func setAudio(_ data: Data, for voiceName: String) {
        var dict = audioByVoice
        dict[voiceName] = data
        audioByVoice = dict
    }

    var wordGlosses: [Language: [String: String]] {
        get {
            guard let data = wordGlossesJSON,
                  let raw = try? JSONDecoder().decode([String: [String: String]].self, from: data) else {
                return [:]
            }
            var out: [Language: [String: String]] = [:]
            for (k, v) in raw { if let lang = Language(rawValue: k) { out[lang] = v } }
            return out
        }
        set {
            if newValue.isEmpty {
                wordGlossesJSON = nil
            } else {
                let raw = Dictionary(uniqueKeysWithValues: newValue.map { ($0.key.rawValue, $0.value) })
                wordGlossesJSON = try? JSONEncoder().encode(raw)
            }
        }
    }

    init(id: UUID = UUID(),
         text: String,
         locale: PortugueseLocale,
         ipa: String = "",
         lastVoiceName: String = "",
         lastRate: Double = 1.0,
         audioByVoice: [String: Data] = [:],
         translations: [Language: String] = [:],
         source: Source = .typed,
         phraseTrivia: String? = nil,
         wordGlosses: [Language: [String: String]] = [:],
         createdAt: Date = .now) {
        self.id = id
        self.text = text
        self.localeRaw = locale.rawValue
        self.ipa = ipa
        self.lastVoiceName = lastVoiceName
        self.lastRate = lastRate
        self.audioByVoiceJSON = audioByVoice.isEmpty ? Data() : ((try? JSONEncoder().encode(audioByVoice)) ?? Data())
        let translationDict = Dictionary(uniqueKeysWithValues: translations.map { ($0.key.rawValue, $0.value) })
        self.translationsJSON = (try? JSONEncoder().encode(translationDict)) ?? Data()
        self.sourceRaw = source.rawValue
        self.phraseTrivia = phraseTrivia
        if wordGlosses.isEmpty {
            self.wordGlossesJSON = nil
        } else {
            let glossDict = Dictionary(uniqueKeysWithValues: wordGlosses.map { ($0.key.rawValue, $0.value) })
            self.wordGlossesJSON = try? JSONEncoder().encode(glossDict)
        }
        self.createdAt = createdAt
    }
}

@Model
final class WordEntry {
    @Attribute(.unique) var id: UUID
    var text: String
    var ipa: String?
    var definitionsJSON: Data?
    var phrase: PhraseEntry?
    var createdAt: Date

    var definition: WordDefinition? {
        get {
            guard let data = definitionsJSON else { return nil }
            return try? JSONDecoder().decode(WordDefinition.self, from: data)
        }
        set {
            definitionsJSON = newValue.flatMap { try? JSONEncoder().encode($0) }
        }
    }

    init(id: UUID = UUID(),
         text: String,
         ipa: String? = nil,
         definition: WordDefinition? = nil,
         createdAt: Date = .now) {
        self.id = id
        self.text = text
        self.ipa = ipa
        self.definitionsJSON = definition.flatMap { try? JSONEncoder().encode($0) }
        self.createdAt = createdAt
    }
}
