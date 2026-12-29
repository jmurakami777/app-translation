import AppIntents
import SwiftUI
import UIKit
import UniformTypeIdentifiers
import XCTest
@testable import KoLens

private struct StubRecognizer: TextRecognizing {
    let result: [TextLine]
    var language = SourceLanguage.korean
    func read(_ image: CGImage) async throws -> RecognizedText? { RecognizedText(language: language, lines: result) }
}

struct StubTranslator: TextTranslating {
    let answer: @Sendable (String) -> String?
    func translate(_ texts: [String], from language: SourceLanguage) async throws -> [String?] { texts.map(answer) }
}

final class PipelineTests: XCTestCase {
    func testEnglishScreenIsReported() async throws {
        let line = TextLine(text: "Settings", frame: CGRect(x: 10, y: 10, width: 100, height: 30))
        let subject = ScreenTranslator(
            recognizer: StubRecognizer(result: [line]), translator: StubTranslator { _ in nil }
        )
        do {
            _ = try await subject.translate(FakeBankScreen.image())
            XCTFail("Expected an error")
        } catch {
            XCTAssertEqual(error as? KoLensError, .nothingToTranslate)
        }
    }

    /// The menu icon ☰ is read as 三 and others as 日. The picture must stay as it is there.
    func testIconsThatLookLikeLettersAreLeftAlone() async throws {
        let lines = [
            TextLine(text: "三", frame: CGRect(x: 40, y: 100, width: 40, height: 40)),
            TextLine(text: "日", frame: CGRect(x: 240, y: 100, width: 40, height: 40), certainty: .doubtful),
            TextLine(text: "心m", frame: CGRect(x: 340, y: 100, width: 60, height: 40), certainty: .doubtful),
            TextLine(text: "登入", frame: CGRect(x: 500, y: 100, width: 100, height: 40)),
        ]
        let screen = try await ScreenTranslator(
            recognizer: StubRecognizer(result: lines, language: .traditionalChinese),
            translator: StubTranslator { _ in "Three" }
        ).translate(FakeBankScreen.image())
        XCTAssertEqual(screen.blocks.map(\.translation), ["Log in"])
        XCTAssertEqual(screen.untranslatedCount, 0)
        XCTAssertEqual(screen.language, .traditionalChinese)
    }

    /// "총 1,234,500" (total) has one letter only, but it is no icon.
    func testUnclearAmountWithOneLetterStays() async throws {
        let line = TextLine(
            text: "총 1,234,500", frame: CGRect(x: 100, y: 100, width: 300, height: 40), certainty: .doubtful
        )
        let screen = try await ScreenTranslator(
            recognizer: StubRecognizer(result: [line]), translator: StubTranslator { _ in "Total 1,234,500" }
        ).translate(FakeBankScreen.image())
        XCTAssertEqual(screen.blocks.map(\.translation), ["Total 1,234,500"])
        XCTAssertEqual(screen.blocks.map(\.needsCheck), [true])
    }

    func testUnclearSingleKoreanLetterMustBeKnown() async throws {
        let lines = ["ㅁ", "홈", "층"].enumerated().map { index, text in
            TextLine(
                text: text, frame: CGRect(x: 100, y: 100 + 300 * index, width: 40, height: 40),
                certainty: index < 2 ? .doubtful : .certain
            )
        }
        let screen = try await ScreenTranslator(
            recognizer: StubRecognizer(result: lines), translator: StubTranslator { _ in "Floor" }
        ).translate(FakeBankScreen.image())
        XCTAssertEqual(screen.blocks.map(\.translation), ["Home", "Floor"])
        XCTAssertEqual(screen.blocks.map(\.needsCheck), [false, false])
    }

    /// "만원" is a known label, but one look has seen "1만원".
    func testUnclearAmountAlwaysGetsAnOrangeFrame() async throws {
        let lines = [
            TextLine(text: "만원", frame: CGRect(x: 100, y: 100, width: 100, height: 40), hasUnclearAmount: true),
            TextLine(text: "만원", frame: CGRect(x: 100, y: 400, width: 100, height: 40), certainty: .doubtful),
        ]
        let screen = try await ScreenTranslator(
            recognizer: StubRecognizer(result: lines), translator: StubTranslator { _ in nil }
        ).translate(FakeBankScreen.image())
        XCTAssertEqual(screen.blocks.map(\.translation), ["×10,000 won", "×10,000 won"])
        XCTAssertEqual(screen.blocks.map(\.needsCheck), [true, false])
    }

    /// A Korean line on a Japanese page is read as nonsense, and Vision is very unsure about it.
    func testDoubtfulTextGetsAnOrangeFrame() async throws {
        let lines = ["早豆町舎", "送金", "1,234円", "利用する"].enumerated().map { index, text in
            TextLine(
                text: text, frame: CGRect(x: 100, y: 100 + 300 * index, width: 300, height: 40),
                certainty: index < 3 ? .doubtful : .certain
            )
        }
        let screen = try await ScreenTranslator(
            recognizer: StubRecognizer(result: lines, language: .japanese), translator: StubTranslator { _ in "Use" }
        ).translate(FakeBankScreen.image())
        XCTAssertEqual(screen.blocks.map(\.translation), ["Use", "Send money", "1,234 yen", "Use"])
        XCTAssertEqual(screen.blocks.map(\.needsCheck), [true, false, true, false])
    }

    func testMissingTranslationIsCountedNotHidden() async throws {
        let lines = [
            TextLine(text: "확인", frame: CGRect(x: 100, y: 100, width: 100, height: 40)),
            TextLine(text: "알 수 없는 문장", frame: CGRect(x: 100, y: 400, width: 300, height: 40)),
        ]
        let screen = try await ScreenTranslator(
            recognizer: StubRecognizer(result: lines), translator: StubTranslator { _ in nil }
        ).translate(FakeBankScreen.image())
        XCTAssertEqual(screen.blocks.map(\.translation), ["OK"])
        XCTAssertEqual(screen.untranslatedCount, 1)
    }

    func testSystemErrorBecomesReadableMessage() async {
        struct Broken: TextTranslating {
            func translate(_ texts: [String], from language: SourceLanguage) async throws -> [String?] {
                throw URLError(.unknown)
            }
        }
        let line = TextLine(text: "알 수 없는 문장", frame: CGRect(x: 100, y: 400, width: 300, height: 40))
        do {
            _ = try await ScreenTranslator(recognizer: StubRecognizer(result: [line]), translator: Broken())
                .translate(FakeBankScreen.image())
            XCTFail("Expected an error")
        } catch {
            XCTAssertEqual(error as? KoLensError, .translationFailed)
        }
    }

    func testTooLongTranslationIsReported() async throws {
        let line = TextLine(text: "알 수 없는 문장", frame: CGRect(x: 500, y: 400, width: 170, height: 40))
        let long = String(repeating: "very long translation ", count: 20)
        let screen = try await ScreenTranslator(
            recognizer: StubRecognizer(result: [line]), translator: StubTranslator { _ in long }
        ).translate(FakeBankScreen.image())
        XCTAssertEqual(screen.shortenedCount, 1)
    }

    func testBrokenPictureIsReported() async {
        do {
            _ = try await ScreenTranslator().translate(Data([1, 2, 3]))
            XCTFail("Expected an error")
        } catch {
            XCTAssertEqual(error as? KoLensError, .unreadableImage)
        }
    }

    /// The Shortcuts action itself, on a screen with fixed labels only, so it needs no language pack.
    func testShortcutActionReturnsPicture() async throws {
        let picture = UIImage(cgImage: FakeBankScreen.labelsOnly())
        let intent = TranslateScreenIntent()
        intent.screenshot = IntentFile(
            data: try XCTUnwrap(picture.pngData()), filename: "screen.png", type: .png
        )
        let file = try await intent.perform().value
        let image = try XCTUnwrap(UIImage(data: XCTUnwrap(file).data)?.cgImage)
        XCTAssertEqual(image.width, 1170)
        let texts = try await VisionTextRecognizer().lines(in: image, language: .korean).map(\.text)
        XCTAssertTrue(texts.contains("Send money"), "\(texts)")
    }

    func testLargePhotoIsReducedAndTurnedUpright() throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let wide = UIGraphicsImageRenderer(size: CGSize(width: 5000, height: 1000), format: format).image { _ in }
        let turned = UIImage(cgImage: try XCTUnwrap(wide.cgImage), scale: 1, orientation: .right)
        let result = try ImageLoader.cgImage(from: XCTUnwrap(turned.jpegData(compressionQuality: 0.5)))
        XCTAssertEqual(result.height, 4096)
        XCTAssertLessThan(result.width, result.height)
    }

    func testEveryErrorHasAMessage() {
        let perLanguage = SourceLanguage.allCases.flatMap { language -> [KoLensError] in
            [
                .languagePackMissing(language, reason: "x"), .translationRefused(language, reason: "x"),
                .languageNotSupported(language),
            ]
        }
        let all: [KoLensError] = [
            .unreadableImage, .readingFailed, .nothingToTranslate, .translationFailed,
        ] + perLanguage
        XCTAssertEqual(Set(all.compactMap(\.errorDescription)).count, all.count)
        XCTAssertEqual(
            KoLensError.languagePackMissing(.japanese, reason: "notInstalled").errorDescription,
            "iOS cannot find the Japanese language pack. If KoLens shows a Download button for it, tap it. (notInstalled)"
        )
    }

    @MainActor
    func testEveryLanguageIsDownloadedByItself() {
        let model = AppModel()
        model.requestDownload(of: .japanese)
        let first = model.downloadRequest
        XCTAssertEqual(first?.source, Locale.Language(identifier: "ja"))
        model.requestDownload(of: .japanese)
        XCTAssertNotEqual(model.downloadRequest, first, "A second tap has to start the download again")
        XCTAssertNil(AppModel.message(for: CancellationError()), "The second tap stops the first download")
        XCTAssertNotNil(AppModel.message(for: URLError(.notConnectedToInternet)))
        model.requestDownload(of: .traditionalChinese)
        XCTAssertEqual(model.downloadRequest?.source, Locale.Language(identifier: "zh-Hant"))
    }

    /// Pictures of the app's own screens, to check by eye.
    @MainActor
    func testAppScreensRender() async throws {
        let screen = try await ScreenTranslator(translator: StubTranslator { _ in nil })
            .translate(FakeBankScreen.image())
        try await snapshot(HomeView(model: AppModel()), as: "4-home.png")
        try await snapshot(NavigationStack { ResultView(screen: screen) }, as: "5-result.png")
    }

    @MainActor
    private func snapshot(_ view: some View, as name: String) async throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.first as? UIWindowScene)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: view)
        window.makeKeyAndVisible()
        try await Task.sleep(for: .seconds(1))
        let image = UIGraphicsImageRenderer(bounds: window.bounds).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        XCTAssertGreaterThan(image.size.width, 0)
        try PreviewFolder.save(image, as: name)
        window.isHidden = true
    }

    /// Real text recognition on a drawn Korean banking screen. Only the translator is
    /// replaced, because Apple's translator does not run in the simulator.
    func testFullScreenWithRealTextRecognition() async throws {
        let image = FakeBankScreen.image()
        let start = Date()
        let screen = try await ScreenTranslator(recognizer: VisionTextRecognizer.patient, translator: StubTranslator {
            FakeBankScreen.dictionary[$0.filter { !$0.isWhitespace }] ?? "[untranslated]"
        }).translate(image)
        let seconds = Date().timeIntervalSince(start)

        let report = screen.blocks.map { "\($0.source.text) => \($0.translation)\($0.needsCheck ? " (!)" : "")" }
        try PreviewFolder.save(UIImage(cgImage: image), as: "1-korean.png")
        try PreviewFolder.save(screen.translated, as: "2-english.png")
        try PreviewFolder.save((["seconds: \(seconds)"] + report).joined(separator: "\n"), as: "3-texts.txt")

        XCTAssertEqual(screen.language, .korean)
        let translations = screen.blocks.map(\.translation)
        for expected in [
            "Transfer", "Home", "Transactions", "1,234,500 won", "120,000,000 won", "300,000,000,000 won",
            "Food", "Clothing", "Fashion", "Beauty",
        ] {
            XCTAssertTrue(translations.contains(expected), "Missing \(expected) in \(report)")
        }
        // Vision may miss single letters. With four or more the screen is a calendar.
        let weekdays = ["일": "Sun", "월": "Mon", "화": "Tue", "수": "Wed", "목": "Thu", "금": "Fri", "토": "Sat"]
        let letters = screen.blocks.filter { weekdays[$0.source.text] != nil }
        if letters.count >= 4 {
            XCTAssertEqual(letters.map(\.translation), letters.compactMap { weekdays[$0.source.text] }, "\(report)")
        }
        // The number and its unit may be read apart or together; both have to come out right.
        let isUnitClear = translations.contains("×10,000 won") || translations.contains("1,200,000 won")
        XCTAssertTrue(isUnitClear, "Loose unit is wrong in \(report)")
        XCTAssertEqual(screen.translated.size, CGSize(width: image.width, height: image.height))

        // The long title beside the photo must not cover the photo or the arrow.
        let result = try XCTUnwrap(screen.translated.cgImage)
        let before = try XCTUnwrap(PixelGrid(image))
        let after = try XCTUnwrap(PixelGrid(result))
        for (x, y) in [(155, 1275), (205, 1275), (1048, 1275)] {
            XCTAssertEqual(after.color(x: x, y: y), before.color(x: x, y: y), "Covered at \(x), \(y)")
        }

        // The finished picture must not contain readable Korean any more.
        let leftovers = try await VisionTextRecognizer.patient.lines(in: result, language: .korean)
            .map(\.text).filter(SourceLanguage.korean.isWritten)
        XCTAssertTrue(leftovers.isEmpty, "Korean left in the picture: \(leftovers)")
    }
}

/// Pictures and texts for a check by eye. They are published with every build.
enum PreviewFolder {
    private static let url = ProcessInfo.processInfo.environment["PREVIEW_DIR"].map { URL(fileURLWithPath: $0) }

    static func save(_ image: UIImage, as name: String) throws {
        guard let url else { return }
        try XCTUnwrap(image.pngData()).write(to: url.appendingPathComponent(name))
    }

    static func save(_ text: String, as name: String) throws {
        guard let url else { return }
        try text.write(to: url.appendingPathComponent(name), atomically: true, encoding: .utf8)
    }
}

/// An invented banking app at iPhone 12 Pro size (1170 x 2532).
enum FakeBankScreen {
    static let dictionary = [
        "김하늘님,안녕하세요": "Hello, Kim Haneul",
        "이번달카드결제금액": "Card payment this month",
        "생활비통장": "Living expenses account",
        "최대3만원할인쿠폰": "Coupon: up to 3 won off",
        "신규가입이벤트": "Welcome event for new customers with double points and a gift",
        "안전한금융거래를위해비밀번호를3개월마다변경해주시기바랍니다":
            "For safe banking, please change your password every 3 months",
    ]

    static func labelsOnly() -> CGImage {
        let size = CGSize(width: 1170, height: 1200)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            text("송금하기", 100, 300, 60, .black, .bold)
            text("거래내역", 100, 600, 60, .black, .bold)
        }.cgImage!
    }

    static func image() -> CGImage {
        let size = CGSize(width: 1170, height: 2532)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor(white: 0.95, alpha: 1).setFill()
            context.fill(CGRect(origin: .zero, size: size))
            text("9:41", 90, 60, 48, .black, .semibold)
            text("김하늘님, 안녕하세요", 60, 220, 66, .black, .bold)
            // So close together that Vision reads them as one line
            for (index, name) in ["식품", "의류", "패션", "뷰티"].enumerated() {
                text(name, 100 + 134 * CGFloat(index), 316, 40, .darkGray, .medium)
            }

            card(CGRect(x: 45, y: 380, width: 1080, height: 520), UIColor(red: 0.1, green: 0.25, blue: 0.75, alpha: 1))
            text("생활비 통장", 100, 440, 46, .white, .medium)
            text("1억 2,000만원", 100, 530, 84, .white, .bold)
            button("이체", CGRect(x: 100, y: 720, width: 460, height: 120), .white, .black)
            button("거래내역", CGRect(x: 610, y: 720, width: 460, height: 120), .white, .black)

            card(CGRect(x: 45, y: 950, width: 1080, height: 420), .white)
            text("이번 달 카드 결제 금액", 100, 1010, 46, .darkGray, .medium)
            text("1,234,500원", 760, 1010, 46, .black, .semibold)
            text("최대 3만원 할인 쿠폰", 100, 1130, 46, .darkGray, .medium)
            text("받기", 980, 1130, 46, .systemBlue, .semibold)
            UIColor.orange.setFill()
            context.cgContext.fillEllipse(in: CGRect(x: 100, y: 1220, width: 110, height: 110))
            text("신규 가입 이벤트", 240, 1245, 46, .black, .medium)
            arrow(tip: CGPoint(x: 1050, y: 1275))

            card(CGRect(x: 45, y: 1420, width: 1080, height: 260), UIColor(red: 1, green: 0.95, blue: 0.8, alpha: 1))
            text("안전한 금융 거래를 위해 비밀번호를 3개월마다", 100, 1470, 42, .brown, .regular)
            text("변경해 주시기 바랍니다", 100, 1530, 42, .brown, .regular)

            card(CGRect(x: 45, y: 1730, width: 1080, height: 480), .white)
            text("120", 100, 1780, 60, .black, .semibold)
            text("만원", 420, 1780, 46, .darkGray, .medium)
            text("3천억원", 760, 1780, 46, .black, .semibold)
            for (index, name) in ["일", "월", "화", "수", "목", "금", "토"].enumerated() {
                centred(name, CGRect(x: 75 + 146 * index, y: 1920, width: 146, height: 50), 40, .darkGray)
                centred("\(index + 10)", CGRect(x: 75 + 146 * index, y: 2020, width: 146, height: 50), 40, .black)
            }

            card(CGRect(x: 0, y: 2300, width: 1170, height: 232), .white)
            for (index, name) in ["홈", "혜택", "결제", "알림", "전체"].enumerated() {
                centred(name, CGRect(x: 234 * index, y: 2390, width: 234, height: 50), 36, .darkGray)
            }
        }
        return image.cgImage!
    }

    private static func text(
        _ string: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ color: UIColor, _ weight: UIFont.Weight
    ) {
        (string as NSString).draw(at: CGPoint(x: x, y: y), withAttributes: [
            .font: UIFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color,
        ])
    }

    private static func centred(_ string: String, _ rect: CGRect, _ size: CGFloat, _ color: UIColor) {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: size, weight: .semibold), .foregroundColor: color,
        ]
        let width = (string as NSString).size(withAttributes: attributes)
        (string as NSString).draw(
            at: CGPoint(x: rect.midX - width.width / 2, y: rect.midY - width.height / 2), withAttributes: attributes
        )
    }

    private static func arrow(tip: CGPoint) {
        let path = UIBezierPath()
        path.move(to: CGPoint(x: tip.x - 20, y: tip.y - 20))
        path.addLine(to: tip)
        path.addLine(to: CGPoint(x: tip.x - 20, y: tip.y + 20))
        path.lineWidth = 6
        UIColor.gray.setStroke()
        path.stroke()
    }

    private static func card(_ rect: CGRect, _ color: UIColor) {
        color.setFill()
        UIBezierPath(roundedRect: rect, cornerRadius: 36).fill()
    }

    private static func button(_ title: String, _ rect: CGRect, _ fill: UIColor, _ color: UIColor) {
        card(rect, fill)
        centred(title, rect, 46, color)
    }
}
