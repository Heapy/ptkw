import XCTest
@testable import ptkw

@MainActor
final class HistoryStoreTests: XCTestCase {
    func testUpsertAndFindRoundTrip() throws {
        let store = try HistoryStore(inMemory: true)
        let entry = PhraseEntry(
            text: "obrigado",
            locale: .ptPT,
            ipa: "o b ɾ i ɣ a ð u",
            lastVoiceName: "pt-PT-RaquelNeural",
            lastRate: 1.0,
            audioByVoice: ["pt-PT-RaquelNeural": Data([1, 2, 3])],
            translations: [.pt: "obrigado", .ru: "спасибо", .en: "thanks"],
            source: .typed
        )
        try store.upsertPhrase(entry)
        let found = try XCTUnwrap(store.findPhrase(text: "obrigado", locale: .ptPT))
        XCTAssertEqual(found.ipa, "o b ɾ i ɣ a ð u")
        XCTAssertEqual(found.translations[.ru], "спасибо")
        XCTAssertEqual(found.source, .typed)
        XCTAssertEqual(found.audio(for: "pt-PT-RaquelNeural"), Data([1, 2, 3]))
    }

    func testUpsertCoalescesByTextLocale() throws {
        let store = try HistoryStore(inMemory: true)
        let original = PhraseEntry(
            text: "olá", locale: .ptPT,
            ipa: "o l a", lastVoiceName: "pt-PT-RaquelNeural", lastRate: 1.0,
            translations: [.en: "hi"], source: .typed
        )
        try store.upsertPhrase(original)
        let updated = PhraseEntry(
            text: "olá", locale: .ptPT,
            ipa: "ɔ l a", lastVoiceName: "pt-PT-DuarteNeural", lastRate: 1.0,
            translations: [.en: "hello"], source: .typed
        )
        try store.upsertPhrase(updated)
        let entries = try store.recentPhrases()
        XCTAssertEqual(entries.count, 1, "same text+locale should collapse to one row")
        XCTAssertEqual(entries[0].ipa, "ɔ l a")
        XCTAssertEqual(entries[0].translations[.en], "hello")
        XCTAssertEqual(entries[0].lastVoiceName, "pt-PT-DuarteNeural")
    }

    func testUpsertKeepsSeparateRowsByLocale() throws {
        let store = try HistoryStore(inMemory: true)
        try store.upsertPhrase(PhraseEntry(text: "café", locale: .ptPT))
        try store.upsertPhrase(PhraseEntry(text: "café", locale: .ptBR))
        XCTAssertEqual(try store.recentPhrases().count, 2)
        XCTAssertEqual(store.findPhrase(text: "café", locale: .ptPT)?.locale, .ptPT)
        XCTAssertEqual(store.findPhrase(text: "café", locale: .ptBR)?.locale, .ptBR)
    }

    func testAudioByVoiceMergesAcrossUpserts() throws {
        let store = try HistoryStore(inMemory: true)
        let firstVoice = PhraseEntry(
            text: "obrigado", locale: .ptPT,
            lastVoiceName: "pt-PT-RaquelNeural",
            audioByVoice: ["pt-PT-RaquelNeural": Data([1])]
        )
        try store.upsertPhrase(firstVoice)

        let secondVoice = PhraseEntry(
            text: "obrigado", locale: .ptPT,
            lastVoiceName: "pt-PT-DuarteNeural",
            audioByVoice: ["pt-PT-DuarteNeural": Data([2])]
        )
        try store.upsertPhrase(secondVoice)

        let found = try XCTUnwrap(store.findPhrase(text: "obrigado", locale: .ptPT))
        XCTAssertEqual(found.audio(for: "pt-PT-RaquelNeural"), Data([1]))
        XCTAssertEqual(found.audio(for: "pt-PT-DuarteNeural"), Data([2]))
        XCTAssertEqual(try store.recentPhrases().count, 1)
    }

    func testSetAudioRoundTrip() throws {
        let store = try HistoryStore(inMemory: true)
        let entry = PhraseEntry(text: "bom dia", locale: .ptBR)
        try store.upsertPhrase(entry)
        entry.setAudio(Data([7, 7, 7]), for: "pt-BR-FranciscaNeural")
        try store.upsertPhrase(entry)
        let found = try XCTUnwrap(store.findPhrase(text: "bom dia", locale: .ptBR))
        XCTAssertEqual(found.audio(for: "pt-BR-FranciscaNeural"), Data([7, 7, 7]))
    }

    func testAttachDefinitionPersists() throws {
        let store = try HistoryStore(inMemory: true)
        let word = WordEntry(text: "comer")
        let container = store.container
        container.mainContext.insert(word)
        try container.mainContext.save()

        let def = WordDefinition(
            source: "comer",
            entries: [DictionaryEntry(target: .en, normalizedTarget: "to eat", partOfSpeech: "VERB", confidence: 0.9)]
        )
        try store.attachDefinition(def, to: word)

        XCTAssertEqual(word.definition?.entries.count, 1)
        XCTAssertEqual(word.definition?.entries[0].normalizedTarget, "to eat")
    }
}
