import Foundation

/// Translations that need no machine translation: known app labels and plain amounts.
enum FixedTranslation {
    static func lookup(_ text: String) -> String? {
        Glossary.lookup(text) ?? wonAmount(text)
    }

    /// "1억 2,000만원" is always "120,000,000 won". Only a text that is nothing but an amount counts.
    static func wonAmount(_ text: String) -> String? {
        let compact = text.filter { !$0.isWhitespace }
        // Every further number must follow a unit. Without that rule a long row of digits
        // could be split in countless ways and block the search.
        let number = "[0-9][0-9,]*(?:\\.[0-9]+)?"
        let pattern = "^[+-]?\(number)(?:[조억만천백십]+\(number))*[조억만천백십]*원$"
        guard compact.range(of: pattern, options: .regularExpression) != nil else { return nil }

        let values = NumberGuard.koreanNumbers(in: compact)
        guard values.count == 1, let value = values.first else { return nil }
        let amount = value.formatted(
            .number.precision(.fractionLength(0...2)).locale(Locale(identifier: "en_US"))
        )
        let sign = compact.first.flatMap { "+-".contains($0) ? String($0) : nil } ?? ""
        return "\(sign)\(amount) won"
    }
}
