import Foundation
import Translation

protocol TextTranslating: Sendable {
    /// Returns one entry per input text, in the same order; nil where a text has no translation.
    func translate(_ texts: [String]) async throws -> [String?]
}

enum TranslationLanguage {
    static let source = Locale.Language(identifier: "ko")
    static let target = Locale.Language(identifier: "en")
}

/// Apple's on-device translator. Nothing is sent to a server.
struct AppleTextTranslator: TextTranslating {
    func translate(_ texts: [String]) async throws -> [String?] {
        guard !texts.isEmpty else { return [] }
        switch await LanguageAvailability().status(
            from: TranslationLanguage.source, to: TranslationLanguage.target
        ) {
        case .installed: break
        case .supported: throw KoLensError.languagePackMissing
        case .unsupported: throw KoLensError.koreanNotSupported
        @unknown default: throw KoLensError.koreanNotSupported
        }

        let session = TranslationSession(
            installedSource: TranslationLanguage.source, target: TranslationLanguage.target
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
