import SwiftUI

struct PhraseDetailView: View {
    @Bindable var session: PhraseSession
    @FocusState private var phraseFocused: Bool

    var body: some View {
        Form {
            Section("Phrase") {
                TextField("Phrase", text: $session.phrase, axis: .vertical)
                    .lineLimit(1...4)
                    .textInputAutocapitalization(.sentences)
                    .focused($phraseFocused)
                    .onChange(of: session.phrase) { old, new in
                        if old != new { session.resetForEditedPhrase() }
                    }
            }

            Section("Voice") {
                Picker("Variant", selection: $session.locale) {
                    ForEach(PortugueseLocale.allCases) { loc in
                        Text(loc.displayName).tag(loc)
                    }
                }
                .pickerStyle(.segmented)

                Picker("Voice", selection: $session.voiceName) {
                    ForEach(VoiceOption.voices(for: session.locale)) { v in
                        Text("\(v.displayName) (\(v.gender.shortLabel))").tag(v.voiceName)
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Rate: \(session.rate, specifier: "%.2f")×")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Slider(value: $session.rate, in: 0.5...1.25, step: 0.05)
                }
            }

            Section {
                Button {
                    phraseFocused = false
                    Task { await session.speak() }
                } label: {
                    HStack {
                        if session.isLoading {
                            ProgressView().controlSize(.small)
                        } else {
                            Image(systemName: "speaker.wave.2.fill")
                        }
                        Text("Speak")
                    }
                }
                .disabled(session.phrase.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || session.isLoading)

                if session.canDefineCurrentPhrase() {
                    Button {
                        phraseFocused = false
                        Task { await session.define() }
                    } label: {
                        HStack {
                            if session.isDefining {
                                ProgressView().controlSize(.small)
                            } else {
                                Image(systemName: "book")
                            }
                            Text("Define")
                        }
                    }
                    .disabled(session.isDefining)
                }
            }

            if !session.ipa.isEmpty {
                Section("IPA") {
                    Text(session.ipa)
                        .font(.system(.body, design: .monospaced))
                        .textSelection(.enabled)
                }
            }

            if !session.translations.isEmpty {
                Section("Translations") {
                    TranslationsList(translations: session.translations, order: orderedTargets)
                }
            }

            triviaSection
            wordGlossesSection

            if let message = session.error {
                Section {
                    Text(message).foregroundStyle(.red).font(.footnote)
                }
            }
        }
        .navigationTitle("Phrase")
        .navigationBarTitleDisplayMode(.inline)
        .scrollDismissesKeyboard(.interactively)
        .task { session.loadFromStoreIfPresent() }
        .sheet(item: Binding(
            get: { session.definition },
            set: { newValue in if newValue == nil { session.clearDefinition() } }
        )) { def in
            WordDefinitionView(definition: def)
        }
    }

    private var orderedTargets: [Language] {
        Language.allCases.filter { session.prefs.targets.contains($0) }
    }

    @ViewBuilder private var triviaSection: some View {
        Section("Trivia") {
            if let trivia = session.phraseTrivia {
                Text(trivia)
                    .font(.body)
                    .textSelection(.enabled)
            }
            Button {
                Task { await session.loadTrivia() }
            } label: {
                HStack {
                    if session.isLoadingTrivia {
                        ProgressView().controlSize(.small)
                    } else {
                        Image(systemName: "sparkles")
                    }
                    Text(session.phraseTrivia == nil ? "Generate trivia" : "Regenerate")
                }
            }
            .disabled(session.isLoadingTrivia
                      || session.phrase.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
    }

    @ViewBuilder private var wordGlossesSection: some View {
        if let target = session.preferredGlossTarget() {
            Section("Word glosses (\(target.displayName))") {
                if let glosses = session.currentWordGlosses, !glosses.isEmpty {
                    ForEach(glosses.keys.sorted(), id: \.self) { word in
                        HStack(alignment: .firstTextBaseline) {
                            Text(word).font(.body)
                            Spacer(minLength: 8)
                            Text(glosses[word] ?? "")
                                .font(.body)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                }
                Button {
                    Task { await session.loadWordGlosses() }
                } label: {
                    HStack {
                        if session.isLoadingGlosses {
                            ProgressView().controlSize(.small)
                        } else {
                            Image(systemName: "character.book.closed")
                        }
                        Text(session.currentWordGlosses == nil ? "Generate per-word translations" : "Regenerate")
                    }
                }
                .disabled(session.isLoadingGlosses
                          || session.phrase.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
    }
}
