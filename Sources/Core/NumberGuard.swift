import Foundation

/// Machine translation sometimes damages amounts, above all with the Korean units
/// 만 (10,000) and 억 (100,000,000). This checks that every number survived.
enum NumberGuard {
    static func isSuspicious(korean: String, english: String) -> Bool {
        let expected = KoreanNumberParser.amounts(in: korean)
        guard !expected.isEmpty else { return false }

        let words = Set(english.lowercased().split { !$0.isLetter }.map(String.init))
        let numbers = englishNumbers(in: english)
        let found = numbers + shortDateParts(in: english)
        let unexplained = numbers.filter { number in
            !expected.contains { contains(number, in: acceptedValues(for: $0)) }
        }
        return expected.contains { amount in
            guard amount.isCertain else { return true }
            let accepted = acceptedValues(for: amount)
            if found.contains(where: { contains($0, in: accepted) }) { return false }

            switch amount.kind {
            case .month:
                return words.isDisjoint(with: monthNames[Int(amount.value) - 1])
            case .hour:
                return !(contains(12, in: accepted) && !words.isDisjoint(with: ["noon", "midnight"]))
            case .plain:
                // "1인당" becomes "per person": a missing 1 is normal, unless another number replaced it.
                return amount.value != 1 || !unexplained.isEmpty
            }
        }
    }

    private static let units: [String: Double] = [
        "hundred": 1e2, "thousand": 1e3, "million": 1e6, "billion": 1e9, "trillion": 1e12,
    ]
    private static let numberWords: [String: Double] = [
        "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7,
        "eight": 8, "nine": 9, "ten": 10, "eleven": 11, "twelve": 12,
        "once": 1, "twice": 2, "first": 1, "second": 2, "third": 3,
    ]
    private static let monthNames: [Set<String>] = [
        ["january", "jan"], ["february", "feb"], ["march", "mar"], ["april", "apr"], ["may"],
        ["june", "jun"], ["july", "jul"], ["august", "aug"], ["september", "sep", "sept"],
        ["october", "oct"], ["november", "nov"], ["december", "dec"],
    ]
    private static let shortDatePattern = TextPattern("(?<![0-9.,])([0-9]{1,2})\\.([0-9]{1,2})(?![0-9.])")
    private static let numberPattern = TextPattern(
        "([0-9]+(?:,[0-9]{3}(?![0-9]))*(?:\\.[0-9]+)?)((?:\\s*(?:hundred|thousand|million|billion|trillion)\\b)*)"
    )

    static func englishNumbers(in text: String) -> [Double] {
        let lowered = TextPattern.date.replacing(in: text.lowercased()) { match in
            match.groups.map { $0 ?? "" }.joined(separator: " ")
        }
        let digits = numberPattern.matches(in: lowered).compactMap { match -> Double? in
            let number = Double((match.groups[0] ?? "").replacingOccurrences(of: ",", with: ""))
            let factors = (match.groups[1] ?? "").split(whereSeparator: \.isWhitespace).compactMap { units[String($0)] }
            return number.map { factors.reduce($0, *) }
        }
        let words = lowered.split { !$0.isLetter }.compactMap { numberWords[String($0)] }
        return digits + words
    }

    /// "12.28" may also be a date, so its month and day count as found too.
    private static func shortDateParts(in text: String) -> [Double] {
        shortDatePattern.matches(in: text).flatMap(\.groups).compactMap { part in
            part.flatMap { Double($0) }
        }
    }

    /// "15시" may be written as 15:00 or 3 PM.
    private static func acceptedValues(for amount: KoreanNumberParser.Amount) -> [Double] {
        guard amount.kind == .hour else { return [amount.value] }
        return [amount.value, amount.value + 12, amount.value - 12]
    }

    private static func contains(_ number: Double, in values: [Double]) -> Bool {
        values.contains { abs($0 - number) <= max(abs($0), abs(number)) * 1e-9 }
    }
}
