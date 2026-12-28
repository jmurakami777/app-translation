import Foundation

/// Machine translation sometimes damages amounts, above all with the Korean units
/// 만 (10,000) and 억 (100,000,000). This checks that every number survived.
enum NumberGuard {
    static func isSuspicious(korean: String, english: String) -> Bool {
        let found = englishNumbers(in: english)
        return koreanNumbers(in: korean).contains { value in
            !found.contains { isSame($0, value) }
        }
    }

    // Longer units first: the pattern takes the first alternative that matches.
    private static let koreanUnits: [(name: String, value: Double)] = [
        ("조", 1e12), ("억", 1e8), ("천만", 1e7), ("백만", 1e6),
        ("십만", 1e5), ("만", 1e4), ("천", 1e3), ("백", 1e2),
    ]
    private static let englishUnits: [String: Double] = [
        "hundred": 1e2, "thousand": 1e3, "million": 1e6, "billion": 1e9, "trillion": 1e12,
    ]
    private static let englishWords: [String: Double] = [
        "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7,
        "eight": 8, "nine": 9, "ten": 10, "eleven": 11, "twelve": 12,
        "once": 1, "twice": 2, "first": 1, "second": 2, "third": 3,
    ]

    static func koreanNumbers(in text: String) -> [Double] {
        let units = koreanUnits.map(\.name).joined(separator: "|")
        // Months and hours are skipped: "12월" becomes "December", "15시" becomes "3 PM".
        // "3시간" (3 hours) is kept.
        let pattern = "([0-9][0-9,]*(?:\\.[0-9]+)?)\\s*(\(units))?(\\s*(?:월|시(?!간)))?"
        let text = withoutMonths(in: text)
        let matches = captures(of: pattern, in: text)

        var totals: [Double] = []
        var previous: (end: Int, unit: Double)?
        for match in matches {
            guard match.groups[2] == nil, let value = parse(match.groups[0]) else {
                previous = nil
                continue
            }
            let unit = koreanUnits.first { $0.name == match.groups[1] }?.value ?? 1
            let amount = value * unit
            // "1억 2,000만" is one amount: the next part follows directly and has a smaller unit.
            if let last = previous, let sum = totals.last,
               unit < last.unit, amount < last.unit,
               isBlank(text, from: last.end, to: match.range.location) {
                totals[totals.count - 1] = sum + amount
            } else {
                totals.append(amount)
            }
            previous = (match.range.location + match.range.length, unit)
        }
        return totals
    }

    static func englishNumbers(in text: String) -> [Double] {
        let lowered = withoutMonths(in: text.lowercased())
        let units = englishUnits.keys.sorted().joined(separator: "|")
        let digits = captures(of: "([0-9][0-9,]*(?:\\.[0-9]+)?)(?:\\s*(\(units))\\b)?", in: lowered)
            .compactMap { match in
                parse(match.groups[0]).map { $0 * (match.groups[1].flatMap { englishUnits[$0] } ?? 1) }
            }
        let words = lowered
            .split { !$0.isLetter }
            .compactMap { englishWords[String($0)] }
        return digits + words
    }

    /// "2026.12.28" may become "December 28, 2026", so only the year and day are compared.
    private static func withoutMonths(in text: String) -> String {
        text.replacingOccurrences(
            of: "([0-9]{4})[.]\\s?[0-9]{1,2}[.]\\s?([0-9]{1,2})", with: "$1 / $2", options: .regularExpression
        )
    }

    private static func isSame(_ left: Double, _ right: Double) -> Bool {
        abs(left - right) <= max(abs(left), abs(right)) * 1e-9
    }

    private static func parse(_ text: String?) -> Double? {
        text.flatMap { Double($0.replacingOccurrences(of: ",", with: "")) }
    }

    private static func isBlank(_ text: String, from start: Int, to end: Int) -> Bool {
        guard end >= start else { return false }
        return (text as NSString)
            .substring(with: NSRange(location: start, length: end - start))
            .allSatisfy(\.isWhitespace)
    }

    private struct Match {
        let range: NSRange
        let groups: [String?]
    }

    private static func captures(of pattern: String, in text: String) -> [Match] {
        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            assertionFailure("Invalid number pattern")
            return []
        }
        let string = text as NSString
        return regex.matches(in: text, range: NSRange(location: 0, length: string.length)).map { result in
            let groups = (1..<result.numberOfRanges).map { index -> String? in
                let range = result.range(at: index)
                return range.location == NSNotFound ? nil : string.substring(with: range)
            }
            return Match(range: result.range, groups: groups)
        }
    }
}
