import SwiftUI

struct TranslationsList: View {
    let translations: [Language: String]
    let order: [Language]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(order) { lang in
                if let value = translations[lang] {
                    HStack(alignment: .firstTextBaseline) {
                        Text(lang.displayName)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .frame(width: 80, alignment: .leading)
                        Text(value)
                            .font(.body)
                            .textSelection(.enabled)
                        Spacer(minLength: 0)
                    }
                }
            }
        }
    }
}
