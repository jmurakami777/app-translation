import Foundation

/// Brings recognised text into the form that the glossary and the number reader expect.
enum TextCleaner {
    private static let fullWidthForms: ClosedRange<UInt32> = 0xFF01...0xFF5E
    private static let distanceToASCII: UInt32 = 0xFEE0

    /// Banks in Japan print names in narrow letters: ﾔﾏﾀﾞ.
    private static let narrowKana = TextPattern("[\\uFF66-\\uFF9F]+")

    /// One code per syllable, ヤマダ instead of ﾔﾏﾀﾞ and "12,000" instead of the full-width "１２，０００".
    static func clean(_ text: String) -> String {
        let composed = narrowKana.replacing(in: text) { match in
            match.text.precomposedStringWithCompatibilityMapping
        }
        let scalars = composed.precomposedStringWithCanonicalMapping.unicodeScalars.map { scalar -> Unicode.Scalar in
            guard fullWidthForms.contains(scalar.value) else { return scalar }
            return Unicode.Scalar(scalar.value - distanceToASCII) ?? scalar
        }
        return String(String.UnicodeScalarView(scalars)).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
