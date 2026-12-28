import SwiftUI

struct ResultView: View {
    let screen: TranslatedScreen
    @State private var isShowingOriginal = false

    private var hasOrangeFrames: Bool {
        screen.blocks.contains(where: \.needsCheck)
            || screen.untranslatedCount > 0 || screen.shortenedCount > 0
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Picker("Language", selection: $isShowingOriginal) {
                    Text("English").tag(false)
                    Text(screen.language.name).tag(true)
                }
                .pickerStyle(.segmented)

                Image(uiImage: isShowingOriginal ? screen.original : screen.translated)
                    .resizable()
                    .scaledToFit()
                    .clipShape(.rect(cornerRadius: 12))
                    .accessibilityLabel(isShowingOriginal ? "Original screen" : "Translated screen")

                notes

                Text("All texts").font(.headline)
                ForEach(Array(screen.blocks.enumerated()), id: \.offset) { _, block in
                    TextPairRow(block: block)
                }
            }
            .padding()
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private var notes: some View {
        if hasOrangeFrames {
            Label(
                "Orange frame: check this against the original screen. The text or a number may be wrong, cut off or not translated.",
                systemImage: "exclamationmark.triangle.fill"
            )
            .font(.footnote)
            .foregroundStyle(.orange)
        }
        if screen.untranslatedCount > 0 {
            Label("\(screen.untranslatedCount) texts could not be translated.", systemImage: "info.circle")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
}

private struct TextPairRow: View {
    let block: TranslatedBlock

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(block.translation)
                if block.needsCheck {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                        .accessibilityLabel("Check this text")
                }
            }
            Text(block.source.text).font(.footnote).foregroundStyle(.secondary)
            Divider()
        }
        .textSelection(.enabled)
    }
}
