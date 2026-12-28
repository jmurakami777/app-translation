import UIKit
import XCTest
@testable import KoLens

/// Real text recognition on drawn Japanese and Chinese screens. Only the translator is replaced,
/// because Apple's translator does not run in the simulator.
final class ForeignScreenTests: XCTestCase {
    func testJapaneseScreen() async throws { try await check(.japanese) }
    func testSimplifiedChineseScreen() async throws { try await check(.simplifiedChinese) }
    func testTraditionalChineseScreen() async throws { try await check(.traditionalChinese) }

    private func check(_ sample: SampleScreen) async throws {
        let image = try sample.image()
        let answers = Dictionary(uniqueKeysWithValues: sample.sentences.map { (Self.compact($0), $1) })
        let start = Date()
        let screen = try await ScreenTranslator(recognizer: VisionTextRecognizer.patient, translator: StubTranslator {
            answers[Self.compact($0)] ?? "[untranslated]"
        }).translate(image)
        let seconds = Date().timeIntervalSince(start)

        let name = sample.language.rawValue
        let report = screen.blocks.map { "\($0.source.text) => \($0.translation)\($0.needsCheck ? " (!)" : "")" }
        try PreviewFolder.save(UIImage(cgImage: image), as: "6-\(name).png")
        try PreviewFolder.save(screen.translated, as: "7-\(name)-english.png")
        try PreviewFolder.save((["seconds: \(seconds)"] + report).joined(separator: "\n"), as: "8-\(name)-texts.txt")

        XCTAssertEqual(screen.language, sample.language)
        for item in try sample.placedItems() {
            let block = screen.blocks.first { $0.source.frame.contains(item.pointInFirstLetter) }
            check(block, item.expectation, "\(item.text.string) in \(report)")
        }

        let weekdayCount = Set(screen.blocks.map(\.translation)).intersection(SampleScreen.weekdays).count
        XCTAssertGreaterThanOrEqual(weekdayCount, sample.language == .japanese ? 6 : 4, "\(report)")

        // Single letters may stay: Vision did not see them in the first place.
        let result = try XCTUnwrap(screen.translated.cgImage)
        let leftovers = try await VisionTextRecognizer.patient.lines(in: result, language: sample.language)
            .map(\.text).filter { $0.count > 1 && sample.language.isWritten(in: $0) }
        XCTAssertTrue(leftovers.isEmpty, "Left in the picture: \(leftovers)")
    }

    private func check(_ block: TranslatedBlock?, _ expectation: SampleScreen.Expectation, _ message: String) {
        switch expectation {
        case .text(let english):
            XCTAssertEqual(block?.translation, english, message)
            XCTAssertEqual(block?.needsCheck, false, message)
        case .amount(let english):
            // Vision may misread a digit, but a wrong amount must never look like a safe one.
            XCTAssertTrue(block?.translation == english || block?.needsCheck == true, message)
        case .wrongNumber:
            XCTAssertEqual(block?.needsCheck, true, message)
        case .weekday(let english):
            // Vision often misses 一, which looks like a dash. Most of the others must be there.
            if let block { XCTAssertEqual(block.translation, english, message) }
        case .korean:
            // Vision reads it as nonsense, which must never look like a good translation.
            if let block { XCTAssertTrue(block.needsCheck, message) }
        }
    }

    private static func compact(_ text: String) -> String {
        TextCleaner.clean(text).filter { !$0.isWhitespace }
    }
}

/// An invented payment app. All languages have the same layout.
struct SampleScreen {
    enum Expectation {
        case text(String)
        case amount(String)
        case wrongNumber
        case weekday(String)
        case korean
    }

    struct PlacedItem {
        let text: NSAttributedString
        let frame: CGRect
        let expectation: Expectation

        var pointInFirstLetter: CGPoint { CGPoint(x: frame.minX + frame.height * 0.3, y: frame.midY) }
    }

    let language: SourceLanguage
    let regularFont: String
    let boldFont: String
    /// What the replaced translator answers.
    let sentences: [String: String]
    /// In the order of `places`.
    let items: [(text: String, expectation: Expectation)]
    let week: String
    let tabs: [(text: String, english: String)]

    static let weekdays = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
    private static let blue = UIColor(red: 0.1, green: 0.25, blue: 0.75, alpha: 1)
    private static let yellow = UIColor(red: 1, green: 0.95, blue: 0.8, alpha: 1)
    private static let places: [(x: CGFloat, y: CGFloat, size: CGFloat, color: UIColor)] = [
        (100, 120, 46, .white), (100, 200, 84, .white), (100, 520, 46, .darkGray), (760, 520, 46, .black),
        (100, 640, 46, .darkGray), (940, 640, 46, .systemBlue), (100, 820, 42, .brown), (100, 880, 42, .brown),
        (100, 1030, 42, .black), (100, 1120, 42, .black), (290, 375, 46, .black), (760, 375, 46, .black),
    ]

    func placedItems() throws -> [PlacedItem] {
        let korean = try placed("무료 배송", x: 760, y: 1120, size: 42, color: .black, .korean)
        let texts = try zip(items, Self.places).map { item, place in
            try placed(item.text, x: place.x, y: place.y, size: place.size, color: place.color, item.expectation)
        }
        let weekdays = try zip(week, Self.weekdays).enumerated().map { index, day in
            try placed(
                String(day.0), x: 130 + 146 * CGFloat(index), y: 1250, size: 40, color: .darkGray, .weekday(day.1)
            )
        }
        let bar = try tabs.enumerated().map { index, tab in
            try placed(tab.text, x: 60 + 280 * CGFloat(index), y: 1390, size: 38, color: .darkGray, .text(tab.english))
        }
        return texts + weekdays + bar + [korean]
    }

    private func placed(
        _ text: String, x: CGFloat, y: CGFloat, size: CGFloat, color: UIColor, _ expectation: Expectation
    ) throws -> PlacedItem {
        let name = size >= 46 ? boldFont : regularFont
        let font = try XCTUnwrap(UIFont(name: name, size: size), "\(name) is missing")
        let string = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: color])
        let frame = CGRect(origin: CGPoint(x: x, y: y), size: string.size())
        return PlacedItem(text: string, frame: frame, expectation: expectation)
    }

    func image() throws -> CGImage {
        let items = try placedItems()
        let size = CGSize(width: 1170, height: 1500)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let picture = UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor(white: 0.95, alpha: 1).setFill()
            context.fill(CGRect(origin: .zero, size: size))
            card(CGRect(x: 45, y: 60, width: 1080, height: 400), Self.blue)
            card(CGRect(x: 90, y: 350, width: 480, height: 90), .white)
            card(CGRect(x: 600, y: 350, width: 480, height: 90), .white)
            card(CGRect(x: 45, y: 490, width: 1080, height: 250), .white)
            card(CGRect(x: 45, y: 780, width: 1080, height: 190), Self.yellow)
            card(CGRect(x: 45, y: 1000, width: 1080, height: 330), .white)
            items.forEach { $0.text.draw(at: $0.frame.origin) }
        }
        return try XCTUnwrap(picture.cgImage)
    }

    private func card(_ rect: CGRect, _ color: UIColor) {
        color.setFill()
        UIBezierPath(roundedRect: rect, cornerRadius: 30).fill()
    }
}

extension SampleScreen {
    private static let advice = "For your safety, please change your password every 3 months"
    private static let arrival = "Arrives on Monday, December 28 at 3:30 PM"

    static let japanese = SampleScreen(
        language: .japanese, regularFont: "HiraginoSans-W3", boldFont: "HiraginoSans-W6",
        sentences: [
            "今月のご利用金額": "Spent this month", "最大30%引クーポン": "Coupon: up to 30% off",
            "安全のため、パスワードを3か月ごとに変更してください": advice,
            "12月28日(月) 午後3時30分にお届け予定": arrival, "3,000円以上で送料無料": "Free delivery from 300 yen",
        ],
        items: [
            ("口座残高", .text("Account balance")), ("1億2,000万円", .amount("120,000,000 yen")),
            ("今月のご利用金額", .text("Spent this month")), ("1,234,500円", .amount("1,234,500 yen")),
            ("最大3割引クーポン", .text("Coupon: up to 30% off")), ("受け取る", .text("Get")),
            ("安全のため、パスワードを3か月ごとに", .text(advice)), ("変更してください", .text(advice)),
            ("12月28日(月) 午後3時30分にお届け予定", .text(arrival)), ("3,000円以上で送料無料", .wrongNumber),
            ("送金", .text("Send money")), ("取引履歴", .text("Transactions")),
        ],
        week: "日月火水木金土",
        tabs: [("ホーム", "Home"), ("お知らせ", "Notices"), ("支払い", "Payment"), ("マイページ", "My page")]
    )

    static let simplifiedChinese = SampleScreen(
        language: .simplifiedChinese, regularFont: "PingFangSC-Regular", boldFont: "PingFangSC-Semibold",
        sentences: [
            "本月信用卡账单": "Card bill this month", "限时8.5折优惠券": "Limited coupon: 15% off",
            "为了您的账户安全，请每3个月修改一次密码，不要告诉任何人": advice,
            "预计12月28日(周一)下午3点30分送达": arrival, "满300元减40元": "40 yuan off from 30 yuan",
        ],
        items: [
            ("账户余额", .text("Account balance")), ("1亿2,000万元", .amount("120,000,000 yuan")),
            ("本月信用卡账单", .text("Card bill this month")), ("12,345.60元", .amount("12,345.6 yuan")),
            ("限时8.5折优惠券", .text("Limited coupon: 15% off")), ("领取", .text("Get")),
            ("为了您的账户安全，请每3个月修改一次密码，", .text(advice)), ("不要告诉任何人", .text(advice)),
            ("预计12月28日(周一)下午3点30分送达", .text(arrival)), ("满300元减40元", .wrongNumber),
            ("转账", .text("Transfer")), ("交易记录", .text("Transactions")),
        ],
        week: "日一二三四五六",
        tabs: [("首页", "Home"), ("消息", "Messages"), ("购物车", "Cart"), ("我的", "My page")]
    )

    static let traditionalChinese = SampleScreen(
        language: .traditionalChinese, regularFont: "PingFangTC-Regular", boldFont: "PingFangTC-Semibold",
        sentences: [
            "本月信用卡帳單": "Card bill this month", "限時8折優惠券": "Limited coupon: 20% off",
            "為了您的帳戶安全，請每3個月變更一次密碼，不要告訴任何人": advice,
            "預計12月28日(週一)下午3點30分送達": arrival, "滿300元折40元": "40 dollars off from 30 dollars",
        ],
        items: [
            ("帳戶餘額", .text("Account balance")), ("1億2,000萬元", .amount("120,000,000 NT$/HK$")),
            ("本月信用卡帳單", .text("Card bill this month")), ("12,345元", .amount("12,345 NT$/HK$")),
            ("限時8折優惠券", .text("Limited coupon: 20% off")), ("領取", .text("Get")),
            ("為了您的帳戶安全，請每3個月變更一次密碼，", .text(advice)), ("不要告訴任何人", .text(advice)),
            ("預計12月28日(週一)下午3點30分送達", .text(arrival)), ("滿300元折40元", .wrongNumber),
            ("轉帳", .text("Transfer")), ("交易紀錄", .text("Transactions")),
        ],
        week: "日一二三四五六",
        tabs: [("訊息", "Messages"), ("購物車", "Cart"), ("探索", "Discover"), ("我的", "My page")]
    )
}
