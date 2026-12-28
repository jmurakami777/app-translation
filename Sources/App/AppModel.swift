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
    /// Empty until iOS has answered.
    private(set) var languageStatus: [SourceLanguage: LanguageAvailability.Status] = [:]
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

    func requestDownload(of language: SourceLanguage) {
        downloadError = nil
        if downloadRequest?.source == language.nameInTranslation {
            // The same request again needs a push, or SwiftUI sees no change.
            downloadRequest?.invalidate()
        } else {
            downloadRequest = .init(source: language.nameInTranslation, target: SourceLanguage.english)
        }
    }

    func finishDownload(error: (any Error)?) async {
        downloadError = error.flatMap(Self.message)
        await refreshLanguageStatus()
    }

    /// Closing the question or starting another download is no failure.
    static func message(for error: any Error) -> String? {
        let isCancelled = error is CancellationError || (error as? CocoaError)?.code == .userCancelled
        return isCancelled ? nil : error.localizedDescription
    }

    func refreshLanguageStatus() async {
        for language in SourceLanguage.allCases {
            languageStatus[language] = await language.translationStatus()
        }
    }
}
