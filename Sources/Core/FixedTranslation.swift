import Foundation

/// Translations that need no machine translation: known app labels and plain amounts.
enum FixedTranslation {
    private static let signs: [Character: String] = ["+": "+", "-": "-", "−": "-", "–": "-"]
    /// Above this a Double can no longer hold every whole number.
    private static let largestAmount = 1e15

    static func lookup(_ text: String) -> String? {
        Glossary.lookup(text) ?? wonAmount(text)
    }

    /// "1억 2,000만원" is always "120,000,000 won". Only a text that is nothing but one
    /// certain amount counts; everything else goes to the translator and the number check.
    static func wonAmount(_ text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        let sign = trimmed.first.flatMap { signs[$0] } ?? ""
        let body = trimmed.dropFirst(sign.count).trimmingCharacters(in: .whitespaces)
        guard let value = KoreanNumberParser.wonValue(of: body), value < largestAmount else { return nil }

        let amount = value.formatted(
            .number.precision(.fractionLength(0...2)).locale(Locale(identifier: "en_US"))
        )
        return "\(sign)\(amount) won"
    }
}
