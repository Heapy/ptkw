import SwiftUI

struct SettingsView: View {
    @Bindable var prefs: LanguagePreferences
    let store: HistoryStore

    @State private var showClearConfirm = false
    @State private var clearError: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Target languages") {
                    ForEach(Language.allCases) { lang in
                        Toggle(lang.displayName, isOn: binding(for: lang))
                    }
                }

                Section("Portuguese voice") {
                    Picker("Variant", selection: $prefs.portugueseLocale) {
                        ForEach(PortugueseLocale.allCases) { loc in
                            Text(loc.displayName).tag(loc)
                        }
                    }
                    .pickerStyle(.segmented)

                    ForEach(PortugueseLocale.allCases) { loc in
                        Picker("\(loc.displayName) voice", selection: voiceBinding(for: loc)) {
                            ForEach(VoiceOption.voices(for: loc)) { v in
                                Text("\(v.displayName) (\(v.gender.shortLabel))").tag(v.voiceName)
                            }
                        }
                    }
                }

                Section("History") {
                    Button("Clear history", role: .destructive) {
                        showClearConfirm = true
                    }
                    if let err = clearError {
                        Text(err).foregroundStyle(.red).font(.footnote)
                    }
                }
            }
            .navigationTitle("Settings")
            .confirmationDialog("Clear all history?", isPresented: $showClearConfirm, titleVisibility: .visible) {
                Button("Clear", role: .destructive) {
                    do { try store.deleteAll() } catch { clearError = error.localizedDescription }
                }
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    private func voiceBinding(for locale: PortugueseLocale) -> Binding<String> {
        Binding(
            get: { prefs.voice(for: locale).voiceName },
            set: { newName in
                if let v = VoiceOption.find(voiceName: newName) {
                    prefs.selectVoice(v)
                }
            }
        )
    }

    private func binding(for lang: Language) -> Binding<Bool> {
        Binding(
            get: { prefs.targets.contains(lang) },
            set: { isOn in
                if isOn { prefs.targets.insert(lang) } else { prefs.targets.remove(lang) }
            }
        )
    }
}
