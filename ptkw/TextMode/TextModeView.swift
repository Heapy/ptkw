import SwiftUI

struct TextModeView: View {
    @Bindable var viewModel: TextModeViewModel
    @FocusState private var phraseFocused: Bool

    var body: some View {
        NavigationStack {
            Form {
                Section("Phrase") {
                    Picker("From", selection: $viewModel.prefs.sourceLanguage) {
                        ForEach(Language.allCases) { lang in
                            Text(lang.displayName).tag(lang)
                        }
                    }
                    TextField(placeholder, text: $viewModel.text, axis: .vertical)
                        .lineLimit(1...4)
                        .textInputAutocapitalization(.sentences)
                        .autocorrectionDisabled(false)
                        .focused($phraseFocused)
                        .submitLabel(.done)
                }

                Section {
                    Button {
                        phraseFocused = false
                        Task { await viewModel.openDetail() }
                    } label: {
                        HStack {
                            if viewModel.isLoading {
                                ProgressView().controlSize(.small)
                            } else {
                                Image(systemName: "arrow.right.circle.fill")
                            }
                            Text("Open")
                        }
                    }
                    .disabled(viewModel.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || viewModel.isLoading)
                }

                if let message = viewModel.error {
                    Section {
                        Text(message).foregroundStyle(.red).font(.footnote)
                    }
                }
            }
            .navigationTitle("Text")
            .scrollDismissesKeyboard(.interactively)
            .navigationDestination(item: $viewModel.pendingSession) { session in
                PhraseDetailView(session: session)
            }
        }
    }

    private var placeholder: String {
        switch viewModel.prefs.sourceLanguage {
        case .pt: return "Digite em português…"
        case .ru: return "Введите по-русски…"
        case .en: return "Type in English…"
        }
    }
}
