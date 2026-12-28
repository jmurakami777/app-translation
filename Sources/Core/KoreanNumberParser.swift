import Foundation

/// Reads Korean amounts such as "1억 2,000만", "3천5백만" or "2만천".
///
/// An amount is a row of parts with falling units: 조, 억, 만, none. Each part is a number
/// or a row of numbers with falling units: 천, 백, 십.
enum KoreanNumberParser {
    enum Kind: Equatable, Sendable {
        case plain
        /// "12.30" is a number or 30 December.
        case numberOrDate(day: Int)
        case percent
        /// "2026년", its short form "26년", or a number of years.
        case year
        case month
        case day
        case hour
        case minute
    }

    struct Amount: Equatable, Sendable {
        let value: Double
        /// False when the text can be read in two ways: "1억 5천" often means 1억 5,000만,
        /// and "12.500" is usually a misread "12,500".
        let isCertain: Bool
        let kind: Kind
    }

    /// Every number in a text.
    static func amounts(in text: String) -> [Amount] {
        let tokens = tokenise(KoreanNumberSpelling.normalise(text))
        var result: [Amount] = []
        var index = 0
        while index < tokens.count {
            guard let reading = readAmount(in: tokens, from: index) else {
                index += 1
                continue
            }
            result.append(Amount(
                value: reading.value, isCertain: reading.isCertain,
                kind: kind(of: reading, startingAt: index, after: result.last?.kind, in: tokens)
            ))
            index = reading.end
        }
        return result
    }

    /// A text that is one certain amount and nothing else.
    struct OnlyAmount: Equatable, Sendable {
        let value: Double
        /// "1.2만" has a unit, "12,000" has none.
        let hasUnit: Bool
        /// The one letter behind the number: "원", "+" or nothing.
        let ending: String
    }

    static func onlyAmount(in text: String) -> OnlyAmount? {
        let tokens = tokenise(text)
        guard let reading = readAmount(in: tokens, from: 0), reading.isCertain else { return nil }
        let hasUnit = tokens[..<reading.end].contains { token in
            switch token {
            case .smallUnit, .bigUnit: true
            case .number, .space, .other: false
            }
        }
        let rest = tokens[skipSpaces(in: tokens, from: reading.end)...]
        guard let last = rest.first else { return OnlyAmount(value: reading.value, hasUnit: hasUnit, ending: "") }
        guard rest.count == 1, case .other(let ending) = last else { return nil }
        return OnlyAmount(value: reading.value, hasUnit: hasUnit, ending: ending)
    }

    // MARK: - Tokens

    private enum Token {
        /// The digits behind the point and what follows the number: "%", "kg".
        case number(Double, decimals: String, measure: String)
        case smallUnit(Double)
        case bigUnit(Double)
        case space
        case other(String)
    }

    private static let smallUnits: [String: Double] = ["천": 1e3, "백": 1e2, "십": 1e1]
    private static let bigUnits: [String: Double] = ["조": 1e12, "억": 1e8, "만": 1e4]
    private static let hundredMillion = 1e8

    /// A unit stands directly behind a number or another unit. After a space it only counts when
    /// the row ends in 원. Otherwise "5 조회" (search) and "2 만두" (dumplings) would be amounts.
    private static let unitPattern =
        "(?<=[0-9조억만천백십])\(KoreanNumberSpelling.unit)"
        + "|(?<=\\s)[조억만천백십](?=[0-9,조억만천백십\\s]{0,40}원)"
    private static let tokenPattern = TextPattern(
        "(\(KoreanNumberSpelling.number))(?=(\\s*[%A-Za-z㎏㎞㎡])?)|(\(unitPattern))|(\\s+)|."
    )

    private static func tokenise(_ text: String) -> [Token] {
        let source = NSString(string: text)
        return tokenPattern.matches(in: text).map { match -> Token in
            if let digits = match.groups[0] {
                let decimals = digits.split(separator: ".").dropFirst().first.map(String.init) ?? ""
                return .number(
                    KoreanNumberSpelling.value(of: digits), decimals: decimals, measure: match.groups[1] ?? ""
                )
            }
            if let unit = match.groups[2] {
                return smallUnits[unit].map(Token.smallUnit) ?? .bigUnit(bigUnits[unit] ?? 1)
            }
            return match.groups[3] == nil ? .other(source.substring(with: match.range)) : .space
        }
    }

    private static func skipSpaces(in tokens: [Token], from start: Int) -> Int {
        var index = start
        while index < tokens.count, case .space = tokens[index] { index += 1 }
        return index
    }

    // MARK: - Reading

    private struct Reading {
        let value: Double
        let isCertain: Bool
        /// Index of the first token that does not belong to it.
        let end: Int
    }

    private static func readAmount(in tokens: [Token], from start: Int) -> Reading? {
        guard start < tokens.count, case .number = tokens[start],
              var part = readPart(in: tokens, from: start, isFirst: true) else { return nil }
        var total = 0.0
        var lastUnit = Double.infinity
        var isCertain = part.isCertain
        var end = part.end

        while true {
            guard let unit = bigUnit(in: tokens, after: end),
                  unit.value < lastUnit, part.value * unit.value < lastUnit else {
                total += part.value
                // After 억 people often leave out the 만 that belongs to the last number.
                if lastUnit.isFinite, lastUnit >= hundredMillion { isCertain = false }
                break
            }
            total += part.value * unit.value
            lastUnit = unit.value
            end = unit.end

            guard let next = readPart(in: tokens, from: end, isFirst: false),
                  fits(next, below: lastUnit, in: tokens) else { break }
            part = next
            end = next.end
            isCertain = isCertain && next.isCertain
        }
        return Reading(value: total, isCertain: isCertain, end: end)
    }

    /// One part of an amount without its big unit: "2,000", "3천5백" or "3천500".
    private static func readPart(in tokens: [Token], from start: Int, isFirst: Bool) -> Reading? {
        var value = 0.0
        var lastUnit = Double.infinity
        var isCertain = true
        var end = start

        scan: while true {
            let index = skipSpaces(in: tokens, from: end)
            guard index < tokens.count else { break }
            switch tokens[index] {
            case .number(let number, let decimals, let measure):
                guard number < lastUnit else { break scan }
                // "12.500원" is usually a misread "12,500원", but "3.125%" and "1.234kg" are fine.
                let isSure = decimals.count < 3 || !measure.isEmpty
                let next = skipSpaces(in: tokens, from: index + 1)
                guard next < tokens.count, case .smallUnit(let unit) = tokens[next] else {
                    value += number
                    isCertain = isCertain && isSure
                    end = index + 1
                    break scan
                }
                guard unit < lastUnit else { break scan }
                value += number * unit
                isCertain = isCertain && isSure
                lastUnit = unit
                end = next + 1
            case .smallUnit(let unit):
                // "2만천" is 2만 1천, but an amount never starts with a bare unit.
                guard !isFirst || end > start, unit < lastUnit else { break scan }
                value += unit
                lastUnit = unit
                end = index + 1
            default:
                break scan
            }
        }
        return end > start ? Reading(value: value, isCertain: isCertain, end: end) : nil
    }

    private static func fits(_ part: Reading, below limit: Double, in tokens: [Token]) -> Bool {
        guard let unit = bigUnit(in: tokens, after: part.end) else { return part.value < limit }
        return unit.value < limit && part.value * unit.value < limit
    }

    private static func bigUnit(in tokens: [Token], after end: Int) -> (value: Double, end: Int)? {
        let index = skipSpaces(in: tokens, from: end)
        guard index < tokens.count, case .bigUnit(let value) = tokens[index] else { return nil }
        return (value, index + 1)
    }

    /// "12월" is a month and "15시" an hour, but "3시간" (3 hours) is a plain number.
    private static func kind(
        of reading: Reading, startingAt start: Int, after previous: Kind?, in tokens: [Token]
    ) -> Kind {
        guard reading.end == start + 1,
              case .number(_, let decimals, let measure) = tokens[start] else { return .plain }
        if measure.contains("%") { return .percent }
        if measure.isEmpty, decimals.count <= 2, let day = Int(decimals), (1...31).contains(day),
           (1..<13).contains(reading.value) {
            return .numberOrDate(day: day)
        }
        guard reading.end < tokens.count, case .other(let word) = tokens[reading.end] else { return .plain }

        switch word {
        case "년" where reading.value < 100 || (1900...2100).contains(reading.value): return .year
        case "월" where (1...12).contains(reading.value): return .month
        case "일" where previous == .month: return .day
        case "분" where previous == .hour: return .minute
        case "시" where reading.value <= 24:
            if reading.end + 1 < tokens.count, case .other("간") = tokens[reading.end + 1] { return .plain }
            return .hour
        default: return .plain
        }
    }
}
