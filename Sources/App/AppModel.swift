import Foundation
import Observation
import Translation

@MainActor
@Observable
final class AppModel {
    static let shared = AppModel()

    enum Phase {
        case idle
        case working
        case finished(TranslatedScreen)
        case failed(String)
    }

    private(set) var phase: Phase = .idle
    private(set) var languageStatus: LanguageAvailability.Status?
    private(set) var downloadRequest: TranslationSession.Configuration?
    private(set) var downloadError: String?
    private var task: Task<Void, Never>?

    func translate(_ data: Data) {
        task?.cancel()
        phase = .working
        task = Task {
            do {
                let screen = try await ScreenTranslator().translate(data)
                guard !Task.isCancelled else { return }
                phase = .finished(screen)
            } catch {
                guard !Task.isCancelled else { return }
                phase = .failed(error.localizedDescription)
            }
        }
    }

    func fail(_ error: any Error) {
        phase = .failed(error.localizedDescription)
    }

    func clear() {
        task?.cancel()
        phase = .idle
    }

    func requestDownload() {
        downloadError = nil
        if downloadRequest == nil {
            downloadRequest = .init(source: TranslationLanguage.source, target: TranslationLanguage.target)
        } else {
            downloadRequest?.invalidate()
        }
    }

    func finishDownload(error: (any Error)?) async {
        downloadError = error?.localizedDescription
        await refreshLanguageStatus()
    }

    func refreshLanguageStatus() async {
        languageStatus = await LanguageAvailability().status(
            from: TranslationLanguage.source, to: TranslationLanguage.target
        )
    }
}
