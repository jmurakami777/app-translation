/// Numbers that can be read in several ways. Nothing can be checked there, so they always get
/// the orange frame.
extension NumberNotation {
    static func isClear(_ text: String, in language: SourceLanguage) -> Bool {
        let text = western(text, in: language)
        return unclearPatterns(in: language).allSatisfy { $0.matches(in: text).isEmpty }
    }

    private static func unclearPatterns(in language: SourceLanguage) -> [TextPattern] {
        switch language {
        case .korean: [lostDigit]
        case .japanese: [lostDigit, mixedDigits, shortJapanese]
        case .simplifiedChinese, .traditionalChinese:
            [lostDigit, mixedDigits, shortChinese, rate, chatUnit, unknownShare, writtenNumber]
        }
    }

    /// ",234円" has lost its first digit.
    private static let lostDigit = TextPattern("(?:^|[\\s¥￥$₩])[,.][0-9]{3}(?![0-9])")
    /// "3万五千円"
    private static let mixedDigits = TextPattern("[0-9][万萬億亿千百][\(digits)]")
    /// "1万2" is short for 12,000, but looks like 10,002.
    private static let shortJapanese = TextPattern("[万萬千百][0-9](?![0-9,.千百十円])")
    private static let shortChinese = TextPattern("[万萬千百][0-9](?![0-9,.千百十折])")
    /// "佣金万2.5" is a fee of 2.5 in ten thousand, but "满千8折" a discount from 1,000 on.
    private static let rate = TextPattern(
        "(?<![0-9\(digits)两兩十百千万萬億亿])[千万萬][0-9](?![0-9.]*折)"
    )
    /// "1.2w人付款" means 12,000 people, "20w快充" a 20 watt charger.
    private static let chatUnit = TextPattern("[0-9]w(?![A-Za-z+])")
    /// "3成" is 30%, unless 成 belongs to one of these words: 2成人 (adults), 3成团 (group deal).
    private static let unknownShare = TextPattern(
        "[0-9二三四五六七八九]成(?![员員功本为為交立长長人年分份熟就品团團都绩績果套不])"
    )
    /// "两万积分" is 20,000 points. Amounts of money are read; 一百货 is part of a shop name.
    private static let writtenNumber = TextPattern(
        "(?:[\(digits)两兩][百千万萬亿億](?![货貨度])|[二三四五六七八九]十)"
            + "(?![\(digits)两兩零〇十百千万萬億亿]*\\s?[元圆圓])"
    )
}
