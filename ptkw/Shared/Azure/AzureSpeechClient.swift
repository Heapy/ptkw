import Foundation
#if canImport(MicrosoftCognitiveServicesSpeech)
import MicrosoftCognitiveServicesSpeech
#endif

protocol SpeechClient: Sendable {
    func synthesize(text: String, voice: VoiceOption, rate: Double) async throws -> (audio: Data, ipa: String)
}

actor AzureSpeechClient: SpeechClient {
    private struct CacheKey: Hashable {
        let text: String
        let voice: String
        let rate: Double
    }

    private var cache: [CacheKey: (Data, String)] = [:]
    private let key: String
    private let region: String

    init(key: String = AzureConfig.speechKey, region: String = AzureConfig.speechRegion) {
        self.key = key
        self.region = region
    }

    func synthesize(text: String, voice: VoiceOption, rate: Double) async throws -> (audio: Data, ipa: String) {
        let cacheKey = CacheKey(text: text, voice: voice.voiceName, rate: rate)
        if let hit = cache[cacheKey] { return hit }

        guard !key.isEmpty, !region.isEmpty else {
            throw AzureError.missingConfig("AZURE_SPEECH_KEY/REGION")
        }

        let ssml = SSMLBuilder.build(text: text, voice: voice, rate: rate)
        let result = try await performSynthesis(ssml: ssml)
        cache[cacheKey] = result
        return result
    }

    #if canImport(MicrosoftCognitiveServicesSpeech)
    // The iOS SDK does not expose phoneme events or a phoneme-alphabet property,
    // so we return an empty IPA string. Populating IPA would require a separate
    // REST path or a server-side component; tracked as a follow-up.
    private func performSynthesis(ssml: String) async throws -> (Data, String) {
        let config = try SPXSpeechConfiguration(subscription: key, region: region)
        config.setSpeechSynthesisOutputFormat(.audio24Khz48KBitRateMonoMp3)

        let synthesizer = try SPXSpeechSynthesizer(speechConfiguration: config, audioConfiguration: nil)
        let result = try synthesizer.speakSsml(ssml)

        if result.reason == .canceled {
            let details = try SPXSpeechSynthesisCancellationDetails(fromCanceledSynthesisResult: result)
            throw AzureError.synthesisFailed(details.errorDetails ?? "canceled")
        }

        let audio = result.audioData ?? Data()
        return (audio, "")
    }
    #else
    private func performSynthesis(ssml: String) async throws -> (Data, String) {
        throw AzureError.missingConfig("MicrosoftCognitiveServicesSpeech SDK not linked")
    }
    #endif
}
