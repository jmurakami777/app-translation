import SwiftUI
import Translation

/// Shows which languages can be translated offline, and downloads the missing ones.
struct LanguagePackSection: View {
    let model: AppModel

    var body: some View {
        Section {
            ForEach(SourceLanguage.allCases, id: \.self) { language in
                row(for: language)
            }
            if let errorMessage = model.downloadError {
                Text(errorMessage).font(.footnote).foregroundStyle(.red)
            }
        } header: {
            Text("Translates into English")
        } footer: {
            Text("""
                Download the languages of your apps. Everything happens on this iPhone: screenshots \
                are never uploaded and KoLens keeps no copies.
                """)
        }
    }

    @ViewBuilder
    private func row(for language: SourceLanguage) -> some View {
        switch model.languageStatus[language] {
        case .installed:
            Label("\(language.name) is ready", systemImage: "checkmark.circle.fill")
                .foregroundStyle(.green)
        case .supported:
            LabeledContent {
                Button("Download") { model.requestDownload(of: language) }
                    .buttonStyle(.bordered)
                    .accessibilityLabel("Download \(language.name)")
            } label: {
                Label(language.name, systemImage: "arrow.down.circle")
            }
        case .unsupported:
            Label("\(language.name) is not available on this iPhone", systemImage: "xmark.circle")
                .foregroundStyle(.red)
        default:
            LabeledContent(language.name) { ProgressView() }
        }
    }
}
