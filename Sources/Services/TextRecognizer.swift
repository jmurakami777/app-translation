import CoreGraphics
import Foundation
import Vision

protocol TextRecognizing: Sendable {
    func lines(in image: CGImage) async throws -> [TextLine]
}

/// Reads Korean and English text with Apple's on-device Vision framework.
struct VisionTextRecognizer: TextRecognizing {
    func lines(in image: CGImage) async throws -> [TextLine] {
        var request = RecognizeTextRequest()
        guard request.supportedRecognitionLanguages.contains(where: { $0.languageCode == .korean }) else {
            throw KoLensError.koreanNotSupported
        }
        request.recognitionLevel = .accurate
        request.recognitionLanguages = [
            Locale.Language(identifier: "ko-KR"), Locale.Language(identifier: "en-US"),
        ]
        request.usesLanguageCorrection = true

        let size = CGSize(width: image.width, height: image.height)
        return try await request.perform(on: image).compactMap { observation in
            guard let candidate = observation.topCandidates(1).first else { return nil }
            return TextLine(
                // One code per syllable, as the glossary and the number reader expect.
                text: candidate.string.precomposedStringWithCanonicalMapping
                    .trimmingCharacters(in: .whitespacesAndNewlines),
                frame: observation.boundingBox.toImageCoordinates(size, origin: .upperLeft)
            )
        }
        .filter { !$0.text.isEmpty }
    }
}
