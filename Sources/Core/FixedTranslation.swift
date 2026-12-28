import Foundation

/// Translations that need no machine translation: known app labels and plain amounts.
enum FixedTranslation {
    private static let signs: [Character: String] = ["+": "+", "-": "-", "−": "-", "–": "-"]
    /// Above this a Double can no longer hold every whole number.
    private static let largestAmount = 1e15

    private static let weekdays = [
        "일": "Sun", "월": "Mon", "화": "Tue", "수": "Wed", "목": "Thu", "금": "Fri", "토": "Sat",
    ]
    private static let dateUnits = ["년": "year", "월": "month", "일": "day", "시": "hour", "분": "min"]
    /// "년 월 일" of a date picker already has two of the letters.
    private static let weekdaysInACalendar = 4

    /// All labels of one screen. A single letter needs the others around it: 월 is Monday
    /// in a calendar and "month" behind a number.
    static func lookup(all texts: [String]) -> [String?] {
        let isCalendar = Set(texts).intersection(weekdays.keys).count >= weekdaysInACalendar
        let letters = isCalendar ? dateUnits.merging(weekdays) { _, weekday in weekday } : dateUnits
        return texts.map { lookup($0) ?? letters[$0] }
    }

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
