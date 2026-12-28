import UIKit
import XCTest
@testable import KoLens

extension VisionTextRecognizer {
    /// The simulator reads many times slower than an iPhone.
    static let patient = VisionTextRecognizer(timeForSecondLooks: .seconds(600))
}

/// Runs only on Apple systems, because it reads real pictures with Vision.
final class RecognizerTests: XCTestCase {
    /// Bank apps write 원 smaller than the number before it. The lines above and below are very close.
    func testCutOutShowsOnlyItsLineWithTheSmallUnit() async throws {
        let number = try text("1,234,567", size: 60)
        let unit = try text("원", size: 34)
        let numberFrame = CGRect(origin: CGPoint(x: 60, y: 100), size: number.size())
        let unitFrame = CGRect(
            origin: CGPoint(x: numberFrame.maxX + 4, y: numberFrame.maxY - unit.size().height - 8), size: unit.size()
        )
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let size = CGSize(width: 600, height: 260)
        let above = try text("출금가능금액", size: 40)
        let below = try text("이체한도 초과", size: 40)
        let picture = UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            number.draw(in: numberFrame)
            unit.draw(in: unitFrame)
            above.draw(at: CGPoint(x: 60, y: 66))
            below.draw(at: CGPoint(x: 60, y: 157))
        }
        let image = try XCTUnwrap(picture.cgImage)
        let cutOut = CGRect(x: 40, y: 104, width: unitFrame.maxX - 30, height: 60)
        let found = try await VisionTextRecognizer().text(in: cutOut, of: image, language: .korean)
        XCTAssertEqual(found?.text.filter { !$0.isWhitespace }, "1,234,567원")
    }

    func testCutOutWithoutTextHasNoAnswer() async throws {
        let picture = UIGraphicsImageRenderer(size: CGSize(width: 200, height: 100)).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 200, height: 100))
        }
        let image = try XCTUnwrap(picture.cgImage)
        let recognizer = VisionTextRecognizer()
        for x in [10, 900] {
            let cutOut = CGRect(x: x, y: 10, width: 30, height: 20)
            let answer = try await recognizer.text(in: cutOut, of: image, language: .korean)
            XCTAssertNil(answer)
        }
    }

    func testWithoutTimeForASecondLookNothingIsLost() async throws {
        let labels = try ["쿠폰", "혜택", "상품", "전체"].map { try text($0, size: 34) }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let size = CGSize(width: 1170, height: 200)
        let picture = UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            for (index, label) in labels.enumerated() { label.draw(at: CGPoint(x: 100 + 270 * index, y: 80)) }
        }
        let image = try XCTUnwrap(picture.cgImage)
        let lines = try await VisionTextRecognizer(timeForSecondLooks: .zero).lines(in: image, language: .korean)
        let found = lines.map(\.text).joined(separator: " ")
        for label in labels { XCTAssertTrue(found.contains(label.string), "\(label.string) in \(found)") }
    }

    private func text(_ string: String, size: CGFloat) throws -> NSAttributedString {
        let font = try XCTUnwrap(UIFont(name: "AppleSDGothicNeo-SemiBold", size: size))
        return NSAttributedString(string: string, attributes: [.font: font, .foregroundColor: UIColor.black])
    }
}
