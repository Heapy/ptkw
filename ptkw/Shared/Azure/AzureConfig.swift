import Foundation

enum AzureConfig {
    static let speechKey = value("AZURE_SPEECH_KEY")
    static let speechRegion = value("AZURE_SPEECH_REGION")
    static let visionEndpoint = value("AZURE_VISION_ENDPOINT")
    static let visionKey = value("AZURE_VISION_KEY")
    static let translatorKey = value("AZURE_TRANSLATOR_KEY")
    static let translatorRegion = value("AZURE_TRANSLATOR_REGION")
    static let translatorEndpoint = URL(string: "https://api.cognitive.microsofttranslator.com")!
    static let openAIEndpoint = value("AZURE_OPENAI_ENDPOINT")
    static let openAIKey = value("AZURE_OPENAI_KEY")
    static let openAIDeployment = value("AZURE_OPENAI_DEPLOYMENT")

    private static func value(_ key: String) -> String {
        (Bundle.main.object(forInfoDictionaryKey: key) as? String) ?? ""
    }
}
