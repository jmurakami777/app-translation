import XCTest
@testable import KoLens

final class SourceLanguageTests: XCTestCase {
    func testCountsLettersByScript() {
        XCTAssertEqual(LetterCount("KB국민 はい、ソニー 銀行々 12円"), LetterCount(hangul: 2, kana: 4, han: 4))
    }

    func testKnowsWhichTextsNeedATranslation() {
        XCTAssertTrue(SourceLanguage.korean.isWritten(in: "KB국민"))
        XCTAssertTrue(SourceLanguage.japanese.isWritten(in: "ログイン"))
        XCTAssertTrue(SourceLanguage.simplifiedChinese.isWritten(in: "5元"))
        XCTAssertFalse(SourceLanguage.korean.isWritten(in: "漢字"))
        for language in SourceLanguage.allCases {
            XCTAssertFalse(language.isWritten(in: "12:30 LTE 100% ー"))
        }
    }
}

final class ForeignGlossaryTests: XCTestCase {
    func testEveryLanguageHasItsOwnLabels() {
        let labels: [(text: String, language: SourceLanguage, english: String)] = [
            ("ログイン", .japanese, "Log in"), ("もっと見る >", .japanese, "See more"), ("次", .japanese, "Next"),
            ("登录", .simplifiedChinese, "Log in"), ("登入", .traditionalChinese, "Log in"),
            ("取消", .simplifiedChinese, "Cancel"), ("取消", .traditionalChinese, "Cancel"),
            ("次", .traditionalChinese, "times"), ("确定。", .simplifiedChinese, "OK"),
            ("万人", .japanese, "×10,000 people"), ("亿", .simplifiedChinese, "×100,000,000"),
            ("萬+", .traditionalChinese, "×10,000+"), ("만", .korean, "×10,000"),
        ]
        for label in labels {
            XCTAssertEqual(Glossary.lookup(label.text, in: label.language), label.english, label.text)
        }
        XCTAssertNil(Glossary.lookup("登录", in: .traditionalChinese))
        XCTAssertNil(Glossary.lookup("확인", in: .japanese))
    }

    func testIconsBesideALabelAreIgnored() {
        let labels: [(text: String, language: SourceLanguage, english: String?)] = [
            ("/編集", .japanese, "Edit"), ("く戻る", .japanese, "Back"), ("・ 設定 >", .japanese, "Settings"),
            ("+ 추가", .korean, "Add"), ("Q 검색", .korean, "Search"), ("홈 ①", .korean, "Home"),
            ("(선택)", .korean, "(Optional)"), ("○登录", .simplifiedChinese, "Log in"),
            ("串同意", .simplifiedChinese, nil), ("8 대출", .korean, nil), ("①", .korean, nil), ("+", .korean, nil),
        ]
        for label in labels {
            XCTAssertEqual(Glossary.lookup(label.text, in: label.language), label.english, label.text)
        }
        XCTAssertEqual(FixedTranslation.amount("4,000,000원 >", in: .korean), "4,000,000 won")
        XCTAssertEqual(FixedTranslation.amount("3万円 〉", in: .japanese), "30,000 yen")
    }

    /// The label tables are dictionaries, and a key that stands in one twice stops the app.
    func testAllTablesLoad() {
        XCTAssertGreaterThan(Glossary.japanese.count, 350)
        XCTAssertGreaterThan(Glossary.simplifiedChinese.count, 350)
        XCTAssertGreaterThan(Glossary.traditionalChinese.count, 350)
    }
}

final class CalendarLettersTests: XCTestCase {
    func testLettersAboveACalendarAreWeekdays() {
        XCTAssertEqual(
            FixedTranslation.lookup(all: ["日", "月", "火", "水", "確認", "12月"], in: .japanese),
            ["Sun", "Mon", "Tue", "Wed", "Confirm", nil]
        )
        XCTAssertEqual(
            FixedTranslation.lookup(all: ["日", "二", "四", "五", "六"], in: .simplifiedChinese),
            ["Sun", "Tue", "Thu", "Fri", "Sat"]
        )
        // Vision overlooked 日 and 一.
        XCTAssertEqual(
            FixedTranslation.lookup(all: ["二", "三", "四", "五", "六"], in: .traditionalChinese),
            ["Tue", "Wed", "Thu", "Fri", "Sat"]
        )
    }

    func testOtherSingleLettersAreNot() {
        XCTAssertEqual(
            FixedTranslation.lookup(all: ["年", "月", "日", "時", "分"], in: .japanese),
            ["year", "month", "day", "hour", "min"]
        )
        XCTAssertEqual(
            FixedTranslation.lookup(all: ["一", "二", "三", "四", "五"], in: .traditionalChinese),
            [nil, nil, nil, nil, nil], "A numbered list"
        )
        XCTAssertEqual(FixedTranslation.lookup(all: ["日", "三", "口"], in: .simplifiedChinese), ["day", nil, nil])
        XCTAssertEqual(FixedTranslation.lookup(all: ["姓", "名"], in: .japanese), ["Last name", "First name"])
        XCTAssertEqual(FixedTranslation.lookup(all: ["人数", "名"], in: .japanese)[1], nil, "2 名 is two people")
    }
}

final class ForeignLineGrouperTests: XCTestCase {
    private func texts(_ lines: [(String, CGRect)], in language: SourceLanguage) -> [String] {
        LineGrouper.group(lines.map { TextLine(text: $0.0, frame: $0.1) }, in: language).map(\.text)
    }

    func testJoinsAParagraphWithoutSpaces() {
        let frames = [CGRect(x: 60, y: 100, width: 900, height: 40), CGRect(x: 60, y: 155, width: 500, height: 40)]
        let japanese = Array(zip(["安全のため、パスワードを3か月ごとに", "変更してください"], frames))
        XCTAssertEqual(texts(japanese, in: .japanese), ["安全のため、パスワードを3か月ごとに変更してください"])
        let chinese = Array(zip(["为了您的账户安全，请每3个月修改一次密码", "不要告诉任何人"], frames))
        XCTAssertEqual(texts(chinese, in: .simplifiedChinese), ["为了您的账户安全，请每3个月修改一次密码不要告诉任何人"])
        let brand = Array(zip(["本周使用信用卡付款可享优惠 Apple", "Pay 也可以使用"], frames))
        XCTAssertEqual(texts(brand, in: .simplifiedChinese), ["本周使用信用卡付款可享优惠 Apple Pay 也可以使用"])
    }

    func testOneDoubtfulLineMakesTheParagraphDoubtful() {
        let lines = [("安全のため、パスワードを3か月ごとに", false), ("変更してください", true), ("送金", false)]
        let blocks = LineGrouper.group(
            lines.enumerated().map { index, line in
                let y = CGFloat(index) * 50 + (index == 2 ? 300 : 0)
                let frame = CGRect(x: 60, y: y, width: CGFloat(line.0.count) * 40, height: 40)
                return TextLine(text: line.0, frame: frame, certainty: line.1 ? .doubtful : .certain)
            },
            in: .japanese
        )
        XCTAssertEqual(blocks.map(\.text), ["安全のため、パスワードを3か月ごとに変更してください", "送金"])
        XCTAssertEqual(blocks.map(\.isDoubtful), [true, false])
    }

    func testKeepsMenuItemsApart() {
        let labels = ["お知らせ", "お問い合わせ", "利用規約"]
        let lines = labels.enumerated().map { ($1, CGRect(x: 60, y: 100 + 60 * $0, width: 240, height: 40)) }
        XCTAssertEqual(texts(lines, in: .japanese), labels)
    }
}

final class TextCleanerTests: XCTestCase {
    func testPlainDigitsAndComposedSyllables() {
        XCTAssertEqual(TextCleaner.clean(" １２，０００원（필수）"), "12,000원(필수)")
        XCTAssertEqual(TextCleaner.clean("확인".decomposedStringWithCanonicalMapping).unicodeScalars.count, 2)
    }

    func testNarrowJapaneseLetters() {
        XCTAssertEqual(TextCleaner.clean("ﾔﾏﾀﾞ ﾀﾛｳ"), "ヤマダ タロウ")
        XCTAssertEqual(TextCleaner.clean("ﾎﾟｲﾝﾄ １，２３４円"), "ポイント 1,234円")
    }
}
