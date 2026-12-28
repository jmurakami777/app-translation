import Foundation

/// The amounts of a text as they stand there, each with its sign, currency and unit. Two looks at the
/// same line must see the same ones: "1,234만원" without its 만 is 10,000 times smaller.
struct SeenAmounts: Equatable {
    /// Only between two digits a space has a meaning: "10 5,000원" is not "105,000원".
    private static let looseSpace = TextPattern("(?<![0-9\\s])\\s+|\\s++(?![0-9])")
    private static let units = "십백천만억조十百千万萬亿億兆"
    private static let writtenDigits = "一二三四五六七八九两兩"
    /// 여, 余 and 多 stand between the units and mean "and more": "3천여만원". "백만원", "二十元" and "八折"
    /// have no digit at all.
    private static let amount = TextPattern(
        "[-−–—+▲▼△▽]?[¥₩$€]?[0-9]+(?:[.,:/][0-9]+)*(?:%|[A-Za-z]+|[\(units)여余餘多数數]*\\p{L}?\\+?)"
            + "|[\(writtenDigits)\(units)]+[원円元圓圆折割]"
    )
    private static let dashes: Set<Character> = ["−", "–", "—"]

    private let texts: [String]

    var isEmpty: Bool { texts.isEmpty }

    init(in text: String) {
        let compact = Self.looseSpace.replacing(in: text) { _ in "" }
        texts = Self.amount.matches(in: compact).map { match in
            String(match.text.map { Self.dashes.contains($0) ? "-" : $0 })
        }
    }
}
