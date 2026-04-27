import XCTest
@testable import ptkw

@MainActor
final class PhraseSessionTests: XCTestCase {
    func testSpeakSynthesizesAndPersistsToStore() async throws {
        let (session, speech, translator, store) = try make(phrase: "obrigado")
        await session.speak()

        XCTAssertEqual(speech.callCount, 1)
        XCTAssertEqual(translator.translateCalls, 1)
        XCTAssertEqual(session.translations[.en], "thanks")

        let stored = try store.recentPhrases()
        XCTAssertEqual(stored.count, 1)
        XCTAssertEqual(stored.first?.text, "obrigado")
    }

    func testSecondSpeakWithSameVoiceUsesLocalCacheNotClients() async throws {
        let (session, speech, translator, _) = try make(phrase: "obrigado")
        await session.speak()
        await session.speak()

        XCTAssertEqual(speech.callCount, 1, "second call must hit local cache")
        XCTAssertEqual(translator.translateCalls, 1)
    }

    func testNewSessionForSamePhraseLoadsFromStore() async throws {
        let (first, speech, translator, store) = try make(phrase: "obrigado")
        await first.speak()
        let prefs = first.prefs

        let second = PhraseSession.fromHistory(
            try XCTUnwrap(store.findPhrase(text: "obrigado", locale: prefs.portugueseLocale)),
            speech: speech, translator: translator,
            assist: StubAssistClient(), audio: AudioPlayer(),
            store: store, prefs: prefs
        )
        second.loadFromStoreIfPresent()
        XCTAssertEqual(second.translations[.en], "thanks")

        await second.speak() // same voice as `first` — should be a local cache hit
        XCTAssertEqual(speech.callCount, 1, "store-loaded audio should serve replay")
    }

    func testEditPhraseClearsCachedContent() async throws {
        let (session, _, _, _) = try make(phrase: "obrigado")
        await session.speak()
        XCTAssertFalse(session.translations.isEmpty)

        session.phrase = "ola"
        session.resetForEditedPhrase()

        XCTAssertTrue(session.translations.isEmpty)
        XCTAssertTrue(session.ipa.isEmpty)
    }

    func testSwitchingVoicesSynthesizesEachOnce() async throws {
        let (session, speech, translator, _) = try make(phrase: "obrigado")
        await session.speak()
        XCTAssertEqual(speech.callCount, 1)

        session.voiceName = "pt-PT-DuarteNeural"
        await session.speak()
        XCTAssertEqual(speech.callCount, 2, "different voice should re-synth")
        XCTAssertEqual(translator.translateCalls, 1, "translation should not repeat")

        session.voiceName = "pt-PT-RaquelNeural"
        await session.speak()
        XCTAssertEqual(speech.callCount, 2, "first voice should serve from local cache")
    }

    func testCanDefineSingleWordButNotPhrase() throws {
        let (session, _, _, _) = try make(phrase: "obrigado")
        XCTAssertTrue(session.canDefineCurrentPhrase())

        session.phrase = "muito obrigado"
        XCTAssertFalse(session.canDefineCurrentPhrase())
    }

    func testDefineCallsDictionaryLookup() async throws {
        let (session, _, translator, _) = try make(phrase: "comer")
        await session.define()
        XCTAssertEqual(translator.dictionaryCalls, 1)
        XCTAssertEqual(session.definition?.source, "comer")
    }

    func testTriviaPersistsAcrossSessionsAndShortCircuitsAssistOnReload() async throws {
        let (first, _, _, store) = try make(phrase: "obrigado")
        await first.loadTrivia()
        XCTAssertEqual(first.phraseTrivia, "A common Portuguese expression.")

        let entry = try XCTUnwrap(store.findPhrase(text: "obrigado", locale: first.locale))

        let throwingAssist = StubAssistClient()
        throwingAssist.triviaError = NSError(domain: "test", code: 1)
        let second = PhraseSession.fromHistory(
            entry,
            speech: StubSpeechClient(),
            translator: StubTranslatorClient(),
            assist: throwingAssist,
            audio: AudioPlayer(),
            store: store,
            prefs: first.prefs
        )
        second.loadFromStoreIfPresent()
        XCTAssertEqual(second.phraseTrivia, "A common Portuguese expression.",
                       "trivia must come from the store on reload")
        XCTAssertEqual(throwingAssist.triviaCalls, 0,
                       "no assist call should happen when cached trivia is loaded from store")
    }

    func testWordGlossesPersistByTarget() async throws {
        let (first, _, _, store) = try make(phrase: "obrigado")
        await first.loadWordGlosses()
        XCTAssertEqual(first.currentWordGlosses?["obrigado"], "thanks")

        let entry = try XCTUnwrap(store.findPhrase(text: "obrigado", locale: first.locale))
        let throwingAssist = StubAssistClient()
        throwingAssist.glossError = NSError(domain: "test", code: 1)
        let second = PhraseSession.fromHistory(
            entry,
            speech: StubSpeechClient(),
            translator: StubTranslatorClient(),
            assist: throwingAssist,
            audio: AudioPlayer(),
            store: store,
            prefs: first.prefs
        )
        second.loadFromStoreIfPresent()
        XCTAssertEqual(second.currentWordGlosses?["obrigado"], "thanks")
        XCTAssertEqual(throwingAssist.glossCalls, 0)
    }

    private func make(phrase: String) throws ->
        (PhraseSession, StubSpeechClient, StubTranslatorClient, HistoryStore) {
        let speech = StubSpeechClient()
        let translator = StubTranslatorClient()
        let assist = StubAssistClient()
        let audio = AudioPlayer()
        let store = try HistoryStore(inMemory: true)
        let name = "ptkwTests.\(UUID().uuidString)"
        let prefs = LanguagePreferences(defaults: UserDefaults(suiteName: name)!)
        prefs.targets = [.pt, .ru, .en]
        let session = PhraseSession(
            phrase: phrase,
            locale: prefs.portugueseLocale,
            voiceName: prefs.currentVoice.voiceName,
            rate: 1.0,
            source: .typed,
            speech: speech, translator: translator, assist: assist,
            audio: audio, store: store, prefs: prefs
        )
        return (session, speech, translator, store)
    }
}
