import SwiftUI

struct WordDefinitionView: View {
    let definition: WordDefinition

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text(definition.source)
                        .font(.title2.bold())
                }
                if groupedByTarget.isEmpty {
                    Section {
                        Text("No dictionary entries for the selected languages. Azure's bilingual dictionary supports Portuguese ↔ English only.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                ForEach(groupedByTarget, id: \.0) { target, entries in
                    Section(target.displayName) {
                        if entries.isEmpty {
                            Text("No entries.").foregroundStyle(.secondary)
                        }
                        ForEach(entries) { entry in
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(entry.normalizedTarget).font(.body)
                                    Text(entry.partOfSpeech)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text("\(Int(entry.confidence * 100))%")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Definition")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var groupedByTarget: [(Language, [DictionaryEntry])] {
        let grouped = Dictionary(grouping: definition.entries, by: { $0.target })
        return grouped.keys
            .sorted { $0.rawValue < $1.rawValue }
            .map { ($0, grouped[$0] ?? []) }
    }
}
