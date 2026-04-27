import XCTest
@testable import ptkw

@MainActor
final class TextModeViewModelTests: XCTestCase {
    func testOpenDetailUsesPortugueseInputDirectly() async throws {
        let speech = StubSpeechClient()
        let translator = StubTranslatorClient()
        let assist = StubAssistClient()
        let audio = AudioPlayer()
        let store = try HistoryStore(inMemory: true)
        let prefs = LanguagePreferences(defaults: ephemeralDefaults())
        prefs.targets = [.pt, .ru, .en]
        prefs.sourceLanguage = .pt

        let vm = TextModeViewModel(
            speech: speech, translator: translator, assist: assist,
            audio: audio, store: store, prefs: prefs
        )
        vm.text = "obrigado"
        await vm.openDetail()

        let session = try XCTUnwrap(vm.pendingSession)
        XCTAssertEqual(session.phrase, "obrigado")
        XCTAssertEqual(session.locale, prefs.portugueseLocale)
        XCTAssertEqual(translator.translateTextCalls, 0,
                       "Portuguese input should not be translated to Portuguese")
        XCTAssertEqual(speech.callCount, 0, "openDetail must not synthesize")
    }

    func testOpenDetailTranslatesNonPortugueseInput() async throws {
        let speech = StubSpeechClient()
        let translator = StubTranslatorClient()
        let assist = StubAssistClient()
        let audio = AudioPlayer()
        let store = try HistoryStore(inMemory: true)
        let prefs = LanguagePreferences(defaults: ephemeralDefaults())
        prefs.targets = [.pt, .ru, .en]
        prefs.sourceLanguage = .en

        let vm = TextModeViewModel(
            speech: speech, translator: translator, assist: assist,
            audio: audio, store: store, prefs: prefs
        )
        vm.text = "thanks"
        await vm.openDetail()

        let session = try XCTUnwrap(vm.pendingSession)
        XCTAssertEqual(session.phrase, "obrigado")
        XCTAssertEqual(translator.translateTextCalls, 1)
    }

    private func ephemeralDefaults() -> UserDefaults {
        let name = "ptkwTests.\(UUID().uuidString)"
        let d = UserDefaults(suiteName: name)!
        d.removePersistentDomain(forName: name)
        return d
    }
}

// MARK: - Stubs

final class StubSpeechClient: SpeechClient, @unchecked Sendable {
    var callCount = 0
    func synthesize(text: String, voice: VoiceOption, rate: Double) async throws -> (audio: Data, ipa: String) {
        callCount += 1
        return (Data([0xFF, 0xFE]), "o b ɾ i ɣ a ð u")
    }
}

final class StubAssistClient: AssistClient, @unchecked Sendable {
    var triviaCalls = 0
    var glossCalls = 0
    var triviaResponse: String = "A common Portuguese expression."
    var glossResponse: [String: String] = ["obrigado": "thanks"]
    var triviaError: Error?
    var glossError: Error?

    func phraseTrivia(_ phrase: String, locale: PortugueseLocale) async throws -> String {
        triviaCalls += 1
        if let triviaError { throw triviaError }
        return triviaResponse
    }

    func wordGlosses(_ phrase: String, target: Language) async throws -> [String: String] {
        glossCalls += 1
        if let glossError { throw glossError }
        return glossResponse
    }
}

final class StubTranslatorClient: TranslatorClient, @unchecked Sendable {
    var translateCalls = 0
    var translateTextCalls = 0
    var dictionaryCalls = 0
    func translate(_ text: String, targets: Set<Language>) async throws -> [Language: String] {
        translateCalls += 1
        var out: [Language: String] = [:]
        if targets.contains(.pt) { out[.pt] = text }
        if targets.contains(.ru) { out[.ru] = "спасибо" }
        if targets.contains(.en) { out[.en] = "thanks" }
        return out
    }
    func translateText(_ text: String, from: Language, to: Language) async throws -> String {
        translateTextCalls += 1
        if from == to { return text }
        if to == .pt { return "obrigado" }
        if to == .en { return "thanks" }
        if to == .ru { return "спасибо" }
        return text
    }
    func dictionaryLookup(_ word: String, targets: Set<Language>) async throws -> WordDefinition {
        dictionaryCalls += 1
        return WordDefinition(source: word, entries: [
            DictionaryEntry(target: .en, normalizedTarget: "thanks", partOfSpeech: "INTJ", confidence: 0.9)
        ])
    }
}
