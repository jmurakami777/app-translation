import OSLog
import UIKit

struct TranslatedScreen {
    let original: UIImage
    let translated: UIImage
    let blocks: [TranslatedBlock]
    /// Korean texts the translator returned nothing for. They stay in Korean in the picture.
    let untranslatedCount: Int
    /// Translations cut off in the picture. The full text is in `blocks`.
    let shortenedCount: Int
}

/// Screenshot in, English screenshot out: read, group, translate, check numbers, draw.
struct ScreenTranslator {
    var recognizer: any TextRecognizing = VisionTextRecognizer()
    var translator: any TextTranslating = AppleTextTranslator()
    var renderer = OverlayRenderer()

    private static let logger = Logger(subsystem: "com.kolens.app", category: "translation")

    func translate(_ data: Data) async throws -> TranslatedScreen {
        try await translate(ImageLoader.cgImage(from: data))
    }

    func translate(_ image: CGImage) async throws -> TranslatedScreen {
        let lines = try await Self.reporting(.readingFailed) { try await recognizer.lines(in: image) }
        let korean = LineGrouper.group(lines).filter { Hangul.isPresent(in: $0.text) }
        guard !korean.isEmpty else { throw KoLensError.noKoreanText }

        let translations = try await translateAll(korean)
        let blocks = zip(korean, translations).compactMap { block, translation in
            translation.map {
                TranslatedBlock(
                    source: block, translation: $0,
                    needsNumberCheck: NumberGuard.isSuspicious(korean: block.text, english: $0)
                )
            }
        }
        guard !blocks.isEmpty else { throw KoLensError.translationFailed }

        let untranslated = zip(korean, translations).filter { $0.1 == nil }.map { $0.0.frame }
        let output = try renderer.render(
            blocks, untranslated: untranslated, on: image, allLines: lines.map(\.frame)
        )
        return TranslatedScreen(
            original: UIImage(cgImage: image),
            translated: output.image,
            blocks: blocks,
            untranslatedCount: untranslated.count,
            shortenedCount: output.shortenedCount
        )
    }

    /// Turns system errors into a message the user can act on. Shortcuts shows other errors
    /// only as "unknown error".
    private static func reporting<Value>(
        _ fallback: KoLensError, _ work: () async throws -> Value
    ) async throws -> Value {
        do {
            return try await work()
        } catch let error as KoLensError {
            throw error
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            logger.error("System error: \(String(describing: error), privacy: .public)")
            throw fallback
        }
    }

    /// Known app labels and plain amounts are fixed; only the rest goes to the translator.
    private func translateAll(_ blocks: [TextBlock]) async throws -> [String?] {
        let known = FixedTranslation.lookup(all: blocks.map(\.text))
        let unknown = blocks.indices.filter { known[$0] == nil }
        let translated = try await Self.reporting(.translationFailed) {
            try await translator.translate(unknown.map { blocks[$0].text })
        }
        guard translated.count == unknown.count else { throw KoLensError.translationFailed }

        let byIndex = Dictionary(uniqueKeysWithValues: zip(unknown, translated))
        return blocks.indices.map { index in
            let text = known[index] ?? byIndex[index].flatMap { $0 }
            return text.flatMap { $0.isEmpty ? nil : $0 }
        }
    }
}
