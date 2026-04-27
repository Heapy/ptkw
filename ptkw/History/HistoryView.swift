import SwiftUI

struct HistoryView: View {
    @Bindable var viewModel: HistoryViewModel
    let prefs: LanguagePreferences

    var body: some View {
        NavigationStack {
            List {
                if viewModel.entries.isEmpty {
                    ContentUnavailableView(
                        "No history yet",
                        systemImage: "clock",
                        description: Text("Words and phrases you look up will appear here.")
                    )
                }
                ForEach(viewModel.entries) { entry in
                    Button {
                        viewModel.openDetail(entry, prefs: prefs)
                    } label: {
                        row(for: entry)
                    }
                    .buttonStyle(.plain)
                }
            }
            .navigationTitle("History")
            .onAppear { viewModel.refresh() }
            .refreshable { viewModel.refresh() }
            .navigationDestination(item: $viewModel.pendingSession) { session in
                PhraseDetailView(session: session)
            }
        }
    }

    @ViewBuilder private func row(for entry: PhraseEntry) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(entry.text).font(.body)
                Text(entry.createdAt, style: .relative)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: entry.source == .ocr ? "camera" : "text.cursor")
                .foregroundStyle(.secondary)
            if !entry.audioByVoice.isEmpty {
                Image(systemName: "speaker.wave.2")
                    .foregroundStyle(.secondary)
            }
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .contentShape(Rectangle())
    }
}
