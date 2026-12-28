import CoreGraphics
import Foundation
import OSLog
import Vision

/// The text of one screen and the language it is written in.
struct RecognizedText: Equatable, Sendable {
    let language: SourceLanguage
    let lines: [TextLine]
}

protocol TextRecognizing: Sendable {
    /// Returns nil for a picture without Korean, Japanese or Chinese text.
    func read(_ image: CGImage) async throws -> RecognizedText?
}

/// Reads text with Apple's on-device Vision framework. Asked for several languages at once, Vision
/// takes 円 for an F or a 9. So the page is read once to find its language and once more in this language.
struct VisionTextRecognizer: TextRecognizing {
    /// The edge of a cut-out, as a share of its height. It may show a little of the lines above and below.
    private static let edge: CGFloat = 0.15
    private static let logger = Logger(subsystem: "com.kolens.app", category: "reading")

    /// Shortcuts stops an action that takes too long. After this time the first look has to do.
    var timeForSecondLooks = Duration.seconds(6)

    func read(_ image: CGImage) async throws -> RecognizedText? {
        let texts = try await observe(image, in: SourceLanguage.allCases).map(\.text)
        guard let language = LanguageDetector.language(of: texts) else { return nil }
        return RecognizedText(language: language, lines: try await lines(in: image, language: language))
    }

    /// Unclear parts are cut out and read again. One after the other, because Vision already uses the
    /// whole chip for one of them.
    func lines(in image: CGImage, language: SourceLanguage) async throws -> [TextLine] {
        let found = try await observe(image, in: [language])
        guard let grid = PixelGrid(image) else { return found.map(\.withoutSecondLook) }
        let looks = found.map { SecondLook(at: $0, in: grid, language: language) }
        let order = looks.indices.sorted { (looks[$0].rank, $0) < (looks[$1].rank, $1) }
        let end = ContinuousClock.now + timeForSecondLooks
        var lines = found.map { [$0.withoutSecondLook] }
        for index in order where looks[index].cutOuts.isEmpty || ContinuousClock.now < end {
            guard let answers = try await readAgain(looks[index], in: image, language: language) else { continue }
            lines[index] = looks[index].lines(from: answers)
        }
        return lines.flatMap { $0 }
    }

    /// Nil when Vision fails. Then the first look has to do.
    private func readAgain(
        _ look: SecondLook, in image: CGImage, language: SourceLanguage
    ) async throws -> [TextLine?]? {
        do {
            var answers: [TextLine?] = []
            for cutOut in look.cutOuts {
                answers.append(try await text(in: cutOut, of: image, language: language))
            }
            return answers
        } catch {
            try Task.checkCancellation()
            Self.logger.error("No second look: \(String(describing: error), privacy: .public)")
            return nil
        }
    }

    /// Nil when there is only an icon.
    func text(in part: CGRect, of image: CGImage, language: SourceLanguage) async throws -> TextLine? {
        guard let cutOut = image.cropping(to: part) else { return nil }
        let height = CGFloat(cutOut.height)
        let inside = height * Self.edge...height * (1 - Self.edge)
        let found = try await observe(cutOut, in: [language])
            .filter { inside.contains($0.frame.midY) }
            .sorted { $0.frame.minX < $1.frame.minX }
        guard let certainty = found.map(\.certainty).min() else { return nil }
        return TextLine(text: found.map(\.text).joined(separator: " "), frame: part, certainty: certainty)
    }

    private func observe(_ image: CGImage, in languages: [SourceLanguage]) async throws -> [TextLine] {
        var request = RecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.recognitionLanguages = languages.map(\.nameInVision) + [Locale.Language(identifier: "en-US")]
        request.automaticallyDetectsLanguage = languages.count > 1
        request.usesLanguageCorrection = true

        let size = CGSize(width: image.width, height: image.height)
        return try await request.perform(on: image).compactMap { observation in
            guard let candidate = observation.topCandidates(1).first else { return nil }
            let text = TextCleaner.clean(candidate.string)
            guard !text.isEmpty else { return nil }
            return TextLine(
                text: text,
                frame: observation.boundingBox.toImageCoordinates(size, origin: .upperLeft),
                certainty: Self.certainty(of: candidate.confidence)
            )
        }
    }

    /// Vision answers with 0.3, 0.5 or 1. A Korean line on a Japanese page becomes nonsense with 0.3.
    private static func certainty(of confidence: Float) -> Certainty {
        switch confidence {
        case ..<0.4: .doubtful
        case ..<0.9: .unsure
        default: .certain
        }
    }
}

private extension SourceLanguage {
    var nameInVision: Locale.Language {
        switch self {
        case .korean: Locale.Language(identifier: "ko-KR")
        case .japanese: Locale.Language(identifier: "ja-JP")
        case .simplifiedChinese, .traditionalChinese: Locale.Language(identifier: rawValue)
        }
    }
}
