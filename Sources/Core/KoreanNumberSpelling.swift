import Foundation

/// Brings the many ways to write dates, times, ranges and amounts into one form, so that
/// KoreanNumberParser only has to know "12월 28일", "15시 30분" and "3만~5만원".
enum KoreanNumberSpelling {
    /// "1,234.5"
    static let number = "[0-9]+(?:,[0-9]{3}(?![0-9]))*(?:\\.[0-9]+)?"
    /// A unit directly behind a number. 8조각 is 8 pieces, 만료 and 만기 mean "expires".
    static let unit = "(?:조(?!각)|만(?![료기])|[억천백십])"

    static func normalise(_ text: String) -> String {
        let steps = [articles, dates, monthsOfAYear, slashDates, ranges, times, amountsInLetters]
        return steps.reduce(text) { result, step in step(result) }
    }

    /// "제3조" is article 3 of some terms, not 3 trillion.
    private static func articles(_ text: String) -> String {
        articlePattern.replacing(in: text) { ($0.groups[0] ?? "") + " " }
    }
    private static let articlePattern = TextPattern("(?<=제)(\\s?[0-9]+)\\s?조")

    private static func dates(_ text: String) -> String {
        TextPattern.date.replacing(in: text) { match in
            let parts = match.groups.map { $0 ?? "" }
            return "\(parts[0])년 \(parts[1])월 \(parts[2])일"
        }
    }

    /// "2026.12" is a month here, not a decimal number.
    private static func monthsOfAYear(_ text: String) -> String {
        yearMonthPattern.replacing(in: text) { "\($0.groups[0] ?? "")년 \($0.groups[1] ?? "")월" }
    }
    private static let yearMonthPattern = TextPattern(
        "(?<![0-9.,/])(20[0-9]{2})[./-]([0-9]{1,2})(?![0-9.,/%-])"
    )

    private static func slashDates(_ text: String) -> String {
        slashDatePattern.replacing(in: text) { "\($0.groups[0] ?? "")월 \($0.groups[1] ?? "")일" }
    }
    private static let slashDatePattern = TextPattern("(?<![0-9.,/])([0-9]{1,2})/([0-9]{1,2})(?![0-9/])")

    /// "3~5만원" means 3만 to 5만, but "500~1만원" starts at 500.
    private static func ranges(_ text: String) -> String {
        rangePattern.replacing(in: text) { match in
            let parts = match.groups.map { $0 ?? "" }
            let isShared = value(of: parts[0]) <= value(of: parts[2])
            return parts[0] + (isShared ? parts[3] : "") + parts[1]
        }
    }
    private static let rangePattern = TextPattern(
        "(?<![0-9.,])(\(number))(\\s*[~∼〜–-]\\s*)(?=(\(number))(\(unit)+))"
    )

    /// "09:00" and "15:30". Nobody translates the empty minutes, so they are left out.
    private static func times(_ text: String) -> String {
        timePattern.replacing(in: text) { match in
            let minutes = match.groups[1] ?? ""
            return "\(match.groups[0] ?? "")시" + (minutes == "00" ? "" : " \(minutes)분")
        }
    }
    private static let timePattern = TextPattern("(?<![0-9:])([0-9]{1,2}):([0-9]{2})(?![0-9])")

    /// "만원", "이백만원". It must stand alone, or "회원" (member) and "이천 원룸" (a studio
    /// flat in Icheon) would count too.
    private static func amountsInLetters(_ text: String) -> String {
        letterPattern.replacing(in: text) { match in
            let digits = String((match.groups[0] ?? "").map { digitNames[$0] ?? $0 })
            return digits.first?.isNumber == true ? digits : "1" + digits
        }
    }
    private static let letterPattern = TextPattern(
        "(?<![0-9가-힣])(?<![0-9]\\s)([일이삼사오육칠팔구]*[십백천만억][일이삼사오육칠팔구십백천만억조]*)"
            + "(?=원|\\s+원(?![가-힣]))"
    )
    private static let digitNames = Dictionary(uniqueKeysWithValues: zip("일이삼사오육칠팔구", "123456789"))

    static func value(of number: String) -> Double {
        Double(number.replacingOccurrences(of: ",", with: "")) ?? 0
    }
}
