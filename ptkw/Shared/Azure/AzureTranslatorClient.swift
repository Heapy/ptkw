import Foundation

struct DictionaryEntry: Codable, Identifiable, Equatable, Hashable {
    var id: UUID = UUID()
    let target: Language
    let normalizedTarget: String
    let partOfSpeech: String
    let confidence: Double

    enum CodingKeys: String, CodingKey {
        case id, target, normalizedTarget, partOfSpeech, confidence
    }
}

struct WordDefinition: Codable, Equatable, Identifiable {
    var id: String { source }
    let source: String
    let entries: [DictionaryEntry]
}

protocol TranslatorClient: Sendable {
    func translate(_ text: String, targets: Set<Language>) async throws -> [Language: String]
    func translateText(_ text: String, from: Language, to: Language) async throws -> String
    func dictionaryLookup(_ word: String, targets: Set<Language>) async throws -> WordDefinition
}

actor AzureTranslatorClient: TranslatorClient {
    private struct TranslateKey: Hashable { let text: String; let targets: [Language] }
    private struct DictKey: Hashable { let word: String; let targets: [Language] }

    private var translateCache: [TranslateKey: [Language: String]] = [:]
    private var dictCache: [DictKey: WordDefinition] = [:]

    private let endpoint: URL
    private let key: String
    private let region: String
    private let session: URLSession

    init(endpoint: URL = AzureConfig.translatorEndpoint,
         key: String = AzureConfig.translatorKey,
         region: String = AzureConfig.translatorRegion,
         session: URLSession = .shared) {
        self.endpoint = endpoint
        self.key = key
        self.region = region
        self.session = session
    }

    // MARK: - Translate

    func translate(_ text: String, targets: Set<Language>) async throws -> [Language: String] {
        let sortedTargets = targets.sorted { $0.rawValue < $1.rawValue }
        let cacheKey = TranslateKey(text: text, targets: sortedTargets)
        if let hit = translateCache[cacheKey] { return hit }

        var result: [Language: String] = [:]
        if targets.contains(.pt) {
            result[.pt] = text
        }
        let apiTargets = targets.subtracting([.pt])
        if !apiTargets.isEmpty {
            let translated = try await callTranslate(text: text, targets: apiTargets)
            for (lang, value) in translated { result[lang] = value }
        }
        translateCache[cacheKey] = result
        return result
    }

    func translateText(_ text: String, from source: Language, to target: Language) async throws -> String {
        if source == target { return text }
        let translated = try await callTranslate(text: text, from: source, targets: [target])
        guard let value = translated[target] else { throw AzureError.translationEmpty }
        return value
    }

    private func callTranslate(text: String, targets: Set<Language>) async throws -> [Language: String] {
        try await callTranslate(text: text, from: Language.source, targets: targets)
    }

    private func callTranslate(text: String, from source: Language, targets: Set<Language>) async throws -> [Language: String] {
        guard !key.isEmpty, !region.isEmpty else {
            throw AzureError.missingConfig("AZURE_TRANSLATOR_KEY/REGION")
        }
        var components = URLComponents(url: endpoint.appendingPathComponent("translate"),
                                       resolvingAgainstBaseURL: false)!
        var items = [URLQueryItem(name: "api-version", value: "3.0"),
                     URLQueryItem(name: "from", value: source.rawValue)]
        items.append(contentsOf: targets.map { URLQueryItem(name: "to", value: $0.rawValue) })
        components.queryItems = items

        var request = URLRequest(url: components.url!)
        request.httpMethod = "POST"
        request.setValue(key, forHTTPHeaderField: "Ocp-Apim-Subscription-Key")
        request.setValue(region, forHTTPHeaderField: "Ocp-Apim-Subscription-Region")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode([["Text": text]])

        let (body, response) = try await session.data(for: request)
        return try Self.parseTranslate(body: body, response: response)
    }

    static func parseTranslate(body: Data, response: URLResponse) throws -> [Language: String] {
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw AzureError.http(status: http.statusCode, body: String(data: body, encoding: .utf8) ?? "")
        }
        let decoded: [TranslateResponse]
        do {
            decoded = try JSONDecoder().decode([TranslateResponse].self, from: body)
        } catch {
            throw AzureError.decoding(String(describing: error))
        }
        guard let first = decoded.first else { throw AzureError.translationEmpty }
        var out: [Language: String] = [:]
        for t in first.translations {
            if let lang = Language(rawValue: t.to) { out[lang] = t.text }
        }
        return out
    }

    // MARK: - Dictionary lookup

    func dictionaryLookup(_ word: String, targets: Set<Language>) async throws -> WordDefinition {
        let sortedTargets = targets.sorted { $0.rawValue < $1.rawValue }
        let cacheKey = DictKey(word: word, targets: sortedTargets)
        if let hit = dictCache[cacheKey] { return hit }

        // Azure's bilingual dictionary only supports specific language pairs
        // (pt↔en works; pt↔ru does not). Treat a 400 for one target as "no
        // entries for that language" rather than failing the whole lookup.
        var all: [DictionaryEntry] = []
        for target in sortedTargets where target != .pt {
            do {
                let entries = try await callDictionaryLookup(word: word, target: target)
                all.append(contentsOf: entries)
            } catch AzureError.http(let status, _) where status == 400 {
                continue
            }
        }
        let def = WordDefinition(source: word, entries: all)
        dictCache[cacheKey] = def
        return def
    }

    private func callDictionaryLookup(word: String, target: Language) async throws -> [DictionaryEntry] {
        guard !key.isEmpty, !region.isEmpty else {
            throw AzureError.missingConfig("AZURE_TRANSLATOR_KEY/REGION")
        }
        var components = URLComponents(url: endpoint.appendingPathComponent("dictionary/lookup"),
                                       resolvingAgainstBaseURL: false)!
        components.queryItems = [
            URLQueryItem(name: "api-version", value: "3.0"),
            URLQueryItem(name: "from", value: Language.source.rawValue),
            URLQueryItem(name: "to", value: target.rawValue),
        ]

        var request = URLRequest(url: components.url!)
        request.httpMethod = "POST"
        request.setValue(key, forHTTPHeaderField: "Ocp-Apim-Subscription-Key")
        request.setValue(region, forHTTPHeaderField: "Ocp-Apim-Subscription-Region")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode([["Text": word]])

        let (body, response) = try await session.data(for: request)
        return try Self.parseDictionaryLookup(body: body, response: response, target: target)
    }

    static func parseDictionaryLookup(body: Data, response: URLResponse, target: Language) throws -> [DictionaryEntry] {
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw AzureError.http(status: http.statusCode, body: String(data: body, encoding: .utf8) ?? "")
        }
        let decoded: [DictionaryLookupResponse]
        do {
            decoded = try JSONDecoder().decode([DictionaryLookupResponse].self, from: body)
        } catch {
            throw AzureError.decoding(String(describing: error))
        }
        guard let first = decoded.first else { return [] }
        let entries = first.translations
            .sorted { $0.confidence > $1.confidence }
            .prefix(5)
            .map {
                DictionaryEntry(
                    target: target,
                    normalizedTarget: $0.normalizedTarget,
                    partOfSpeech: $0.posTag,
                    confidence: $0.confidence
                )
            }
        return Array(entries)
    }

    // MARK: - Wire format

    private struct TranslateResponse: Decodable {
        struct T: Decodable { let text: String; let to: String }
        let translations: [T]
    }

    private struct DictionaryLookupResponse: Decodable {
        struct T: Decodable {
            let normalizedTarget: String
            let posTag: String
            let confidence: Double
        }
        let translations: [T]
    }
}
