import Foundation

/// Rewrites Japanese and Chinese numbers in the Korean notation, which KoreanNumberParser reads:
/// 1億2,000万円 and 1亿2,000万元 both become 1억2,000만원.
enum NumberNotation {
    static func korean(_ text: String, in language: SourceLanguage) -> String {
        guard language != .korean else { return text }
        let steps = language == .japanese ? japaneseSteps : chineseSteps
        let units = letters(in: language)
        let start = western(text, in: language)
        return String(steps.reduce(start) { result, step in step(result) }.map { units[$0] ?? $0 })
    }

    /// "令和8年" is 2026年, "3割引" 30%引, "万分之5" 0.05% and "1.2w+" 1.2万+. The translator gets
    /// this text too, because "Reiwa 8" says nothing to most readers.
    static func western(_ text: String, in language: SourceLanguage) -> String {
        switch language {
        case .korean: text
        case .japanese: shares(years(text))
        case .simplifiedChinese, .traditionalChinese: tenths(rates(chatTenThousands(text)))
        }
    }

    // MARK: - Letters

    private static let units: [Character: Character] = [
        "億": "억", "亿": "억", "万": "만", "萬": "만", "千": "천", "百": "백", "十": "십",
        "年": "년", "月": "월", "日": "일", "時": "시", "时": "시", "分": "분",
        // "数万円" is some ten thousands. A Korean word in front keeps the parser away from it.
        "数": "수", "數": "수", "何": "몇", "几": "몇", "幾": "몇",
    ]
    private static let japaneseUnits: [Character: Character] = ["兆": "조", "円": "원", "圓": "원", "間": "간"]
    private static let chineseUnits: [Character: Character] = [
        "元": "원", "圆": "원", "圓": "원", "点": "시", "點": "시", "号": "일", "號": "일",
    ]

    private static func letters(in language: SourceLanguage) -> [Character: Character] {
        switch language {
        case .korean: [:]
        case .japanese: units.merging(japaneseUnits) { _, own in own }
        case .simplifiedChinese: units.merging(chineseUnits) { _, own in own }
        // Taiwan counts 兆 like Japan. In China it is a megabit.
        case .traditionalChinese: units.merging(chineseUnits) { _, own in own }.merging(["兆": "조"]) { _, own in own }
        }
    }

    // MARK: - Steps

    private static let japaneseSteps = [looseTenThousands, writtenAmounts, halfHours]
    private static let chineseSteps = [
        discounts, metricUnits, ranges, zeros, trillions, monthsAndDays,
        looseTenThousands, writtenAmounts, halfHours,
    ]

    private static let number = KoreanNumberSpelling.number
    private static let dash = "(\\s*[~∼〜–-]\\s*)"
    static let digits = "一二三四五六七八九"
    private static let digitValues = Dictionary(uniqueKeysWithValues: zip(digits, stride(from: 1.0, to: 10, by: 1)))

    /// "1,234.5", "五", "八五" (85) or "二十五"
    private static func value(of number: String) -> Double {
        guard let first = number.first, !first.isASCII else { return KoreanNumberSpelling.value(of: number) }
        guard number.contains("十") else { return number.reduce(0) { $0 * 10 + (digitValues[$1] ?? 0) } }
        let ones = number.last.flatMap { digitValues[$0] } ?? 0
        return (digitValues[first] ?? 1) * 10 + ones
    }

    private static func percent(_ value: Double) -> String {
        value.formatted(
            .number.precision(.fractionLength(0...4)).grouping(.never).locale(Locale(identifier: "en_US"))
        ) + "%"
    }

    /// For patterns with a number and perhaps a dash and a second number.
    private static func percentages(_ match: TextPattern.Match, _ convert: (Double) -> Double) -> String {
        let parts = match.groups.map { $0 ?? "" }
        let first = percent(convert(value(of: parts[0])))
        return first + (parts[2].isEmpty ? "" : parts[1] + percent(convert(value(of: parts[2]))))
    }

    private static func years(_ text: String) -> String {
        eraPattern.replacing(in: text) { match in
            let first = eras[match.groups[0] ?? ""] ?? 0
            // The first year of an era is called 元年.
            return "\(first + (Int(match.groups[1] ?? "") ?? 1) - 1)年"
        }
    }
    private static let eras = ["令和": 2019, "平成": 1989, "昭和": 1926]
    private static let eraPattern = TextPattern("(令和|平成|昭和)\\s?([0-9]{1,2}|元)\\s?年")

    /// "2〜3割" is 20% to 30%. 統一割引 is one discount for all, not 10%.
    private static func shares(_ text: String) -> String {
        sharePattern.replacing(in: text) { percentages($0) { $0 * 10 } }
    }
    private static let sharePattern = TextPattern(
        "(\(number)|(?<!統)[\(digits)])(?:\(dash)(\(number)|[\(digits)]))?割"
    )

    /// People write "已售1.2w+" for 1.2万+.
    private static func chatTenThousands(_ text: String) -> String {
        chatPattern.replacing(in: text) { _ in "万" }
    }
    private static let chatPattern = TextPattern("(?<=[0-9])\\s?[wW](?=\\+)")

    /// "万分之5" is 0.05% and "3‰" 0.3%.
    private static func rates(_ text: String) -> String {
        let fractions = fractionPattern.replacing(in: text) { match in
            let base = fractionBases[match.groups[0] ?? ""] ?? 1
            return percent(value(of: match.groups[1] ?? "") * 100 / base)
        }
        return permillePattern.replacing(in: fractions) { percent(value(of: $0.groups[0] ?? "") / 10) }
    }
    private static let fractionBases: [String: Double] = ["十": 10, "百": 100, "千": 1_000, "万": 10_000, "萬": 10_000]
    private static let fractionPattern = TextPattern(
        "(?<![\(digits)两兩0-9])([十百千万萬])分之(\(number)|[\(digits)]?十[\(digits)]?|[\(digits)])"
    )
    private static let permillePattern = TextPattern("(\(number))\\s?‰")

    /// "9成新" is a used article in 90% condition and "首付3成" a down payment of 30%. In other words
    /// 成 means something else: 2成人 are two adults.
    private static func tenths(_ text: String) -> String {
        tenthsPattern.replacing(in: text) { percentages($0) { $0 * 10 } }
    }
    private static let tenth = "([1-9](?:\\.[0-9])?|[二三四五六七八九])"
    private static let tenthsPattern = TextPattern(
        "(?<![0-9.,])\(tenth)(?:\(dash)\(tenth))?成"
            + "(?=$|[\\s,.;:!?()/、。]|新|以上|以下|以内|左右|起|首付|的)"
    )

    /// "8.5折", "85折" and "八五折" cost 85%, so they are 15% off.
    private static func discounts(_ text: String) -> String {
        discountPattern.replacing(in: text) { percentages($0) { 100 - ($0 < 10 ? $0 * 10 : $0) } }
    }
    private static let price = "([0-9]{1,2}(?:\\.[0-9]{1,2})?|[\(digits)]{1,2})"
    private static let discountPattern = TextPattern(
        "(?<![0-9.,\(digits)])\(price)(?:\(dash)\(price))?折(?![叠疊扣伞傘算合])"
    )

    /// "5千米" is 5 km and "3千克" 3 kg.
    private static func metricUnits(_ text: String) -> String {
        metricPattern.replacing(in: text) { _ in "k" }
    }
    private static let metricPattern = TextPattern("(?<=[0-9])千(?=[米克瓦卡])")

    /// "3到5万元"
    private static func ranges(_ text: String) -> String {
        rangePattern.replacing(in: text) { _ in "~" }
    }
    private static let rangePattern = TextPattern("(?<=[0-9万萬亿億千百元])\\s?[至到—―]\\s?(?=[0-9])")

    /// "1万零500"
    private static func zeros(_ text: String) -> String {
        zeroPattern.replacing(in: text) { _ in "" }
    }
    private static let zeroPattern = TextPattern("(?<=[万萬億亿千百])[零〇](?=[0-9\(digits)两兩])")

    private static func trillions(_ text: String) -> String {
        trillionPattern.replacing(in: text) { _ in "조" }
    }
    private static let trillionPattern = TextPattern("万亿|萬億")

    /// "12-28 15:30" in a list of orders.
    private static func monthsAndDays(_ text: String) -> String {
        monthDayPattern.replacing(in: text) { "\($0.groups[0] ?? "")月 \($0.groups[1] ?? "")日" }
    }
    private static let monthDayPattern = TextPattern(
        "(?<![0-9-])(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])(?=$|[\\s,)])"
    )

    /// "10多万" is 100,000 and some more, like 10万多.
    private static func looseTenThousands(_ text: String) -> String {
        loosePattern.replacing(in: text) { ($0.groups[1] ?? "") + ($0.groups[0] ?? "") }
    }
    private static let loosePattern = TextPattern("(?<=[0-9])([多余餘几幾数數])([万萬億亿千百])")

    /// "一万五千円". Only money: elsewhere 一 and 十 are parts of words.
    private static func writtenAmounts(_ text: String) -> String {
        writtenPattern.replacing(in: text) { String($0.text.map { digitNames[$0] ?? $0 }) }
    }
    private static let digitNames = Dictionary(uniqueKeysWithValues: zip(digits + "两兩", "일이삼사오육칠팔구이이"))
    private static let writtenPattern = TextPattern(
        "[\(digits)两兩]*[十百千万萬億亿][\(digits)两兩十百千万萬億亿]*(?=\\s?[円元圆圓])"
    )

    /// "3時半" is 3:30.
    private static func halfHours(_ text: String) -> String {
        halfHourPattern.replacing(in: text) { ($0.groups[0] ?? "") + "30分" }
    }
    private static let halfHourPattern = TextPattern("(?<=[0-9])([時时点點])半")
}
