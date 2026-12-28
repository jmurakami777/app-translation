import Foundation

/// Reads Korean amounts such as "1억 2,000만", "3천5백만" or "2만천".
///
/// An amount is a row of parts with falling units: 조, 억, 만, none. Each part is a number
/// or a row of numbers with falling units: 천, 백, 십.
enum KoreanNumberParser {
    enum Kind: Sendable {
        case plain
        case month
        case hour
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
        let tokens = tokenise(prepare(text))
        var result: [Amount] = []
        var index = 0
        while index < tokens.count {
            guard let reading = readAmount(in: tokens, from: index) else {
                index += 1
                continue
            }
            result.append(Amount(
                value: reading.value, isCertain: reading.isCertain,
                kind: kind(of: reading, startingAt: index, in: tokens)
            ))
            index = reading.end
        }
        return result
    }

    /// The value of a text that is one certain amount in won and nothing else: "1억 2,000만원".
    static func wonValue(of text: String) -> Double? {
        let tokens = tokenise(text)
        guard let reading = readAmount(in: tokens, from: 0), reading.isCertain else { return nil }
        let last = skipSpaces(in: tokens, from: reading.end)
        guard last == tokens.count - 1, case .other("원") = tokens[last] else { return nil }
        return reading.value
    }

    // MARK: - Tokens

    private enum Token {
        case number(Double, isCertain: Bool)
        case smallUnit(Double)
        case bigUnit(Double)
        case space
        case other(String)
    }

    private static let smallUnits: [String: Double] = ["천": 1e3, "백": 1e2, "십": 1e1]
    private static let bigUnits: [String: Double] = ["조": 1e12, "억": 1e8, "만": 1e4]
    private static let hundredMillion = 1e8

    /// A unit stands directly behind a number or another unit. After a space it only counts when
    /// the row ends in 원. Otherwise "8조각" (8 pieces), "12/31 만료" (expires 12/31) and
    /// "5 조회" (search) would become amounts.
    private static let unitPattern =
        "(?<=[0-9조억만천백십])(?:조(?!각)|만(?![료기])|[억천백십])"
        + "|(?<=\\s)[조억만천백십](?=[0-9,조억만천백십\\s]{0,40}원)"
    private static let tokenPattern = TextPattern(
        "([0-9]+(?:,[0-9]{3}(?![0-9]))*(?:\\.[0-9]+)?)(?=(\\s*[%％])?)|(\(unitPattern))|(\\s+)|."
    )

    private static func tokenise(_ text: String) -> [Token] {
        let source = NSString(string: text)
        return tokenPattern.matches(in: text).map { match -> Token in
            if let digits = match.groups[0] {
                let plain = digits.replacingOccurrences(of: ",", with: "")
                let decimals = plain.split(separator: ".").dropFirst().first?.count ?? 0
                let isPercentage = match.groups[1] != nil
                return .number(Double(plain) ?? 0, isCertain: decimals < 3 || isPercentage)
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

    // MARK: - Spelling

    /// "제3조" is article 3 of some terms, not 3 trillion.
    private static let articlePattern = TextPattern("(?<=제)(\\s?[0-9]+)\\s?조")
    /// "12.28(월)": the weekday shows that this is a date and not a decimal number.
    private static let shortDatePattern = TextPattern(
        "(?<![0-9.,/])([0-9]{1,2})[./]\\s?([0-9]{1,2})\\.?(?=\\s?\\([월화수목금토일]\\))"
    )
    /// "만원", "이백만원": an amount in letters. It must stand alone, or "회원" would count too.
    private static let spelledPattern = TextPattern(
        "(?<![0-9가-힣])(?<![0-9]\\s)([일이삼사오육칠팔구]*[십백천만억][일이삼사오육칠팔구십백천만억조]*)(?=\\s*원)"
    )
    private static let digitNames = Dictionary(uniqueKeysWithValues: zip("일이삼사오육칠팔구", "123456789"))

    private static func prepare(_ text: String) -> String {
        let withArticles = articlePattern.replacing(in: text) { ($0.groups[0] ?? "") + " " }
        let withDates = TextPattern.date.replacing(in: withArticles) { match in
            let parts = match.groups.map { $0 ?? "" }
            return "\(parts[0])년 \(parts[1])월 \(parts[2])일"
        }
        let withShortDates = shortDatePattern.replacing(in: withDates) { match in
            "\(match.groups[0] ?? "")월 \(match.groups[1] ?? "")일"
        }
        return spelledPattern.replacing(in: withShortDates) { match in
            let digits = String((match.groups[0] ?? "").map { digitNames[$0] ?? $0 })
            return digits.first?.isNumber == true ? digits : "1" + digits
        }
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
            case .number(let number, let isSure):
                guard number < lastUnit else { break scan }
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

    /// "12월" is a month and "15시" an hour, but "3시간" is a plain number of hours.
    private static func kind(of reading: Reading, startingAt start: Int, in tokens: [Token]) -> Kind {
        guard reading.end == start + 1, reading.end < tokens.count,
              case .other(let word) = tokens[reading.end] else { return .plain }
        if word == "월", (1...12).contains(reading.value) { return .month }
        guard word == "시", reading.value <= 24 else { return .plain }
        if reading.end + 1 < tokens.count, case .other("간") = tokens[reading.end + 1] { return .plain }
        return .hour
    }
}
