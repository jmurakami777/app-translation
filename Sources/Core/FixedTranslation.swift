import Foundation

/// Translations that need no machine translation: known app labels and plain amounts.
enum FixedTranslation {
    private static let signs: [Character: String] = ["+": "+", "-": "-", "−": "-", "–": "-"]
    private static let currencySymbols: [Character: String] = ["¥": "¥", "￥": "¥", "$": "$", "₩": "₩"]
    /// The arrow of a menu row: "5,000원 >"
    private static let arrows: Set<Character> = Set(" >›〉")
    /// Above this a Double can no longer hold every whole number.
    private static let largestAmount = 1e15
    /// "3조" without a currency is team 3 rather than 3 trillion.
    private static let largestCount = 1e12

    /// All labels of one screen. A single letter needs the others around it: 월 is Monday
    /// in a calendar and "month" behind a number, 名 a first name only beside 姓 (last name).
    static func lookup(all texts: [String], in language: SourceLanguage) -> [String?] {
        let letters = CalendarLetters(in: language)
        let weekdays = letters.isCalendar(texts) ? letters.weekdays : [:]
        let names = texts.contains("姓") ? ["名": "First name"] : [:]
        return texts.map { lookup($0, in: language) ?? weekdays[$0] ?? names[$0] ?? letters.units[$0] }
    }

    static func lookup(_ text: String, in language: SourceLanguage) -> String? {
        Glossary.lookup(text, in: language) ?? amount(text, in: language)
    }

    /// "1억 2,000만원" is always "120,000,000 won", "1.2万+" "12,000+" and "¥3.5万" "¥35,000".
    /// Only a text that is nothing but one certain amount counts; everything else goes to the
    /// translator and the number check.
    static func amount(_ text: String, in language: SourceLanguage) -> String? {
        guard NumberNotation.isClear(text, in: language) else { return nil }
        var rest = Substring(NumberNotation.korean(text, in: language))
        let sign = removeFirst(from: &rest, in: signs)
        let symbol = removeFirst(from: &rest, in: currencySymbols)
        while let last = rest.last, arrows.contains(last) { rest.removeLast() }
        guard let amount = KoreanNumberParser.onlyAmount(in: rest.trimmingCharacters(in: .whitespaces)),
              amount.value < largestAmount else { return nil }

        let digits = amount.value.formatted(
            .number.precision(.fractionLength(0...2)).locale(Locale(identifier: "en_US"))
        )
        switch amount.ending {
        case "원" where symbol == nil:
            return "\(sign ?? "")\(digits) \(language.currency)"
        case "", "+":
            guard amount.hasUnit, amount.value < largestCount else { return nil }
            return "\(sign ?? "")\(symbol ?? "")\(digits)\(amount.ending)"
        default:
            return nil
        }
    }

    private static func removeFirst(from text: inout Substring, in known: [Character: String]) -> String? {
        let trimmed = text.drop { $0.isWhitespace }
        guard let first = trimmed.first, let result = known[first] else { return nil }
        text = trimmed.dropFirst()
        return result
    }
}
