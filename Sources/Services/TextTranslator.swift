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
        switch await language.translationStatus() {
        case .installed: break
        case .supported: throw KoLensError.languagePackMissing(language)
        case .unsupported: throw KoLensError.languageNotSupported(language)
        @unknown default: throw KoLensError.languageNotSupported(language)
        }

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
