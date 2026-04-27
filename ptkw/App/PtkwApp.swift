import SwiftData
import SwiftUI

@main
struct PtkwApp: App {
    @State private var prefs = LanguagePreferences()
    @State private var audio = AudioPlayer()

    private let speech: SpeechClient = AzureSpeechClient()
    private let vision: VisionClient = AzureVisionClient()
    private let translator: TranslatorClient = AzureTranslatorClient()
    private let assist: AssistClient = AzureOpenAIClient()
    private let store: HistoryStore

    init() {
        Self.runOneTimeSchemaWipe()
        do {
            self.store = try HistoryStore()
        } catch {
            fatalError("Could not initialize HistoryStore: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView(
                speech: speech,
                vision: vision,
                translator: translator,
                assist: assist,
                audio: audio,
                store: store,
                prefs: prefs
            )
        }
        .modelContainer(store.container)
    }

    private static func runOneTimeSchemaWipe() {
        let key = "ptkw.schemaVersion"
        let current = UserDefaults.standard.integer(forKey: key)
        if current < 2 {
            HistoryStore.deleteStoreFiles()
            UserDefaults.standard.set(2, forKey: key)
        }
    }
}
