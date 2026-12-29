import Foundation
import Translation

protocol TextTranslating: Sendable {
    /// Returns one entry per input text, in the same order; nil where a text has no translation.
    func translate(_ texts: [String], from language: SourceLanguage) async throws -> [String?]
}

extension SourceLanguage {
    static let english = Locale.Language(identifier: "en")

    var nameInTranslation: Locale.Language { Locale.Language(identifier: rawValue) }

    /// Whether this iPhone can translate the language into English without a server.
    func translationStatus() async -> LanguageAvailability.Status {
        await LanguageAvailability().status(from: nameInTranslation, to: Self.english)
    }
}

/// Apple's on-device translator. Nothing is sent to a server.
struct AppleTextTranslator: TextTranslating {
    func translate(_ texts: [String], from language: SourceLanguage) async throws -> [String?] {
        guard !texts.isEmpty else { return [] }
        // The status is no reason to give up: in the background it can be wrong. It only explains a failure.
        do {
            return try await answers(to: texts, from: language)
        } catch let error where !(error is CancellationError) {
            throw Self.failure(error, status: await language.translationStatus(), language: language)
        }
    }

    /// What iOS said goes into the message, because the log of the iPhone cannot be read from the PC.
    static func failure(
        _ error: any Error, status: LanguageAvailability.Status, language: SourceLanguage
    ) -> KoLensError {
        let reason = String(String(describing: error).prefix(120))
        return switch status {
        case .installed: .translationRefused(language, reason: reason)
        case .supported: .languagePackMissing(language, reason: reason)
        case .unsupported: .languageNotSupported(language)
        @unknown default: .translationRefused(language, reason: reason)
        }
    }

    private func answers(to texts: [String], from language: SourceLanguage) async throws -> [String?] {
        let session = TranslationSession(
            installedSource: language.nameInTranslation, target: SourceLanguage.english
        )
        let requests = texts.enumerated().map { index, text in
            TranslationSession.Request(sourceText: text, clientIdentifier: String(index))
        }
        let responses = try await session.translations(from: requests)
        let byIndex = Dictionary(
            responses.compactMap { response in
                response.clientIdentifier.flatMap(Int.init).map { ($0, response.targetText) }
            },
            uniquingKeysWith: { first, _ in first }
        )
        return texts.indices.map { byIndex[$0] }
    }
}
