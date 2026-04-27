import Foundation
import Observation

@MainActor
@Observable
final class HistoryViewModel {
    var entries: [PhraseEntry] = []
    var pendingSession: PhraseSession?
    var error: String?

    private let store: HistoryStore
    private let speech: SpeechClient
    private let translator: TranslatorClient
    private let assist: AssistClient
    private let audio: AudioPlayer

    init(store: HistoryStore,
         speech: SpeechClient,
         translator: TranslatorClient,
         assist: AssistClient,
         audio: AudioPlayer) {
        self.store = store
        self.speech = speech
        self.translator = translator
        self.assist = assist
        self.audio = audio
    }

    func refresh() {
        do {
            entries = try store.recentPhrases()
        } catch {
            self.error = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    func openDetail(_ entry: PhraseEntry, prefs: LanguagePreferences) {
        pendingSession = PhraseSession.fromHistory(
            entry,
            speech: speech,
            translator: translator,
            assist: assist,
            audio: audio,
            store: store,
            prefs: prefs
        )
    }
}
