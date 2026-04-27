import Foundation
import Observation

@MainActor
@Observable
final class PhraseSession: Identifiable, Hashable {
    let id: UUID

    var phrase: String
    var locale: PortugueseLocale {
        didSet {
            if locale != oldValue {
                let voices = VoiceOption.voices(for: locale)
                if !voices.contains(where: { $0.voiceName == voiceName }) {
                    voiceName = (prefs.voice(for: locale)).voiceName
                }
            }
        }
    }
    var voiceName: String
    var rate: Double

    var ipa: String = ""
    var translations: [Language: String] = [:]
    var definition: WordDefinition?
    var phraseTrivia: String?
    var wordGlossesByLanguage: [Language: [String: String]] = [:]

    var isLoading = false
    var isDefining = false
    var error: String?

    var isLoadingTrivia = false
    var isLoadingGlosses = false

    private var audioByVoice: [String: Data] = [:]
    private let source: Source

    private let speech: SpeechClient
    private let translator: TranslatorClient
    private let assist: AssistClient
    private let audio: AudioPlayer
    private let store: HistoryStore
    let prefs: LanguagePreferences

    init(id: UUID = UUID(),
         phrase: String,
         locale: PortugueseLocale,
         voiceName: String,
         rate: Double = 1.0,
         source: Source,
         speech: SpeechClient,
         translator: TranslatorClient,
         assist: AssistClient,
         audio: AudioPlayer,
         store: HistoryStore,
         prefs: LanguagePreferences) {
        self.id = id
        self.phrase = phrase
        self.locale = locale
        self.voiceName = voiceName
        self.rate = rate
        self.source = source
        self.speech = speech
        self.translator = translator
        self.assist = assist
        self.audio = audio
        self.store = store
        self.prefs = prefs
    }

    nonisolated static func == (lhs: PhraseSession, rhs: PhraseSession) -> Bool {
        lhs.id == rhs.id
    }

    nonisolated func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    var voice: VoiceOption {
        VoiceOption.find(voiceName: voiceName) ?? VoiceOption.default(for: locale)
    }

    /// Hydrates from the store (cached audio per voice, IPA, translations, AI fields).
    /// Invoked when the detail screen first appears.
    func loadFromStoreIfPresent() {
        let trimmed = phrase.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard let entry = store.findPhrase(text: trimmed, locale: locale) else { return }
        ipa = entry.ipa
        translations = entry.translations
        audioByVoice = entry.audioByVoice
        phraseTrivia = entry.phraseTrivia
        wordGlossesByLanguage = entry.wordGlosses
    }

    /// Reset cached content when the user edits the phrase. Keeps voice/locale/rate.
    func resetForEditedPhrase() {
        ipa = ""
        translations = [:]
        audioByVoice = [:]
        definition = nil
        phraseTrivia = nil
        wordGlossesByLanguage = [:]
        error = nil
    }

    func speak() async {
        let trimmed = phrase.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        // Full hit: this voice's audio is cached locally and translations cover
        // the current target set.
        let targets = prefs.targets
        let needTranslate = !targets.isSubset(of: Set(translations.keys).union([.pt]))
        if let data = audioByVoice[voiceName], !data.isEmpty, !needTranslate {
            try? audio.play(data)
            return
        }

        isLoading = true
        error = nil
        defer { isLoading = false }

        let v = voice
        do {
            let synthResult: (audio: Data, ipa: String)
            let trMerged: [Language: String]
            if needTranslate {
                async let s = speech.synthesize(text: trimmed, voice: v, rate: rate)
                async let t = translator.translate(trimmed, targets: targets)
                let (sr, tr) = try await (s, t)
                synthResult = sr
                trMerged = mergeTranslations(prior: translations, new: tr, fallbackPT: trimmed)
            } else {
                synthResult = try await speech.synthesize(text: trimmed, voice: v, rate: rate)
                trMerged = translations
            }

            if !synthResult.ipa.isEmpty { ipa = synthResult.ipa }
            audioByVoice[voiceName] = synthResult.audio
            translations = trMerged

            try? audio.play(synthResult.audio)
            persist(phrase: trimmed)
        } catch {
            self.error = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    func replay() {
        guard let data = audioByVoice[voiceName], !data.isEmpty else { return }
        try? audio.play(data)
    }

    func canDefineCurrentPhrase() -> Bool {
        let trimmed = phrase.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        return !trimmed.contains(where: { $0.isWhitespace })
    }

    func define() async {
        let trimmed = phrase.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        isDefining = true
        defer { isDefining = false }
        do {
            definition = try await translator.dictionaryLookup(trimmed, targets: prefs.targets)
        } catch {
            self.error = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    func clearDefinition() { definition = nil }

    func loadTrivia() async {
        let trimmed = phrase.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        isLoadingTrivia = true
        defer { isLoadingTrivia = false }
        do {
            phraseTrivia = try await assist.phraseTrivia(trimmed, locale: locale)
            persist(phrase: trimmed)
        } catch {
            self.error = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    func loadWordGlosses() async {
        let trimmed = phrase.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard let glossTarget = preferredGlossTarget() else { return }
        isLoadingGlosses = true
        defer { isLoadingGlosses = false }
        do {
            let glosses = try await assist.wordGlosses(trimmed, target: glossTarget)
            wordGlossesByLanguage[glossTarget] = glosses
            persist(phrase: trimmed)
        } catch {
            self.error = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    /// The target language we want word glosses in. Prefers a non-Portuguese target
    /// from the user's preferences (English > Russian, by default ordering).
    func preferredGlossTarget() -> Language? {
        Language.allCases.first { $0 != .pt && prefs.targets.contains($0) }
    }

    var currentWordGlosses: [String: String]? {
        guard let target = preferredGlossTarget() else { return nil }
        return wordGlossesByLanguage[target]
    }

    private func mergeTranslations(prior: [Language: String],
                                   new: [Language: String],
                                   fallbackPT: String) -> [Language: String] {
        var merged = prior
        for (k, v) in new { merged[k] = v }
        if prefs.targets.contains(.pt) { merged[.pt] = fallbackPT }
        return merged
    }

    private func persist(phrase: String) {
        let entry = PhraseEntry(
            text: phrase,
            locale: locale,
            ipa: ipa,
            lastVoiceName: voiceName,
            lastRate: rate,
            audioByVoice: audioByVoice,
            translations: translations,
            source: source,
            phraseTrivia: phraseTrivia,
            wordGlosses: wordGlossesByLanguage
        )
        try? store.upsertPhrase(entry)
    }
}

extension PhraseSession {
    /// Convenience constructor for History row taps.
    static func fromHistory(_ entry: PhraseEntry,
                            speech: SpeechClient,
                            translator: TranslatorClient,
                            assist: AssistClient,
                            audio: AudioPlayer,
                            store: HistoryStore,
                            prefs: LanguagePreferences) -> PhraseSession {
        let voiceName: String
        if !entry.lastVoiceName.isEmpty {
            voiceName = entry.lastVoiceName
        } else if let firstVoice = entry.audioByVoice.keys.sorted().first {
            voiceName = firstVoice
        } else {
            voiceName = prefs.voice(for: entry.locale).voiceName
        }
        let session = PhraseSession(
            phrase: entry.text,
            locale: entry.locale,
            voiceName: voiceName,
            rate: entry.lastRate == 0 ? 1.0 : entry.lastRate,
            source: entry.source,
            speech: speech,
            translator: translator,
            assist: assist,
            audio: audio,
            store: store,
            prefs: prefs
        )
        return session
    }
}
