import XCTest
@testable import KoLens

final class KoreanNumberParserTests: XCTestCase {
    func testReadsNumbersInSentences() {
        let cases: [(text: String, values: [Double])] = [
            ("3천억원 대출", [300_000_000_000]), ("1조5천억", [1_500_000_000_000]), ("2십억", [2_000_000_000]),
            ("3만5천원", [35_000]), ("2만 천원", [21_000]), ("3천5백만원", [35_000_000]), ("1,500백만원", [1_500_000_000]),
            ("2만 3만원대", [20_000, 30_000]), ("1만 50,000", [10_000, 50_000]), ("010-1234-5678", [10, 1234, 5678]),
            ("최대 만원 할인", [10_000]), ("이백만원", [2_000_000]), ("십이만원", [120_000]), ("천오백원", [1_500]),
            ("3~5만원", [30_000, 50_000]), ("1~1.5억", [100_000_000, 150_000_000]), ("3 ~ 5천만원", [30_000_000, 50_000_000]),
            ("500~1만원", [500, 10_000]), ("1,000~2,000원", [1_000, 2_000]), ("3~5 만원", [30_000, 50_000]),
            ("1억 이천만원", [120_000_000]), ("1억 천만 원", [110_000_000]), ("3 만 원", [30_000]),
        ]
        for item in cases {
            XCTAssertEqual(KoreanNumberParser.amounts(in: item.text).map(\.value), item.values, item.text)
        }
    }

    /// Everyday words that start with 조, 만, 천 or 백 are not units.
    func testLeavesOrdinaryWordsAlone() {
        let cases: [(text: String, values: [Double])] = [
            ("치킨 7~8조각", [7, 8]), ("이천 원룸", []), ("제3조 제2항", [3, 2]), ("12/31 만료", [12, 31]), ("12.31만기", [12.31]),
            ("5 만점", [5]), ("2 조식 포함", [2]), ("5 조회", [5]), ("2 만두 3,000원", [2, 3_000]),
            ("3 백화점", [3]), ("만 19세 이상", [19]), ("회원 지원", []), ("병원 직원", []),
        ]
        for item in cases {
            XCTAssertEqual(KoreanNumberParser.amounts(in: item.text).map(\.value), item.values, item.text)
        }
    }

    func testKnowsMonthsAndHours() {
        func kinds(_ text: String) -> [KoreanNumberParser.Kind] {
            KoreanNumberParser.amounts(in: text).map(\.kind)
        }
        XCTAssertEqual(kinds("12월 28일"), [.month, .day])
        XCTAssertEqual(kinds("2026.12.28까지"), [.year, .month, .day])
        XCTAssertEqual(kinds("26.12.28"), [.year, .month, .day])
        XCTAssertEqual(kinds("2026.12 청구서"), [.year, .month])
        XCTAssertEqual(kinds("12/28 (월)"), [.month, .day])
        XCTAssertEqual(kinds("09:00 ~ 15:30"), [.hour, .minute, .hour, .minute])
        XCTAssertEqual(kinds("15시 30분"), [.hour, .minute])
        XCTAssertEqual(kinds("3시간 이내"), [.plain])
        XCTAssertEqual(kinds("3개월"), [.plain])
        XCTAssertEqual(kinds("9~10시"), [.hour, .hour])
        XCTAssertEqual(kinds("11~1월"), [.month, .month])
        XCTAssertEqual(kinds("28일, 30분, 3.5 %"), [.plain, .plain, .percent])
        XCTAssertEqual(kinds("12.30까지"), [.numberOrDate(day: 30)])
        XCTAssertEqual(kinds("12.3 오픈"), [.numberOrDate(day: 3)])
        XCTAssertEqual(kinds("12.40"), [.plain])
        XCTAssertEqual(kinds("1.5억"), [.plain])
    }

    func testMarksDoubtfulAmounts() {
        for text in ["매매 12억 5,000", "전세 1억5천", "12.500원"] {
            XCTAssertEqual(KoreanNumberParser.amounts(in: text).map(\.isCertain), [false], text)
        }
        XCTAssertEqual(KoreanNumberParser.amounts(in: "연 3.125%, 1.234kg").map(\.isCertain), [true, true])
    }

    /// Amounts written in every way Korean apps use, read back and compared.
    func testRandomAmountsAreReadBackExactly() {
        var random = SeededRandom(state: 2026)
        var mistakes: [String] = []
        var doubtfulCount = 0
        for _ in 0..<20_000 {
            let sample = AmountSample(using: &random)
            let expected = sample.isDoubtful ? nil : Double(sample.value)
            let result = KoreanNumberParser.wonValue(of: sample.text + "원")
            if result != expected {
                mistakes.append("\(sample.text): \(String(describing: result)), expected \(sample.value)")
            }
            if sample.isDoubtful { doubtfulCount += 1 }
        }
        XCTAssertTrue(mistakes.isEmpty, "\(mistakes.count) mistakes: \(mistakes.prefix(10))")
        XCTAssertGreaterThan(doubtfulCount, 1_000)
    }

    /// Up to 8,000 characters; a whole phone screen has a few hundred. GitHub's Intel Macs are slow.
    func testVeryLongTextsDoNotHang() {
        let start = Date()
        for text in ["8", "1,", "3천", "만", "만 ", "1 ", "1 만 ", "제1조", "12:", "1~", "1/", "million "] {
            let long = String(repeating: text, count: 1_000) + "원"
            _ = NumberGuard.isSuspicious(korean: long, english: long)
            _ = FixedTranslation.lookup(long)
        }
        XCTAssertLessThan(Date().timeIntervalSince(start), 5)
    }
}

final class FixedTranslationTests: XCTestCase {
    func testConvertsPlainAmountsExactly() {
        let cases = [
            "1,234,500원": "1,234,500 won", "1억 2,000만원": "120,000,000 won", "1억2,000만 원": "120,000,000 won",
            "3만5천원": "35,000 won", "3 만원": "30,000 won", "-12,000원": "-12,000 won", "− 3만원": "-30,000 won",
            "0원": "0 won", "3천억원": "300,000,000,000 won", "5백억원": "50,000,000,000 won",
            "1조5천억원": "1,500,000,000,000 won", "2십억원": "2,000,000,000 won", "5십원": "50 won",
            "2만 천원": "21,000 won", "1억 천만 원": "110,000,000 won",
            "1억 2,345만 6,789원": "123,456,789 won", "1.5억원": "150,000,000 won", "1.1억원": "110,000,000 won",
            "1,385.50원": "1,385.5 won",
        ]
        for (korean, english) in cases {
            XCTAssertEqual(FixedTranslation.lookup(korean), english, korean)
        }
    }

    func testRefusesDoubtfulAmountsAndSentences() {
        let texts = [
            "1억5천원", "12억 5,000원", "3 5,000원", "12.500원", "12.000원", "1,234,50원", "1만 50,000원",
            "1,000원 2,000원", "2만 3만원", "5백2천원", "3만", "3만원권", "최대 3만원 할인", "회원", "사원", "만원", "2호선", "원", "",
        ]
        for text in texts {
            XCTAssertNil(FixedTranslation.wonAmount(text), text)
        }
    }

    func testSingleLettersDependOnTheScreen() {
        XCTAssertEqual(
            FixedTranslation.lookup(all: ["일", "월", "화", "수", "확인", "12월"]), ["Sun", "Mon", "Tue", "Wed", "OK", nil]
        )
        XCTAssertEqual(FixedTranslation.lookup(all: ["년", "월", "일", "수"]), ["year", "month", "day", nil])
        XCTAssertEqual(FixedTranslation.lookup(all: ["시", "분"]), ["hour", "min"])
    }

    /// The number stands in its own box, so the unit has to say what it does.
    func testLooseUnitsKeepTheirMeaning() {
        let units = ["원": "won", "천원": "×1,000 won", "만원": "×10,000 won", "억원": "×100,000,000 won"]
        for (korean, english) in units {
            XCTAssertEqual(FixedTranslation.lookup(korean), english)
            XCTAssertFalse(NumberGuard.isSuspicious(korean: korean, english: english), korean)
        }
    }
}

/// Texts from Korean bank, shopping, delivery and travel apps with likely translations.
final class NumberGuardTests: XCTestCase {
    func testAcceptsCorrectTranslations() {
        let pairs: [(korean: String, english: String)] = [
            ("1일 1회 이체한도 500만원", "Daily transfer limit 5 million won"),
            ("1회 이체한도 1천만원", "Limit per transfer: 10 million won"),
            ("1년 만기 정기예금", "1-year fixed deposit"),
            ("30만원 이상 결제 시 1만원 할인", "10,000 won off payments of 300,000 won or more"),
            ("2~3개월 무이자 할부", "2-3 months interest-free installments"),
            ("이자율 연 3.50% (세전)", "3.50% interest per year (before tax)"),
            ("제1금융권", "First-tier banks"),
            ("4차 산업혁명", "Fourth Industrial Revolution"),
            ("2배 적립", "Double points"),
            ("리뷰 1.2만+", "12,000+ reviews"),
            ("내일(화) 12/29 도착 보장", "Guaranteed arrival tomorrow (Tue), December 29"),
            ("내일(화) 12/29 도착 보장", "Tomorrow (Tue) 12/29 arrival guaranteed"),
            ("12.31까지 사용 가능", "Valid until December 31"),
            ("12.31까지 사용 가능", "Available until 12.31"),
            ("2026.12 청구서", "December 2026 bill"),
            ("2026.12 청구서", "2026.12 bill"),
            ("26.12.28 결제", "Paid on December 28, 2026"),
            ("26.12.28 결제", "Payment 26.12.28"),
            ("영업시간 09:00 ~ 18:00", "Opening hours 9 AM to 6 PM"),
            ("영업시간 09:00 ~ 18:00", "Business hours 09:00 - 18:00"),
            ("오후 3:30", "3:30 PM"),
            ("15:30 출발", "Departs at 3:30 PM"),
            ("00:00 이후", "After midnight"),
            ("24시간 상담", "24-hour support"),
            ("시가총액 426조 8,512억", "Market cap 426.8512 trillion"),
            ("환율 1달러 = 1,385.50원", "Exchange rate 1 dollar = 1,385.50 won"),
            ("전세 5억", "Jeonse 500 million"),
            ("백만원 이상", "One million won or more"),
            ("백만원 이상", "A million won or more"),
            ("2십만원 지원", "Two hundred thousand won in support"),
            ("1만 5천 포인트", "15,000 points"),
            ("101동 1203호", "Building 101, Unit 1203"),
            ("2번 출구", "Exit 2"),
            ("3층", "3rd floor"),
            ("코로나19", "COVID-19"),
            ("4대보험", "Four major insurances"),
            ("1인 1메뉴", "One menu item per person"),
            ("100명 중 1명", "1 in 100 people"),
            ("5만원권 3매", "3 50,000-won notes"),
            ("12월 28일 (월) 오후 2시", "Monday, December 28, 2 PM"),
            ("D-7", "D-7"),
            ("잔여 1석", "1 seat left"),
            ("3333-01-1234567 계좌", "Account 3333-01-1234567"),
            ("고객센터 1588-1234", "Customer service 1588-1234"),
            ("인증번호 482913", "Verification code 482913"),
            ("3억 대출", "300 million won loan"),
            ("수수료 1,000원", "Fee: a thousand won"),
            ("1년 무료 이용권", "Free pass for a year"),
            ("1월 결제", "January payment"),
            ("3~5만원", "30,000-50,000 won"),
            ("2~3만원대", "20,000 to 30,000 won range"),
            ("1~2억", "100 million to 200 million won"),
            ("500~1만원", "500 to 10,000 won"),
            ("11:00 오픈", "Opens at 11 a.m."),
            ("20:00 마감", "Closes at 8 PM"),
            ("12.31까지", "Until December 31"),
            ("12/31까지", "Until December 31"),
            ("12/31까지", "Until 12.31"),
            ("12.28 도착 예정", "Arriving December 28"),
            ("12.3 오픈", "Opens December 3"),
            ("12.28(월) 도착", "Arrives 12.28 (Mon)"),
            ("12.28(월) 도착", "Arrives December 28 (Mon)"),
            ("26.12.28 입금", "Deposited December 28, 2026"),
            ("26년 12월", "December 2026"),
            ("1만+ 구매", "10K+ purchased"),
            ("(단위: 백만원)", "(Unit: million won)"),
            ("1.234kg", "1.234 kg"),
            ("3.5 버전", "Version 3.5"),
            ("2026년 1월 5일", "January 5, 2026"),
            ("7~8조각", "7 to 8 pieces"),
            ("5만원 이상 구매 시 5천원 할인", "5,000 won off purchases of 50,000 won or more"),
            ("비밀번호 변경", "Change password"),
            ("회원 전용", "Members only"),
            ("제3조", "Article 3"),
            ("치킨 8조각", "8 pieces of chicken"),
            ("연 3.125%", "3.125% per year"),
            ("1조5천억원 규모", "Worth 1.5 trillion won"),
            ("최대 만원 할인", "Up to 10,000 won off"),
            ("낮 12시", "Noon"),
            ("1개 남음", "Only one left"),
            ("3월 금리 3.5%", "March interest rate 3.5%"),
            ("5월 혜택", "May benefits"),
            ("5.1 오픈", "Opens May 1"),
            ("12.28~12.31", "December 28-31"),
            ("10만원", "A hundred thousand won"),
            ("1억원 이상", "A hundred million won or more"),
            ("3~5 만원", "30,000 to 50,000 won"),
            ("10:00 출발", "Departs at 10 a.m."),
            ("12:00 ~ 13:00", "Noon to 1 p.m."),
            ("21~22시", "9 to 10 PM"),
            ("2~3월", "February to March"),
            ("11~1월", "November to January"),
            ("4K 화질", "4K quality"),
            ("2K 모니터", "2K monitor"),
            ("5G 요금제", "5G plan"),
            ("이체 수수료 0원", "0 won transfer fee"),
            ("3시간 30분", "3 hours 30 minutes"),
            ("2026년 12월", "December 2026"),
            ("2026년 12월", "2026.12"),
            ("10년 만기", "Matures in 10 years"),
            ("월 3만원", "30,000 won a month"),
            ("12.30까지", "Until December 30"),
            ("12.30까지", "Until 12/30"),
            ("12.05 출고", "Ships December 5"),
            ("12.28~12.31", "12/28-12/31"),
            ("12월 1일 결제", "December 1 payment"),
            ("12월 1일 결제", "Payment on the first of December"),
            ("1월 1일 휴무", "Closed January 1"),
            ("매월 1일", "On the first of every month"),
            ("1개월 무료", "Free for a month"),
            ("1년 무료", "Free for a year"),
            ("100% 환급", "Full refund"),
            ("100% 당첨", "Everyone wins"),
            ("평점 4.5", "Rating 4.5"),
            ("버전 1.2.3", "Version 1.2.3"),
        ]
        for (korean, english) in pairs {
            XCTAssertFalse(NumberGuard.isSuspicious(korean: korean, english: english), "\(korean) - \(english)")
        }
    }

    func testFlagsWrongOrDoubtfulNumbers() {
        let pairs: [(korean: String, english: String)] = [
            ("20만원 지원", "Twenty thousand won in support"),
            ("인증번호 482913", "Verification code 482931"),
            ("500만원 이체", "Transfer 500,000 won"),
            ("5,000만원 한도", "Limit 5 million won"),
            ("3억 대출", "30 million won loan"),
            ("1만원 할인", "1,000 won off"),
            ("1명 5만원", "5,000 won for one person"),
            ("연 12.5% 이자", "125% interest a year"),
            ("15시 마감", "Closes at 5 PM"),
            ("12월 3일", "November 3"),
            ("2개월", "3 months"),
            ("1시 예약", "Reservation"),
            ("3~5만원", "3 to 50,000 won"),
            ("1~2억", "100 to 200 million won"),
            ("수수료 5%", "Fee 0.5%"),
            ("연 3%", "1.3% a year"),
            ("12.28 도착 예정", "Arriving December 29"),
            ("12.500원", "12.500 won"),
            ("5만원 이상 구매 시 5천원 할인", "5,000 won off purchases of 5,000 won or more"),
            ("3만원 할인", "3 won off"),
            ("3천억원 대출", "3,000 won loan"),
            ("최대 만원 할인", "Up to 1,000 won off"),
            ("300원", "3 hundred million won"),
            ("매매 12억 5,000", "Sale 1,200,005,000"),
            ("수수료 500원", "Fee"),
            ("1일 이내", "Within 7 days"),
            ("12월 28일", "November 28"),
            ("3월 수수료 5%", "0.5% fee in March"),
            ("12월 할인 5%", "December discount 0.5%"),
            ("3월 금리 3.5%", "March interest rate 5%"),
            ("최대 5.1% 적립", "You may earn up to 1%"),
            ("최대 5.1배 적립", "You may earn up to 1 times"),
            ("5.1%", "May 10"),
            ("1.5% 금리", "January 5% rate"),
            ("5월 혜택", "You may benefit"),
            ("1천원", "A hundred thousand won"),
            ("100원", "a hundred thousand won"),
            ("3~5 만원", "3 to 50,000 won"),
            ("1~2 억", "1 to 200 million won"),
            ("10:00 출발", "Departs at 10:30"),
            ("금리 1%", "Interest rate"),
            ("이체 수수료 0원", "Transfer fee"),
            ("12.30까지", "Until December 3"),
            ("12.30까지", "Until 12/3"),
            ("12.3 오픈", "Opens December 30"),
            ("12.3 오픈", "Opens November 3"),
            ("12.05 출고", "Ships December 50"),
            ("1월 결제", "February payment"),
            ("1월 결제", "Payment"),
            ("12월 1일 결제", "December payment"),
            ("100% 환급", "10% refund"),
            ("평점 4.5", "Rating 45"),
        ]
        for (korean, english) in pairs {
            XCTAssertTrue(NumberGuard.isSuspicious(korean: korean, english: english), "\(korean) - \(english)")
        }
    }
}

final class TextCleanerTests: XCTestCase {
    func testPlainDigitsAndComposedSyllables() {
        XCTAssertEqual(TextCleaner.clean(" １２，０００원（필수）"), "12,000원(필수)")
        XCTAssertEqual(TextCleaner.clean("확인".decomposedStringWithCanonicalMapping).unicodeScalars.count, 2)
    }
}

// MARK: - Random amounts

private struct SeededRandom: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return state ^ (state >> 33)
    }
}

/// A random amount and one of the ways to write it: "1,234,500", "1억 2,345만" or "1억2천3백만".
private struct AmountSample {
    let text: String
    let value: Int
    /// "12억 5,000" may mean 5,000 or 5,000만, so the reader has to refuse it.
    let isDoubtful: Bool

    private static let units = [("조", 1_000_000_000_000), ("억", 100_000_000), ("만", 10_000), ("", 1)]

    init(using random: inout SeededRandom) {
        var parts: [(count: Int, name: String, size: Int)] = []
        while parts.isEmpty {
            for (name, size) in Self.units {
                let count = Self.count(using: &random) % (name == "조" ? 1_000 : 10_000)
                if count > 0 { parts.append((count, name, size)) }
            }
        }
        let total = parts.map { $0.count * $0.size }.reduce(0, +)
        let style = Int.random(in: 0..<3, using: &random)
        let separator = Bool.random(using: &random) ? " " : ""

        var pieces: [String] = []
        for (index, part) in parts.enumerated() {
            let count = style == 1
                ? Self.grouped(part.count)
                : Self.spelled(part.count, isFirst: index == 0, using: &random)
            pieces.append(count + part.name)
        }
        value = total
        text = style == 0 ? Self.grouped(total) : pieces.joined(separator: separator)
        isDoubtful = style != 0 && parts.count > 1
            && parts[parts.count - 1].size == 1 && parts[parts.count - 2].size >= 100_000_000
    }

    /// Often round and often zero, like real prices.
    private static func count(using random: inout SeededRandom) -> Int {
        switch Int.random(in: 0..<20, using: &random) {
        case 0..<7: 0
        case 7..<12: Int.random(in: 1..<10, using: &random) * [1, 10, 100, 1_000].randomElement(using: &random)!
        default: Int.random(in: 1..<10_000, using: &random)
        }
    }

    private static func grouped(_ number: Int) -> String {
        number.formatted(.number.locale(Locale(identifier: "en_US")))
    }

    private static func spelled(_ number: Int, isFirst: Bool, using random: inout SeededRandom) -> String {
        var rest = number
        var result = ""
        for (name, size) in [("천", 1_000), ("백", 100), ("십", 10)] {
            let digit = rest / size
            rest %= size
            guard digit > 0 else { continue }
            let mayDropOne = digit == 1 && (!isFirst || !result.isEmpty) && Bool.random(using: &random)
            result += (mayDropOne ? "" : String(digit)) + name
        }
        return rest > 0 ? result + String(rest) : result
    }
}
