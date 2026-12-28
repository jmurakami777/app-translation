import XCTest
@testable import KoLens

/// Pictures with five strokes in place of each letter: 18 pixels wide, with 2 pixels of room.
final class SecondLookTests: XCTestCase {
    private struct Box {
        let columns: Range<Int>
        let rows: Range<Int>
        let shade: UInt8
    }

    private func grid(_ boxes: [Box]) -> PixelGrid {
        let width = 400
        let height = 60
        var bytes = [UInt8](repeating: 255, count: width * height * 4)
        for box in boxes {
            for y in box.rows {
                for x in box.columns {
                    for channel in 0..<3 { bytes[(y * width + x) * 4 + channel] = box.shade }
                }
            }
        }
        return PixelGrid(width: width, height: height, bytes: bytes)
    }

    private func word(_ letterCount: Int, at x: Int) -> [Box] {
        (0..<letterCount).flatMap { index in
            let start = x + index * 20 + 1
            return stride(from: 20, to: 40, by: 4).map { y in
                Box(columns: start..<start + 18, rows: y..<y + 2, shade: 0)
            }
        }
    }

    private func punctuation(at x: Int) -> Box { Box(columns: x..<x + 6, rows: 22..<38, shade: 0) }

    private func line(_ text: String, _ columns: Range<Int>, _ certainty: Certainty = .certain) -> TextLine {
        TextLine(
            text: text, frame: CGRect(x: columns.lowerBound, y: 20, width: columns.count, height: 20),
            certainty: certainty
        )
    }

    /// `answers` is what Vision reads in each cut-out: nil for an icon, "?" at the end when it is unsure
    /// and "??" when the text is doubtful.
    private func lookAgain(
        at line: TextLine, _ boxes: [Box], _ answers: [String?] = [], in language: SourceLanguage = .korean,
        file: StaticString = #filePath, row: UInt = #line
    ) -> [TextLine] {
        let look = SecondLook(at: line, in: grid(boxes), language: language)
        XCTAssertEqual(look.cutOuts.count, answers.count, "cut-outs", file: file, line: row)
        guard look.cutOuts.count == answers.count else { return [] }
        return look.lines(from: answers.map { answer in
            answer.map { text in
                let certainty: Certainty = text.hasSuffix("??") ? .doubtful : text.hasSuffix("?") ? .unsure : .certain
                return TextLine(text: text.filter { $0 != "?" }, frame: .zero, certainty: certainty)
            }
        })
    }

    // MARK: - What is read again

    func testTabsBecomeSeparateLines() {
        let boxes = word(1, at: 20) + word(2, at: 80) + word(2, at: 160)
        let tabs = line("홈 혜택 전체", 18..<202)
        XCTAssertEqual(lookAgain(at: tabs, boxes, ["홈", "혜택", "전체"]), [
            TextLine(text: "홈", frame: CGRect(x: 21, y: 20, width: 19, height: 20)),
            TextLine(text: "혜택", frame: CGRect(x: 81, y: 20, width: 39, height: 20)),
            TextLine(text: "전체", frame: CGRect(x: 161, y: 20, width: 39, height: 20)),
        ])
        XCTAssertEqual(
            SecondLook(at: tabs, in: grid(boxes), language: .korean).cutOuts[1],
            CGRect(x: 74, y: 17, width: 53, height: 26)
        )
    }

    func testClearTextIsReadOnce() {
        let sentence = line("내일 새벽에 도착", 20..<172)
        XCTAssertEqual(lookAgain(at: sentence, word(2, at: 20) + word(3, at: 66) + word(2, at: 132)), [sentence])
        // The flat stroke of 一 is no gap.
        let stroke = Box(columns: 41..<59, rows: 29..<31, shade: 0)
        let first = line("第一回", 20..<80)
        XCTAssertEqual(lookAgain(at: first, word(1, at: 20) + [stroke] + word(1, at: 60), in: .japanese), [first])
    }

    func testTextInAnotherLanguageIsReadOnce() {
        let status = line("9:41 LTE", 20..<160, .doubtful)
        XCTAssertEqual(lookAgain(at: status, word(2, at: 20) + word(3, at: 100)), [status])
    }

    func testUnclearTextIsReadAgain() {
        for certainty in [Certainty.doubtful, .unsure] {
            let result = lookAgain(
                at: line("申込方活", 20..<100, certainty), word(4, at: 20), ["申込方法"], in: .japanese
            )
            XCTAssertEqual(result.map(\.text), ["申込方法"])
            XCTAssertEqual(result.map(\.certainty), [.certain])
        }
    }

    /// Two halves of a switch. The edge between them is neither a letter nor the end of the gap.
    func testEdgeOfAButtonBelongsToTheGap() {
        let button = Box(columns: 70..<140, rows: 5..<55, shade: 200)
        let boxes = [button] + word(2, at: 20) + word(2, at: 80)
        XCTAssertEqual(lookAgain(at: line("시세 평가", 20..<120), boxes, ["시세", "평가"]).map(\.text), ["시세", "평가"])
    }

    func testVerticalTextIsLeftAlone() {
        // The second one is a day of a calendar with 休 (closed) below it.
        for text in ["쿠폰함", "8休"] {
            let vertical = TextLine(text: text, frame: CGRect(x: 20, y: 0, width: 20, height: 50))
            let result = lookAgain(at: vertical, word(1, at: 20), in: text == "8休" ? .japanese : .korean)
            XCTAssertEqual(result.map(\.text), [""])
        }
        let month = line("1월", 20..<42)
        XCTAssertEqual(lookAgain(at: month, word(1, at: 20)), [month])
    }

    func testLineOutsideThePicture() {
        let outside = line("홈 혜택", 500..<600)
        XCTAssertEqual(lookAgain(at: outside, []), [outside])
    }

    // MARK: - Letters that stand alone

    func testWeekdaysAreCutLetterByLetter() {
        let row = (0..<7).flatMap { word(1, at: 20 + 50 * $0) }
        let korean = lookAgain(at: line("일 월화수 목 금 토", 18..<342), row)
        XCTAssertEqual(korean.map(\.text), ["일", "월", "화", "수", "목", "금", "토"])
        XCTAssertEqual(korean[1].frame, CGRect(x: 71, y: 20, width: 19, height: 20))
        let japanese = lookAgain(at: line("日月火水木金土", 18..<342), row, in: .japanese)
        XCTAssertEqual(japanese.map(\.text), ["日", "月", "火", "水", "木", "金", "土"])
        let date = lookAgain(at: line("년 월 일", 18..<142), Array(row.prefix(15)))
        XCTAssertEqual(date.map(\.text), ["년", "월", "일"])
    }

    /// Vision takes 一 for a dash and overlooks 二.
    func testMissingWeekdaysAreFilledIn() {
        let row = (0..<7).flatMap { word(1, at: 20 + 50 * $0) }
        let sundayFirst = lookAgain(at: line("日 — 三 四 五 六", 18..<342), row, in: .simplifiedChinese)
        XCTAssertEqual(sundayFirst.map(\.text), ["日", "一", "二", "三", "四", "五", "六"])
        let mondayFirst = lookAgain(at: line("二 三 四 五 六 日", 18..<342), row, in: .simplifiedChinese)
        XCTAssertEqual(mondayFirst.map(\.text), ["一", "二", "三", "四", "五", "六", "日"])
    }

    func testSpacedOutWordStaysWhole() {
        let button = line("확 인", 18..<92)
        XCTAssertEqual(lookAgain(at: button, word(1, at: 20) + word(1, at: 70)), [button])
        let card = line("会 員 証", 18..<142)
        let boxes = word(1, at: 20) + word(1, at: 70) + word(1, at: 120)
        XCTAssertEqual(lookAgain(at: card, boxes, in: .japanese), [card])
    }

    // MARK: - What the answers mean

    func testIconBesideATextIsNoLetter() {
        let boxes = word(1, at: 20) + word(3, at: 60)
        let first = lookAgain(at: line("串同意", 18..<122, .doubtful), boxes, [nil, "不同意"], in: .simplifiedChinese)
        XCTAssertEqual(first.map(\.text), ["", "不同意"])
        XCTAssertEqual(first[1].certainty, .certain)
        // The place of the icon is known, so that no translation covers it.
        XCTAssertEqual(first[0].frame, CGRect(x: 21, y: 20, width: 19, height: 20))
    }

    /// "안 받기" (do not receive) has as many words as there are parts, but not one in each.
    func testIconGetsNoWordOfItsNeighbour() {
        let boxes = word(1, at: 20) + word(3, at: 60)
        for answer in ["안 받기", "안받기", "안 받기?"] {
            let result = lookAgain(at: line("안 받기", 18..<122), boxes, [nil, answer])
            XCTAssertEqual(result.map(\.text), ["", answer.filter { $0 != "?" }])
            XCTAssertEqual(result.map(\.certainty), [.certain, .certain])
        }
        let corrected = lookAgain(at: line("안 받가", 18..<122, .unsure), boxes, [nil, "안 받기"])
        XCTAssertEqual(corrected.map(\.text), ["", "안 받기"])
    }

    /// "홈" (home) is a part of "홈쇼핑" (home shopping), but both are tabs.
    func testTabKeepsItsWordInsideALongerOne() {
        let boxes = word(1, at: 20) + word(3, at: 80)
        let result = lookAgain(at: line("홈 홈쇼핑", 18..<142), boxes, [nil, "홈쇼핑"])
        XCTAssertEqual(result.map(\.text), ["홈", "홈쇼핑"])
    }

    /// A lone letter is hard to read without the others beside it.
    func testLostLetterComesFromTheFirstLook() {
        let boxes = word(1, at: 20) + word(2, at: 80) + word(2, at: 160)
        let result = lookAgain(at: line("홈 혜택 전체", 18..<202), boxes, [nil, "혜택", "전체"])
        XCTAssertEqual(result.map(\.text), ["홈", "혜택", "전체"])
        XCTAssertEqual(result.map(\.certainty), [.certain, .certain, .certain])
        let unclear = lookAgain(at: line("홈 혜택 전체", 18..<202, .doubtful), boxes, [nil, "혜택", "전체"])
        XCTAssertEqual(unclear.map(\.certainty), [.doubtful, .certain, .certain])
    }

    /// A bar of three pixels is no letter, whatever Vision reads there.
    func testLetterWithoutRoomIsAnIcon() {
        let bar = Box(columns: 30..<33, rows: 20..<40, shade: 0)
        let result = lookAgain(at: line("セット", 18..<122), [bar] + word(3, at: 60), ["いく", "セット"], in: .japanese)
        XCTAssertEqual(result.map(\.text), ["", "セット"])
    }

    /// Nothing can be read in the cut-out.
    func testOnlyShortNonsenseDisappears() {
        let cases: [(text: String, language: SourceLanguage, isIcon: Bool)] = [
            ("三つ一", .japanese, true), ("三9口", .traditionalChinese, true), ("通用現金券", .traditionalChinese, false),
            ("환불", .korean, false), ("1억 2,000만원", .korean, false), ("월 5만원", .korean, false),
            ("총 5,000원", .korean, false), ("计 8元", .simplifiedChinese, false), ("월 5%", .korean, false),
            ("3月5日", .japanese, false),
        ]
        for item in cases {
            let boxes = word(5, at: 20)
            let result = lookAgain(at: line(item.text, 18..<122, .doubtful), boxes, [nil], in: item.language)
            XCTAssertEqual(result.map(\.text), [item.isIcon ? "" : item.text])
            if !item.isIcon { XCTAssertEqual(result.map(\.certainty), [.doubtful]) }
        }
    }

    func testTextOfAGoodFirstLookNeverDisappears() {
        let boxes = word(2, at: 20) + word(2, at: 100)
        XCTAssertEqual(lookAgain(at: line("혜택 전체", 18..<142), boxes, [nil, nil]).map(\.text), ["혜택", "전체"])
        for certainty in [Certainty.unsure, .certain] {
            let whole = line("혜택전체", 18..<142, certainty)
            XCTAssertEqual(lookAgain(at: whole, boxes, [nil, nil]), [whole])
            let amount = lookAgain(at: line("잔액5만원", 18..<142, certainty), boxes, [nil, nil])
            XCTAssertEqual(amount.map(\.text), ["잔액5만원"])
            XCTAssertEqual(amount.map(\.hasUnclearAmount), [true])
        }
    }

    /// "新しい頭" (new head) was "新しい順" (newest first).
    func testCloserLookWinsUnlessItIsLessSure() {
        let cases: [(first: Certainty, answer: String?, text: String, result: Certainty)] = [
            (.unsure, "新しい順", "新しい順", .certain), (.unsure, "新しい順?", "新しい順", .certain),
            (.unsure, "新しい順??", "新しい頭", .certain), (.unsure, nil, "新しい頭", .certain),
            (.doubtful, "新しい順??", "新しい順", .doubtful), (.doubtful, nil, "新しい頭", .doubtful),
        ]
        for item in cases {
            let first = line("新しい頭", 20..<100, item.first)
            let result = lookAgain(at: first, word(4, at: 20), [item.answer], in: .japanese)
            XCTAssertEqual(result.map(\.text), [item.text], "\(item)")
            XCTAssertEqual(result.map(\.certainty), [item.result], "\(item)")
        }
    }

    func testUnsureAnswerBesideACertainFirstLook() {
        let boxes = word(3, at: 20) + word(1, at: 120)
        let cases: [(text: String, answer: String, expected: String, certainty: Certainty)] = [
            ("グッズ 青", "晴?", "青", .certain), ("グッズ青", "青?", "青", .certain), ("グッズ青", "晴?", "晴", .doubtful),
        ]
        for item in cases {
            let result = lookAgain(at: line(item.text, 18..<142), boxes, ["グッズ", item.answer], in: .japanese)
            XCTAssertEqual(result.map(\.text), ["グッズ", item.expected], "\(item)")
            XCTAssertEqual(result.map(\.certainty), [.certain, item.certainty], "\(item)")
        }
    }

    // MARK: - Amounts

    /// Without its minus a payment looks like income, and without 만 an amount is 10,000 times smaller.
    func testTwoLooksMustSeeTheSameAmount() {
        let cases: [(first: String, second: String, isUnclear: Bool)] = [
            ("1,234만원", "1,234원", true), ("1만원", "만원", true), ("-5,000원", "5,000원", true), ("3월", "3일", true),
            ("좌석 11A, 118", "좌석 11A, 11B", true), ("5,000 원", "5,000원", false), ("활인 5,000원", "할인 5,000원", false),
            ("단위:백만원", "단위:만원", true), ("단워:백만원", "단위:백만원", false),
        ]
        for item in cases {
            let result = lookAgain(at: line(item.first, 20..<140, .unsure), word(6, at: 20), [item.second])
            XCTAssertEqual(result.map(\.text), [item.second])
            XCTAssertEqual(result.map(\.hasUnclearAmount), [item.isUnclear], "\(item)")
        }
    }

    /// The first look wins here, but it was not sure either. A certain one needs no such proof: next to
    /// a price an icon is easily taken for a digit.
    func testRejectedAnswerWithAnotherAmount() {
        let cases: [(first: Certainty, answer: String, isUnclear: Bool)] = [
            (.unsure, "1,234만원??", true), (.unsure, "1,234원??", false), (.certain, "1,234원 3?", false),
        ]
        for item in cases {
            let boxes = item.first == .certain ? word(3, at: 20) + word(3, at: 120) : word(8, at: 20)
            let answers = item.first == .certain ? [item.answer, "할인"] : [item.answer]
            let text = item.first == .certain ? "1,234원 할인" : "1,234원"
            let result = lookAgain(at: line(text, 18..<182, item.first), boxes, answers)
            XCTAssertEqual(result.first?.text, "1,234원", "\(item)")
            XCTAssertEqual(result.map(\.hasUnclearAmount), result.map { _ in item.isUnclear }, "\(item)")
        }
    }

    func testUnsureAmountWithoutASecondLookIsMarked() {
        let cases: [(text: String, certainty: Certainty, isUnclear: Bool)] = [
            ("잔액 1,234원", .unsure, true), ("잔액 1,234원", .doubtful, true), ("잔액 1,234원", .certain, false),
            ("백만원", .unsure, true), ("쿠폰 받기", .unsure, false), ("쿠폰 받기", .doubtful, false),
        ]
        for item in cases {
            let first = line(item.text, 20..<140, item.certainty)
            let result = first.withoutSecondLook
            XCTAssertEqual(result.hasUnclearAmount, item.isUnclear, "\(item)")
            XCTAssertEqual([result.text, "\(result.certainty)"], [first.text, "\(first.certainty)"])
            XCTAssertEqual(result.frame, first.frame)
        }
    }

    /// When time is short: rows of tabs, then unsure amounts, then the other texts.
    func testMostImportantLooksComeFirst() {
        let tabs = SecondLook(
            at: line("혜택 전체", 18..<142), in: grid(word(2, at: 20) + word(2, at: 100)), language: .korean
        )
        let others = [line("잔액1만원", 20..<120, .unsure), line("쿠폰받기요", 20..<120, .unsure)].map {
            SecondLook(at: $0, in: grid(word(5, at: 20)), language: .korean)
        }
        XCTAssertEqual(([tabs] + others).map(\.cutOuts.count), [2, 1, 1])
        XCTAssertEqual(([tabs] + others).map(\.rank), [0, 1, 2])
    }

    func testOnlyThePartWithTheAmountIsMarked() {
        let boxes = word(2, at: 20) + word(4, at: 80)
        let cases: [(text: String, answers: [String?], areUnclear: [Bool])] = [
            ("- 5,000원", [nil, "5,000원"], [false, false]), ("-5,000원", [nil, "5,000원"], [true, true]),
            ("잔액 1만원", ["잔액", "만원"], [false, true]), ("잔액 5,000원", ["잔액", "5,900원"], [false, true]),
            ("잔액 5,000원", ["잔액", "5,000원"], [false, false]), ("내 잔액 1만원", ["내 잔액", "만원"], [true, true]),
            ("2 쿠폰받기", [nil, "쿠폰받기"], [false, false]),
        ]
        for item in cases {
            let result = lookAgain(at: line(item.text, 18..<162), boxes, item.answers)
            XCTAssertEqual(result.map(\.hasUnclearAmount), item.areUnclear, "\(item)")
        }
    }

    // MARK: - Punctuation

    func testCommaDoesNotEndAPart() {
        let boxes = word(2, at: 20) + [punctuation(at: 61)] + word(3, at: 110)
        let sentence = line("確認後、申込み", 18..<172)
        XCTAssertEqual(lookAgain(at: sentence, boxes, ["確認後、", "申込み"], in: .japanese), [sentence])
        for certainty in [Certainty.doubtful, .unsure] {
            let unclear = line("確認役、申込み", 18..<172, certainty)
            let result = lookAgain(at: unclear, boxes, ["確認後、", "申込み"], in: .japanese)
            XCTAssertEqual(
                result, [TextLine(text: "確認後、申込み", frame: CGRect(x: 21, y: 20, width: 149, height: 20))]
            )
        }
        let price = lookAgain(at: line("合計、1,000円", 18..<172), boxes, ["合計、", "7,000円"], in: .japanese)
        XCTAssertEqual(price.map(\.text), ["合計、1,000円"])
        XCTAssertEqual(price.map(\.hasUnclearAmount), [true])
    }

    /// A colon of the full width fills only half of it, so the gap behind it looks wider.
    func testFullWidthPunctuationHasItsOwnRoom() {
        let start = word(2, at: 20) + [punctuation(at: 61)]
        let near = line("座位:窗口", 20..<124)
        let answers = ["座位:", "窗口"]
        XCTAssertEqual(lookAgain(at: near, start + word(2, at: 84), answers, in: .simplifiedChinese), [near])
        let far = lookAgain(at: line("座位:窗口", 20..<140), start + word(2, at: 100), answers, in: .simplifiedChinese)
        XCTAssertEqual(far.map(\.text), answers)
    }

    func testBracketsStayWithTheirText() {
        let boxes = word(2, at: 20) + [punctuation(at: 76)] + word(2, at: 84) + [punctuation(at: 126)]
        let near = line("人数(全体)", 20..<140)
        XCTAssertEqual(lookAgain(at: near, boxes, ["人数", "(全体)"], in: .japanese), [near])
    }
}
