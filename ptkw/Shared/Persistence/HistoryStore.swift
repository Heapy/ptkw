import Foundation
import SwiftData

@MainActor
final class HistoryStore {
    let container: ModelContainer
    private var context: ModelContext { container.mainContext }

    init(inMemory: Bool = false) throws {
        let config: ModelConfiguration
        if inMemory {
            config = ModelConfiguration(isStoredInMemoryOnly: true)
        } else {
            config = ModelConfiguration(url: Self.defaultStoreURL)
        }
        self.container = try ModelContainer(
            for: PhraseEntry.self, WordEntry.self,
            configurations: config
        )
    }

    static var defaultStoreURL: URL {
        let appSupport = (try? FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )) ?? URL.documentsDirectory
        return appSupport.appendingPathComponent("ptkw-history.store")
    }

    /// Removes the on-disk SQLite store and its sidecars. Used by the one-time
    /// schema-bump wipe in PtkwApp; the new container starts with a fresh schema.
    static func deleteStoreFiles() {
        let url = defaultStoreURL
        let fm = FileManager.default
        let parent = url.deletingLastPathComponent()
        let stem = url.lastPathComponent
        guard let entries = try? fm.contentsOfDirectory(atPath: parent.path) else { return }
        for entry in entries where entry.hasPrefix(stem) {
            try? fm.removeItem(at: parent.appendingPathComponent(entry))
        }
    }

    func upsertPhrase(_ entry: PhraseEntry) throws {
        let existing = findPhrase(text: entry.text, locale: entry.locale)
        if let existing, existing !== entry {
            if !entry.ipa.isEmpty { existing.ipa = entry.ipa }
            var mergedAudio = existing.audioByVoice
            for (voice, data) in entry.audioByVoice { mergedAudio[voice] = data }
            existing.audioByVoice = mergedAudio
            if !entry.translations.isEmpty { existing.translations = entry.translations }
            if !entry.lastVoiceName.isEmpty { existing.lastVoiceName = entry.lastVoiceName }
            existing.lastRate = entry.lastRate
            existing.source = entry.source
            existing.createdAt = entry.createdAt
            if let trivia = entry.phraseTrivia { existing.phraseTrivia = trivia }
            if !entry.wordGlosses.isEmpty {
                var mergedGlosses = existing.wordGlosses
                for (lang, dict) in entry.wordGlosses { mergedGlosses[lang] = dict }
                existing.wordGlosses = mergedGlosses
            }
        } else if existing == nil {
            context.insert(entry)
        }
        try context.save()
    }

    func attachDefinition(_ def: WordDefinition, to word: WordEntry) throws {
        word.definition = def
        try context.save()
    }

    func recentPhrases(limit: Int = 100) throws -> [PhraseEntry] {
        var descriptor = FetchDescriptor<PhraseEntry>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        descriptor.fetchLimit = limit
        return try context.fetch(descriptor)
    }

    func findPhrase(text: String, locale: PortugueseLocale) -> PhraseEntry? {
        let raw = locale.rawValue
        let descriptor = FetchDescriptor<PhraseEntry>(
            predicate: #Predicate { $0.text == text && $0.localeRaw == raw }
        )
        return (try? context.fetch(descriptor))?.first
    }

    func deleteAll() throws {
        try context.delete(model: PhraseEntry.self)
        try context.delete(model: WordEntry.self)
        try context.save()
    }
}
