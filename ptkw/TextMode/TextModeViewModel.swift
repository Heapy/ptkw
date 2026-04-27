import Foundation
import Observation

@MainActor
@Observable
final class TextModeViewModel {
    var text: String = ""
    var pendingSession: PhraseSession?
    var isLoading = false
    var error: String?

    private let speech: SpeechClient
    private let translator: TranslatorClient
    private let assist: AssistClient
    private let audio: AudioPlayer
    private let store: HistoryStore
    var prefs: LanguagePreferences

    init(speech: SpeechClient,
         translator: TranslatorClient,
         assist: AssistClient,
         audio: AudioPlayer,
         store: HistoryStore,
         prefs: LanguagePreferences) {
        self.speech = speech
        self.translator = translator
        self.assist = assist
        self.audio = audio
        self.store = store
        self.prefs = prefs
    }

    func openDetail() async {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        isLoading = true
        error = nil
        defer { isLoading = false }

        let portuguese: String
        if prefs.sourceLanguage == .pt {
            portuguese = trimmed
        } else {
            do {
                portuguese = try await translator.translateText(trimmed, from: prefs.sourceLanguage, to: .pt)
            } catch {
                self.error = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
                return
            }
        }

        pendingSession = PhraseSession(
            phrase: portuguese,
            locale: prefs.portugueseLocale,
            voiceName: prefs.currentVoice.voiceName,
            rate: 1.0,
            source: .typed,
            speech: speech,
            translator: translator,
            assist: assist,
            audio: audio,
            store: store,
            prefs: prefs
        )
    }
}
