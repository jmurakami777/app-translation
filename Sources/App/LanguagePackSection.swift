import SwiftUI
import Translation

/// Shows whether Korean can be translated offline, and downloads the pack if not.
struct LanguagePackSection: View {
    let model: AppModel

    var body: some View {
        Section {
            switch model.languageStatus {
            case .installed:
                Label("Korean to English is ready", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            case .supported:
                Label("The Korean language pack is missing", systemImage: "arrow.down.circle")
                Button("Download language pack", action: model.requestDownload)
            case .unsupported:
                Label("Korean is not available on this iPhone", systemImage: "xmark.circle")
                    .foregroundStyle(.red)
            default:
                ProgressView()
            }
            if let errorMessage = model.downloadError {
                Text(errorMessage).font(.footnote).foregroundStyle(.red)
            }
        } header: {
            Text("Translator")
        } footer: {
            Text("Everything happens on this iPhone. Screenshots are never uploaded and KoLens keeps no copies.")
        }
    }
}
