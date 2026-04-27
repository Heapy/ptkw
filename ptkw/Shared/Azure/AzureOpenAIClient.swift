import Foundation

protocol AssistClient: Sendable {
    func phraseTrivia(_ phrase: String, locale: PortugueseLocale) async throws -> String
    func wordGlosses(_ phrase: String, target: Language) async throws -> [String: String]
}

actor AzureOpenAIClient: AssistClient {
    private struct TriviaKey: Hashable { let phrase: String; let locale: PortugueseLocale }
    private struct GlossKey: Hashable { let phrase: String; let target: Language }

    private var triviaCache: [TriviaKey: String] = [:]
    private var glossCache: [GlossKey: [String: String]] = [:]

    private let endpoint: String
    private let key: String
    private let deployment: String
    private let apiVersion: String
    private let session: URLSession

    init(endpoint: String = AzureConfig.openAIEndpoint,
         key: String = AzureConfig.openAIKey,
         deployment: String = AzureConfig.openAIDeployment,
         apiVersion: String = "2024-08-01-preview",
         session: URLSession = .shared) {
        self.endpoint = endpoint
        self.key = key
        self.deployment = deployment
        self.apiVersion = apiVersion
        self.session = session
    }

    func phraseTrivia(_ phrase: String, locale: PortugueseLocale) async throws -> String {
        let cacheKey = TriviaKey(phrase: phrase, locale: locale)
        if let hit = triviaCache[cacheKey] { return hit }

        let system = """
        You are an assistant for a Portuguese pronunciation learner. \
        Return a JSON object with a single field `trivia` (string, 3-4 concise sentences, English). \
        Include concrete learner-useful details: meaning, everyday usage or register, and a pronunciation, cultural, or regional note when relevant. \
        Mention regional usage in pt-PT vs pt-BR when it helps explain the phrase. \
        Avoid generic boilerplate. Do not return any other fields.
        """
        let user = "Phrase (\(locale.rawValue)): \(phrase)"
        let payload = try await callChat(system: system, user: user)
        let trivia = try Self.parseTrivia(json: payload)
        triviaCache[cacheKey] = trivia
        return trivia
    }

    func wordGlosses(_ phrase: String, target: Language) async throws -> [String: String] {
        let cacheKey = GlossKey(phrase: phrase, target: target)
        if let hit = glossCache[cacheKey] { return hit }

        let system = """
        You are an assistant for a Portuguese pronunciation learner. \
        For the given Portuguese phrase, return a JSON object with field `glosses`: \
        an object mapping each Portuguese word (lowercased, no punctuation) to a short \
        gloss in \(target.displayName) (≤ 3 words). Include every word in the input. \
        Do not return any other fields.
        """
        let user = "Phrase: \(phrase)"
        let payload = try await callChat(system: system, user: user)
        let glosses = try Self.parseGlosses(json: payload)
        glossCache[cacheKey] = glosses
        return glosses
    }

    // MARK: - Wire format

    private func callChat(system: String, user: String) async throws -> Data {
        guard !endpoint.isEmpty, !key.isEmpty, !deployment.isEmpty else {
            throw AzureError.missingConfig("AZURE_OPENAI_ENDPOINT/KEY/DEPLOYMENT")
        }
        let url = URL(string: "\(endpoint)/openai/deployments/\(deployment)/chat/completions?api-version=\(apiVersion)")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(key, forHTTPHeaderField: "api-key")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body = ChatRequest(
            messages: [
                .init(role: "system", content: system),
                .init(role: "user", content: user),
            ],
            response_format: .init(type: "json_object"),
            temperature: 0.3
        )
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await session.data(for: request)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw AzureError.http(status: http.statusCode, body: String(data: data, encoding: .utf8) ?? "")
        }
        return try Self.extractContent(from: data)
    }

    /// Pulls the inner JSON string out of `choices[0].message.content` and returns it as Data.
    static func extractContent(from envelope: Data) throws -> Data {
        struct Envelope: Decodable {
            struct Choice: Decodable {
                struct Message: Decodable { let content: String }
                let message: Message
            }
            let choices: [Choice]
        }
        let parsed: Envelope
        do {
            parsed = try JSONDecoder().decode(Envelope.self, from: envelope)
        } catch {
            throw AzureError.decoding(String(describing: error))
        }
        guard let first = parsed.choices.first else {
            throw AzureError.decoding("openai: empty choices")
        }
        guard let data = first.message.content.data(using: .utf8) else {
            throw AzureError.decoding("openai: content is not UTF-8")
        }
        return data
    }

    static func parseTrivia(json: Data) throws -> String {
        struct Payload: Decodable { let trivia: String }
        do {
            return try JSONDecoder().decode(Payload.self, from: json).trivia
        } catch {
            throw AzureError.decoding(String(describing: error))
        }
    }

    static func parseGlosses(json: Data) throws -> [String: String] {
        struct Payload: Decodable { let glosses: [String: String] }
        do {
            return try JSONDecoder().decode(Payload.self, from: json).glosses
        } catch {
            throw AzureError.decoding(String(describing: error))
        }
    }

    private struct ChatRequest: Encodable {
        struct Message: Encodable { let role: String; let content: String }
        struct ResponseFormat: Encodable { let type: String }
        let messages: [Message]
        let response_format: ResponseFormat
        let temperature: Double
    }
}
