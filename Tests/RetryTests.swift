import Translation
import XCTest
@testable import KoLens

/// Fails a number of times, then answers.
private actor FlakyTranslator: TextTranslating {
    static let failure = KoLensError.languagePackMissing(.korean, reason: "notInstalled")
    private(set) var attempts = 0
    private let failures: Int
    private let error: any Error

    init(failures: Int, error: any Error = FlakyTranslator.failure) {
        self.failures = failures
        self.error = error
    }

    func translate(_ texts: [String], from language: SourceLanguage) async throws -> [String?] {
        attempts += 1
        if attempts <= failures { throw error }
        return texts.map { _ in "Delivered" }
    }
}

private actor Counter {
    private(set) var value = 0
    func add() { value += 1 }
}

final class RetryTests: XCTestCase {
    func testNoRecoveryWhenTheFirstAttemptWorks() async throws {
        let base = FlakyTranslator(failures: 0)
        let recovered = Counter()
        let subject = RetryingTranslator(base: base, recoveries: [{ await recovered.add() }])
        let result = try await subject.translate(["배송 완료"], from: .korean)
        XCTAssertEqual(result, ["Delivered"])
        let count = await recovered.value
        XCTAssertEqual(count, 0)
    }

    func testLastAttemptCounts() async throws {
        let base = FlakyTranslator(failures: 2)
        let result = try await RetryingTranslator(base: base, recoveries: [{}, {}])
            .translate(["배송 완료"], from: .korean)
        XCTAssertEqual(result, ["Delivered"])
        let attempts = await base.attempts
        XCTAssertEqual(attempts, 3)
    }

    func testLastingFailureIsReported() async {
        let base = FlakyTranslator(failures: 9)
        await assertFailure(of: RetryingTranslator(base: base, recoveries: [{}, {}]), is: FlakyTranslator.failure)
        let attempts = await base.attempts
        XCTAssertEqual(attempts, 3)
    }

    /// When KoLens cannot come to the front, the message still names the real problem.
    func testFailedRecoveryKeepsTheReason() async {
        let base = FlakyTranslator(failures: 9)
        let subject = RetryingTranslator(base: base, recoveries: [{ throw CocoaError(.featureUnsupported) }, {}])
        await assertFailure(of: subject, is: FlakyTranslator.failure)
        let attempts = await base.attempts
        XCTAssertEqual(attempts, 1)
    }

    func testCancellationIsNotRetried() async {
        let base = FlakyTranslator(failures: 9, error: CancellationError())
        do {
            _ = try await RetryingTranslator(base: base, recoveries: [{}]).translate(["배송"], from: .korean)
            XCTFail("Expected an error")
        } catch {
            XCTAssertTrue(error is CancellationError)
        }
        let attempts = await base.attempts
        XCTAssertEqual(attempts, 1)
    }

    func testStatusOnlyExplainsTheFailure() {
        let error = TranslationError.notInstalled
        func failure(_ status: LanguageAvailability.Status) -> KoLensError {
            AppleTextTranslator.failure(error, status: status, language: .korean)
        }
        let reason = String(String(describing: error).prefix(120))
        XCTAssertEqual(failure(.supported), .languagePackMissing(.korean, reason: reason))
        XCTAssertEqual(failure(.installed), .translationRefused(.korean, reason: reason))
        XCTAssertEqual(failure(.unsupported), .languageNotSupported(.korean))
    }

    private func assertFailure(of subject: RetryingTranslator, is expected: KoLensError) async {
        do {
            _ = try await subject.translate(["배송 완료"], from: .korean)
            XCTFail("Expected an error")
        } catch {
            XCTAssertEqual(error as? KoLensError, expected)
        }
    }
}
