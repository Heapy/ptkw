import Foundation
import Observation

@Observable
final class LanguagePreferences {
    private static let targetsKey = "ptkw.targets"
    private static let localeKey = "ptkw.portugueseLocale"
    private static let voicesKey = "ptkw.selectedVoices"
    private static let sourceKey = "ptkw.sourceLanguage"

    var targets: Set<Language> {
        didSet { persistTargets() }
    }

    var portugueseLocale: PortugueseLocale {
        didSet { persistLocale() }
    }

    /// Voice name per locale — users get independent selections for PT-PT and PT-BR.
    var selectedVoiceNames: [PortugueseLocale: String] {
        didSet { persistVoices() }
    }

    /// The language the user types their phrase in. Non-Portuguese inputs get
    /// translated to Portuguese before synthesis.
    var sourceLanguage: Language {
        didSet { persistSource() }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let raw = defaults.array(forKey: Self.targetsKey) as? [String] {
            let parsed = raw.compactMap(Language.init(rawValue:))
            self.targets = parsed.isEmpty ? [.pt, .ru, .en] : Set(parsed)
        } else {
            self.targets = [.pt, .ru, .en]
        }
        if let raw = defaults.string(forKey: Self.localeKey),
           let parsed = PortugueseLocale(rawValue: raw) {
            self.portugueseLocale = parsed
        } else {
            self.portugueseLocale = .ptPT
        }
        if let raw = defaults.dictionary(forKey: Self.voicesKey) as? [String: String] {
            var parsed: [PortugueseLocale: String] = [:]
            for (k, v) in raw {
                if let loc = PortugueseLocale(rawValue: k) { parsed[loc] = v }
            }
            self.selectedVoiceNames = parsed
        } else {
            self.selectedVoiceNames = [:]
        }
        if let raw = defaults.string(forKey: Self.sourceKey),
           let parsed = Language(rawValue: raw) {
            self.sourceLanguage = parsed
        } else {
            self.sourceLanguage = .pt
        }
    }

    /// The voice currently active for the selected locale. Falls back to the catalog default.
    var currentVoice: VoiceOption {
        voice(for: portugueseLocale)
    }

    func voice(for locale: PortugueseLocale) -> VoiceOption {
        if let name = selectedVoiceNames[locale],
           let match = VoiceOption.voices(for: locale).first(where: { $0.voiceName == name }) {
            return match
        }
        return VoiceOption.default(for: locale)
    }

    func selectVoice(_ voice: VoiceOption) {
        selectedVoiceNames[voice.locale] = voice.voiceName
    }

    private let defaults: UserDefaults

    private func persistTargets() {
        defaults.set(targets.map(\.rawValue).sorted(), forKey: Self.targetsKey)
    }
    private func persistLocale() {
        defaults.set(portugueseLocale.rawValue, forKey: Self.localeKey)
    }
    private func persistVoices() {
        let dict = Dictionary(uniqueKeysWithValues: selectedVoiceNames.map { ($0.key.rawValue, $0.value) })
        defaults.set(dict, forKey: Self.voicesKey)
    }
    private func persistSource() {
        defaults.set(sourceLanguage.rawValue, forKey: Self.sourceKey)
    }
}
