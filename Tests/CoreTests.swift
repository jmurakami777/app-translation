import XCTest
@testable import KoLens

final class LineGrouperTests: XCTestCase {
    private func line(_ text: String, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat = 40) -> TextLine {
        TextLine(text: text, frame: CGRect(x: x, y: y, width: w, height: h))
    }

    func testJoinsWrappedParagraph() {
        let blocks = LineGrouper.group([
            line("고객님의 소중한 개인정보를 보호하기 위해", 60, 100, 900),
            line("비밀번호를 변경해 주세요", 60, 155, 500),
        ], in: .korean)
        XCTAssertEqual(blocks.map(\.text), ["고객님의 소중한 개인정보를 보호하기 위해 비밀번호를 변경해 주세요"])
        XCTAssertEqual(blocks[0].frame, CGRect(x: 60, y: 100, width: 900, height: 95))
        XCTAssertEqual(blocks[0].alignment, .leading)
    }

    func testRecognisesCentredParagraph() {
        let blocks = LineGrouper.group([
            line("서비스 이용에 불편을 드려 죄송합니다", 100, 100, 800), line("잠시 후 이용해 주세요", 250, 150, 500),
        ], in: .korean)
        XCTAssertEqual(blocks.map(\.alignment), [.centred])
    }

    func testEqualLinesLeaveTheAlignmentOpen() {
        let blocks = LineGrouper.group([
            line("서비스 이용에 불편을 드려 죄송합니다", 100, 100, 800), line("잠시 후 다시 한번 이용해 주시기 바랍니다", 100, 150, 800),
        ], in: .korean)
        XCTAssertEqual(blocks.count, 1)
        XCTAssertNil(blocks[0].alignment)
    }

    func testKeepsMenuItemsApart() {
        let blocks = LineGrouper.group([
            line("공지사항", 60, 100, 200), line("고객센터", 60, 160, 200), line("이용약관", 60, 220, 200),
        ], in: .korean)
        XCTAssertEqual(blocks.count, 3)
    }

    /// With this much room between them, two lines belong together only when the first one is full.
    func testLooseLinesAreAParagraphOnlyWhenTheFirstIsFull() {
        let lines = [
            line("고객님의 소중한 개인정보를 보호하기 위해", 60, 100, 900), line("비밀번호를 변경해 주세요", 60, 162, 500),
        ]
        XCTAssertEqual(LineGrouper.group(lines, in: .korean).count, 1)
        let otherText = line("전체", 1240, 800, 60)
        XCTAssertEqual(LineGrouper.group(lines + [otherText], in: .korean).count, 3)
    }

    func testKeepsPointsAndPricesApart() {
        let title = line("로켓배송 무항생제 신선한 대란 30구", 60, 100, 700)
        for next in ["• 내일 새벽 도착 보장", "9,900", "※ 일부 지역 제외", "정보제공 : 더치트"] {
            XCTAssertEqual(LineGrouper.group([title, line(next, 60, 150, 400)], in: .korean).count, 2, next)
        }
        for next in ["내일 새벽 도착 보장", "오전 10:30에 도착 보장", "다음과 같습니다:"] {
            XCTAssertEqual(LineGrouper.group([title, line(next, 60, 150, 400)], in: .korean).count, 1, next)
        }
        let prices = line("7,000~7,999 (VAT)", 60, 100, 700)
        XCTAssertEqual(LineGrouper.group([prices, line("연중무휴 영업", 60, 150, 400)], in: .korean).count, 2)
    }

    func testDoesNotJoinAfterSentenceEnd() {
        let blocks = LineGrouper.group([
            line("비밀번호가 변경되었습니다.", 60, 100, 700), line("다시 로그인해 주세요", 60, 150, 500),
        ], in: .korean)
        XCTAssertEqual(blocks.count, 2)
    }

    func testDoesNotJoinDifferentTextSizes() {
        let blocks = LineGrouper.group([
            line("이번 달 카드 결제 예정 금액", 60, 100, 700, 60), line("자세한 내용은 앱에서 확인", 60, 170, 500, 30),
        ], in: .korean)
        XCTAssertEqual(blocks.count, 2)
    }
}

final class GlossaryTests: XCTestCase {
    func testIgnoresSpacesAndArrows() {
        XCTAssertEqual(Glossary.lookup("확인", in: .korean), "OK")
        XCTAssertEqual(Glossary.lookup("거래 내역 >", in: .korean), "Transactions")
        XCTAssertEqual(Glossary.lookup("(선택)", in: .korean), "(Optional)")
        XCTAssertNil(Glossary.lookup("비밀번호를 변경해 주세요", in: .korean))
    }
}

final class OverlayLayoutTests: XCTestCase {
    private let canvas = CGSize(width: 1000, height: 2000)

    private func block(_ frame: CGRect) -> TextBlock {
        TextBlock(text: "가", frame: frame, lineHeight: 40)
    }

    func testListItemGrowsRightUntilNeighbour() {
        let price = CGRect(x: 300, y: 100, width: 200, height: 40)
        let slot = OverlayLayout.slot(
            for: block(CGRect(x: 60, y: 100, width: 100, height: 40)), avoiding: [price], in: canvas
        )
        XCTAssertFalse(slot.isCentred)
        XCTAssertEqual(slot.frame.minX, 60)
        XCTAssertLessThan(slot.frame.maxX, price.minX)
        XCTAssertGreaterThan(slot.frame.width, 200)
    }

    func testCentredButtonGrowsEvenly() {
        let slot = OverlayLayout.slot(
            for: block(CGRect(x: 450, y: 100, width: 100, height: 40)), avoiding: [], in: canvas
        )
        XCTAssertTrue(slot.isCentred)
        XCTAssertEqual(slot.frame.midX, 500, accuracy: 0.01)
    }

    func testShortLabelGetsRoomForAWholeWord() {
        let slot = OverlayLayout.slot(
            for: block(CGRect(x: 480, y: 100, width: 40, height: 40)), avoiding: [], in: canvas
        )
        XCTAssertGreaterThanOrEqual(slot.frame.width, 200)
    }

    func testTextNextToPhotoNeverGrowsLeft() {
        // A photo fills x 60 to 340; title and price start at 360.
        let price = CGRect(x: 360, y: 160, width: 150, height: 40)
        let slot = OverlayLayout.slot(
            for: block(CGRect(x: 360, y: 100, width: 220, height: 40)), avoiding: [], sharingWith: [price], in: canvas
        )
        XCTAssertFalse(slot.isCentred)
        XCTAssertEqual(slot.frame.minX, 360)
    }

    func testTabBarLabelsStayUnderTheirIcons() {
        let tabs = (0..<5).map { CGRect(x: 80 + 200 * CGFloat($0), y: 1900, width: 40, height: 40) }
        let slots = tabs.map { tab in
            OverlayLayout.slot(for: block(tab), avoiding: [], sharingWith: tabs.filter { $0 != tab }, in: canvas)
        }
        for (tab, slot) in zip(tabs, slots) {
            XCTAssertTrue(slot.isCentred)
            XCTAssertEqual(slot.frame.midX, tab.midX, accuracy: 0.01)
        }
        for (left, right) in zip(slots, slots.dropFirst()) {
            XCTAssertLessThan(left.frame.maxX, right.frame.minX)
        }
    }

    func testThreeTabsAreCentredToo() {
        let tabs = [CGFloat(146), 480, 814].map { CGRect(x: $0, y: 1900, width: 40, height: 40) }
        let slot = OverlayLayout.slot(for: block(tabs[0]), avoiding: [], sharingWith: [tabs[1], tabs[2]], in: canvas)
        XCTAssertTrue(slot.isCentred)
        XCTAssertEqual(slot.frame.midX, tabs[0].midX, accuracy: 0.01)
    }

    func testSingleTitlesInAPhotoListNeverGrowLeft() {
        // One title per photo; the next row is 160 pixels lower.
        let next = CGRect(x: 360, y: 260, width: 150, height: 40)
        let slot = OverlayLayout.slot(
            for: block(CGRect(x: 360, y: 100, width: 260, height: 40)), avoiding: [], sharingWith: [next], in: canvas
        )
        XCTAssertEqual(slot.frame.minX, 360)
    }

    func testLoneTitleBesideAPhotoNeverGrowsLeft() {
        let slot = OverlayLayout.slot(
            for: block(CGRect(x: 360, y: 100, width: 200, height: 40)), avoiding: [], within: 346...985, in: canvas
        )
        XCTAssertFalse(slot.isCentred)
        XCTAssertEqual(slot.frame.minX, 360)
    }

    func testTwoButtonsSideBySideStayCentred() {
        let cancel = CGRect(x: 240, y: 100, width: 80, height: 40)
        let confirm = CGRect(x: 680, y: 100, width: 80, height: 40)
        let cases: [(CGRect, CGRect, ClosedRange<CGFloat>)] = [
            (cancel, confirm, 70...490), (confirm, cancel, 510...930),
        ]
        for (label, other, button) in cases {
            let slot = OverlayLayout.slot(
                for: block(label), avoiding: [], sharingWith: [other], within: button, in: canvas
            )
            XCTAssertTrue(slot.isCentred)
            XCTAssertEqual(slot.frame.midX, label.midX, accuracy: 0.01)
            XCTAssertGreaterThanOrEqual(slot.frame.minX, button.lowerBound)
            XCTAssertLessThanOrEqual(slot.frame.maxX, button.upperBound)
        }
    }

    func testScreenTitleStaysCentredBetweenUnevenIcons() {
        let title = CGRect(x: 455, y: 100, width: 90, height: 40)
        let slot = OverlayLayout.slot(for: block(title), avoiding: [], within: 80...820, in: canvas)
        XCTAssertTrue(slot.isCentred)
    }

    func testStackedButtonsStayCentred() {
        let cancel = CGRect(x: 460, y: 200, width: 80, height: 40)
        let slot = OverlayLayout.slot(
            for: block(CGRect(x: 460, y: 100, width: 80, height: 40)), avoiding: [], sharingWith: [cancel], in: canvas
        )
        XCTAssertTrue(slot.isCentred)
        XCTAssertEqual(slot.frame.midX, 500, accuracy: 0.01)
    }

    func testDoesNotGrowOverTextBelow() {
        let below = CGRect(x: 60, y: 150, width: 300, height: 40)
        let slot = OverlayLayout.slot(
            for: block(CGRect(x: 60, y: 100, width: 100, height: 40)), avoiding: [below], in: canvas
        )
        XCTAssertLessThan(slot.frame.maxY, below.minY)
    }

    func testTranslatedNeighboursNeverOverlap() {
        let left = CGRect(x: 100, y: 100, width: 100, height: 40)
        let right = CGRect(x: 260, y: 100, width: 100, height: 40)
        let first = OverlayLayout.slot(for: block(left), avoiding: [], sharingWith: [right], in: canvas)
        let second = OverlayLayout.slot(for: block(right), avoiding: [], sharingWith: [left], in: canvas)
        XCTAssertLessThan(first.frame.maxX, second.frame.minX)
    }

    func testTouchingLineBelowStillBlocksGrowth() {
        let below = CGRect(x: 60, y: 138, width: 300, height: 40)
        let slot = OverlayLayout.slot(
            for: block(CGRect(x: 60, y: 100, width: 100, height: 40)), avoiding: [below], in: canvas
        )
        XCTAssertEqual(slot.frame.maxY, 140)
    }

    func testPicksLargestFittingSize() {
        XCTAssertEqual(OverlayLayout.largestFitting([10, 20, 30]) { $0 <= 20 }, 20)
        XCTAssertEqual(OverlayLayout.largestFitting([10, 20, 30]) { _ in false }, 10)
    }
}

final class PlainAreaTests: XCTestCase {
    private let title = CGRect(x: 100, y: 20, width: 60, height: 20)

    private func plainArea(_ gray: (_ x: Int, _ y: Int) -> Int) -> ClosedRange<CGFloat>? {
        let bytes = (0..<60).flatMap { y in
            (0..<300).flatMap { x -> [UInt8] in
                let value = UInt8(gray(x, y))
                return [value, value, value, 255]
            }
        }
        return PlainArea.span(
            beside: title, lineHeight: 20, background: .white, in: PixelGrid(width: 300, height: 60, bytes: bytes)
        )
    }

    private func photo(_ x: Int, _ y: Int) -> Int { (x * 37 + y * 91) % 256 }

    func testStopsAtAPhotoAndAnArrow() throws {
        let span = try XCTUnwrap(plainArea { x, y in x < 80 ? photo(x, y) : (260..<264).contains(x) ? 150 : 255 })
        XCTAssertGreaterThanOrEqual(span.lowerBound, 80)
        XCTAssertLessThan(span.lowerBound, 90)
        XCTAssertLessThanOrEqual(span.upperBound, 260)
        XCTAssertGreaterThan(span.upperBound, 250)
    }

    func testStopsAtTheFaintEdgeOfAButton() throws {
        let span = try XCTUnwrap(plainArea { x, _ in (70..<220).contains(x) ? 255 : 243 })
        XCTAssertGreaterThanOrEqual(span.lowerBound, 70)
        XCTAssertLessThanOrEqual(span.upperBound, 220)
    }

    func testIgnoresGradientsNoiseAndThinLines() throws {
        let span = try XCTUnwrap(plainArea { x, y in y == 37 && x > 200 ? 100 : 255 - x / 8 - (x * 7 + y * 3) % 3 })
        XCTAssertLessThan(span.lowerBound, 10)
        XCTAssertGreaterThan(span.upperBound, 290)
    }

    func testTextOnAPhotoHasNoPlainArea() {
        XCTAssertNil(plainArea(photo))
    }
}

final class ColorSamplerTests: XCTestCase {
    func testFindsBackgroundAndText() {
        // Blue label, one white column in four.
        let bytes = (0..<400).flatMap { index -> [UInt8] in
            index % 4 == 0 ? [255, 255, 255, 255] : [0, 0, 160, 255]
        }
        let grid = PixelGrid(width: 20, height: 20, bytes: bytes)
        let colors = ColorSampler.colors(in: grid, around: CGRect(x: 0, y: 0, width: 20, height: 20))
        XCTAssertEqual(colors.background.blue, 160.0 / 255, accuracy: 0.01)
        XCTAssertEqual(colors.text, .white)
    }

    func testFallsBackToReadableText() {
        let dark = PixelGrid(width: 4, height: 4, bytes: (0..<16).flatMap { _ in [20, 20, 20, 255] as [UInt8] })
        let rect = CGRect(x: 0, y: 0, width: 4, height: 4)
        XCTAssertEqual(ColorSampler.colors(in: dark, around: rect).text, .white)
        XCTAssertEqual(ColorSampler.colors(in: dark, around: rect.offsetBy(dx: 50, dy: 0)).background, .white)
    }
}
