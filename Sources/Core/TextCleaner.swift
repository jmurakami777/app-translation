import Foundation

/// Brings recognised text into the form that the glossary and the number reader expect.
enum TextCleaner {
    private static let fullWidthForms: ClosedRange<UInt32> = 0xFF01...0xFF5E
    private static let distanceToASCII: UInt32 = 0xFEE0

    /// One code per Korean syllable, and "12,000" instead of the full-width "１２，０００".
    static func clean(_ text: String) -> String {
        let scalars = text.precomposedStringWithCanonicalMapping.unicodeScalars.map { scalar -> Unicode.Scalar in
            guard fullWidthForms.contains(scalar.value) else { return scalar }
            return Unicode.Scalar(scalar.value - distanceToASCII) ?? scalar
        }
        return String(String.UnicodeScalarView(scalars)).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
