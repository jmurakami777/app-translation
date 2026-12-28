import XCTest
@testable import KoLens

final class KoreanNumberParserTests: XCTestCase {
    func testReadsNumbersInSentences() {
        let cases: [(text: String, values: [Double])] = [
            ("3천억원 대출", [300_000_000_000]), ("1조5천억", [1_500_000_000_000]), ("2십억", [2_000_000_000]),
            ("3만5천원", [35_000]), ("2만 천원", [21_000]), ("3천5백만원", [35_000_000]), ("1,500백만원", [1_500_000_000]),
            ("2만 3만원대", [20_000, 30_000]), ("1만 50,000", [10_000, 50_000]), ("010-1234-5678", [10, 1234, 5678]),
            ("최대 만원 할인", [10_000]), ("이백만원", [2_000_000]), ("십이만원", [120_000]), ("천오백원", [1_500]),
            ("1억 이천만원", [120_000_000]), ("1억 천만 원", [110_000_000]), ("3 만 원", [30_000]),
        ]
        for item in cases {
            XCTAssertEqual(KoreanNumberParser.amounts(in: item.text).map(\.value), item.values, item.text)
        }
    }

    /// Everyday words that start with 조, 만, 천 or 백 are not units.
    func testLeavesOrdinaryWordsAlone() {
        let cases: [(text: String, values: [Double])] = [
            ("치킨 8조각", [8]), ("제3조 제2항", [3, 2]), ("12/31 만료", [12, 31]), ("12.31만기", [12.31]),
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
        XCTAssertEqual(kinds("12월 28일"), [.month, .plain])
        XCTAssertEqual(kinds("2026.12.28까지"), [.plain, .month, .plain])
        XCTAssertEqual(kinds("12.28(월) 도착"), [.month, .plain])
        XCTAssertEqual(kinds("12/28 (월)"), [.month, .plain])
        XCTAssertEqual(kinds("15시 30분"), [.hour, .plain])
        XCTAssertEqual(kinds("3시간 이내"), [.plain])
        XCTAssertEqual(kinds("3개월"), [.plain])
    }

    func testMarksDoubtfulAmounts() {
        for text in ["매매 12억 5,000", "전세 1억5천", "12.500원"] {
            XCTAssertEqual(KoreanNumberParser.amounts(in: text).map(\.isCertain), [false], text)
        }
        XCTAssertEqual(KoreanNumberParser.amounts(in: "연 3.125%").map(\.isCertain), [true])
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

    func testVeryLongTextsDoNotHang() {
        let start = Date()
        for text in ["8", "1,", "3천", "만", "만 ", "1 ", "1 만 ", "제1조", "12.28("] {
            _ = KoreanNumberParser.amounts(in: String(repeating: text, count: 5_000) + "원")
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
            XCTAssertNil(FixedTranslation.lookup(text), text)
        }
    }
}

final class NumberGuardTests: XCTestCase {
    func testAcceptsCorrectTranslations() {
        let pairs = [
            ("3만원 할인", "30,000 won off"), ("1억 2,000만원", "120 million won"),
            ("1조5천억원 규모", "Worth 1.5 trillion won"), ("최대 만원 할인", "Up to 10,000 won off"),
            ("12월 28일 도착", "Arrives December 28"), ("2026.12.28", "December 28, 2026"),
            ("2026.12.28까지", "Until 2026.12.28"), ("오후 15시 30분", "3:30 PM"), ("낮 12시", "Noon"),
            ("1개 남음", "Only one left"), ("1인당 5,000원", "5,000 won per person"),
            ("12.28(월) 도착", "Arrives December 28 (Mon)"), ("12.28(월) 도착", "Arriving 12.28 (Mon)"),
            ("연 3.125%", "3.125% per year"), ("제3조", "Article 3"), ("치킨 8조각", "8 pieces of chicken"),
            ("비밀번호 변경", "Change password"), ("회원 전용", "Members only"),
        ]
        for (korean, english) in pairs {
            XCTAssertFalse(NumberGuard.isSuspicious(korean: korean, english: english), "\(korean) - \(english)")
        }
    }

    func testFlagsWrongOrDoubtfulNumbers() {
        let pairs = [
            ("3만원 할인", "3 won off"), ("1억 2,000만원", "12 million won"), ("수수료 500원", "Fee"),
            ("3천억원 대출", "3,000 won loan"), ("최대 만원 할인", "Up to 1,000 won off"),
            ("300원", "3 hundred million won"), ("매매 12억 5,000", "Sale 1,200,005,000"),
            ("12.28(월) 도착", "Arrives December 29 (Tue)"), ("12.500원", "12.500 won"),
            ("3시간 이내", "Within 5 hours"), ("1일 이내", "Within 7 days"), ("12월 28일", "November 28"),
        ]
        for (korean, english) in pairs {
            XCTAssertTrue(NumberGuard.isSuspicious(korean: korean, english: english), "\(korean) - \(english)")
        }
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
