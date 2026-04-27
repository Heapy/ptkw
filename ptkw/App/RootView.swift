import SwiftUI

struct RootView: View {
    let speech: SpeechClient
    let vision: VisionClient
    let translator: TranslatorClient
    let assist: AssistClient
    let audio: AudioPlayer
    let store: HistoryStore
    let prefs: LanguagePreferences

    @State private var textVM: TextModeViewModel
    @State private var photoVM: PhotoModeViewModel
    @State private var historyVM: HistoryViewModel

    init(speech: SpeechClient,
         vision: VisionClient,
         translator: TranslatorClient,
         assist: AssistClient,
         audio: AudioPlayer,
         store: HistoryStore,
         prefs: LanguagePreferences) {
        self.speech = speech
        self.vision = vision
        self.translator = translator
        self.assist = assist
        self.audio = audio
        self.store = store
        self.prefs = prefs
        _textVM = State(initialValue: TextModeViewModel(
            speech: speech, translator: translator, assist: assist,
            audio: audio, store: store, prefs: prefs
        ))
        _photoVM = State(initialValue: PhotoModeViewModel(
            speech: speech, vision: vision, translator: translator,
            assist: assist, audio: audio, store: store, prefs: prefs
        ))
        _historyVM = State(initialValue: HistoryViewModel(
            store: store, speech: speech, translator: translator,
            assist: assist, audio: audio
        ))
    }

    var body: some View {
        TabView {
            TextModeView(viewModel: textVM)
                .tabItem { Label("Text", systemImage: "text.cursor") }
            PhotoModeView(viewModel: photoVM)
                .tabItem { Label("Photo", systemImage: "camera") }
            HistoryView(viewModel: historyVM, prefs: prefs)
                .tabItem { Label("History", systemImage: "clock") }
            SettingsView(prefs: prefs, store: store)
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
    }
}
