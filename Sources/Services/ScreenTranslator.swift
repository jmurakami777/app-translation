import OSLog
import UIKit

struct TranslatedScreen {
    let language: SourceLanguage
    let original: UIImage
    let translated: UIImage
    let blocks: [TranslatedBlock]
    /// Texts the translator returned nothing for. They stay as they are in the picture.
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

    private struct Source {
        let block: TextBlock
        /// The fixed translation of a known app label or a plain amount.
        let known: String?

        var hasNumber: Bool { block.text.contains { $0.isASCII && $0.isNumber } }

        /// A known label must have been read correctly. For digits there is no such proof.
        var needsCheck: Bool { block.hasUnclearAmount || (block.isDoubtful && (known == nil || hasNumber)) }
    }

    func translate(_ data: Data) async throws -> TranslatedScreen {
        try await translate(ImageLoader.cgImage(from: data))
    }

    func translate(_ image: CGImage) async throws -> TranslatedScreen {
        let text = try await Self.reporting(.readingFailed) { try await recognizer.read(image) }
        guard let text else { throw KoLensError.nothingToTranslate }
        let sources = Self.textsToTranslate(in: text)
        guard !sources.isEmpty else { throw KoLensError.nothingToTranslate }

        let translations = try await translateAll(sources, from: text.language)
        let blocks = zip(sources, translations).compactMap { source, translation in
            translation.map {
                TranslatedBlock(
                    source: source.block, translation: $0,
                    needsCheck: source.needsCheck
                        || NumberGuard.isSuspicious(source: source.block.text, in: text.language, english: $0)
                )
            }
        }
        guard !blocks.isEmpty else { throw KoLensError.translationFailed }

        let untranslated = zip(sources, translations).filter { $0.1 == nil }.map { $0.0.block.frame }
        let output = try renderer.render(
            blocks, untranslated: untranslated, on: image, allLines: text.lines.map(\.frame)
        )
        return TranslatedScreen(
            language: text.language,
            original: UIImage(cgImage: image),
            translated: output.image,
            blocks: blocks,
            untranslatedCount: untranslated.count,
            shortenedCount: output.shortenedCount
        )
    }

    private static func textsToTranslate(in text: RecognizedText) -> [Source] {
        let blocks = LineGrouper.group(text.lines, in: text.language).filter { text.language.isWritten(in: $0.text) }
        let known = FixedTranslation.lookup(all: blocks.map(\.text), in: text.language)
        let isCalendar = CalendarLetters(in: text.language).isCalendar(blocks.map(\.text))
        return zip(blocks, known).map { Source(block: $0, known: $1) }.filter { source in
            guard LetterCount(source.block.text).total == 1, !source.hasNumber else { return true }
            // Icons look like 三, 口 or ㅁ. In a calendar the weekdays confirm each other.
            let isEasyToRead = isCalendar || !source.block.isDoubtful
            let isKnown = source.known != nil
            let mayBeIcon = source.block.text.count == 1 && text.language != .korean
            return mayBeIcon ? isKnown && isEasyToRead : isKnown || isEasyToRead
        }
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
    private func translateAll(_ sources: [Source], from language: SourceLanguage) async throws -> [String?] {
        let unknown = sources.indices.filter { sources[$0].known == nil }
        let translated = try await Self.reporting(.translationFailed) {
            try await translator.translate(
                unknown.map { NumberNotation.western(sources[$0].block.text, in: language) }, from: language
            )
        }
        guard translated.count == unknown.count else { throw KoLensError.translationFailed }

        let byIndex = Dictionary(uniqueKeysWithValues: zip(unknown, translated))
        return sources.indices.map { index in
            let text = sources[index].known ?? byIndex[index].flatMap { $0 }
            return text.flatMap { $0.isEmpty ? nil : $0 }
        }
    }
}
