import PhotosUI
import SwiftUI
import Translation

struct HomeView: View {
    let model: AppModel
    @State private var pickedPhoto: PhotosPickerItem?
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("KoLens")
                .toolbar {
                    if !isIdle {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Close", systemImage: "xmark") { model.clear() }
                        }
                    }
                }
        }
        .overlay {
            // iOS keeps a picture of the app for the app switcher. Hide the translated screen from it.
            if !isIdle, scenePhase != .active {
                Rectangle().fill(.background).ignoresSafeArea()
            }
        }
        .translationTask(model.downloadRequest) { session in
            do {
                try await session.prepareTranslation()
                await model.finishDownload(error: nil)
            } catch {
                await model.finishDownload(error: error)
            }
        }
        .onChange(of: pickedPhoto) { _, photo in
            guard let photo else { return }
            pickedPhoto = nil
            Task { await open(photo) }
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            guard phase == .active else { return }
            Task { await model.refreshLanguageStatus() }
        }
    }

    private var isIdle: Bool {
        if case .idle = model.phase { true } else { false }
    }

    @ViewBuilder
    private var content: some View {
        switch model.phase {
        case .idle:
            List {
                LanguagePackSection(model: model)
                Section {
                    PhotosPicker(selection: $pickedPhoto, matching: .images) {
                        Label("Translate a saved screenshot", systemImage: "photo")
                    }
                } footer: {
                    Text("Use this to test KoLens before you set up the double tap.")
                }
                SetupSection()
            }
        case .working:
            ProgressView("Translating...")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .finished(let screen):
            ResultView(screen: screen)
        case .failed(let message):
            ContentUnavailableView(
                "Not translated", systemImage: "exclamationmark.triangle", description: Text(message)
            )
        }
    }

    private func open(_ photo: PhotosPickerItem) async {
        do {
            guard let data = try await photo.loadTransferable(type: Data.self) else {
                throw KoLensError.unreadableImage
            }
            model.translate(data)
        } catch {
            model.fail(error)
        }
    }
}
