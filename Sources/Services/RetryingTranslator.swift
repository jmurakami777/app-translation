/// Tries again when the translator fails. While KoLens is in the background, iOS sometimes says
/// that a downloaded language is missing.
struct RetryingTranslator: TextTranslating {
    /// Runs before one more attempt. If it throws, there is no further attempt.
    typealias Recovery = @Sendable () async throws -> Void

    var base: any TextTranslating = AppleTextTranslator()
    let recoveries: [Recovery]

    func translate(_ texts: [String], from language: SourceLanguage) async throws -> [String?] {
        for recovery in recoveries {
            do {
                return try await base.translate(texts, from: language)
            } catch let failure where !(failure is CancellationError) {
                do {
                    try Task.checkCancellation()
                    try await recovery()
                } catch {
                    // The reason for the failed translation helps the user, not the failed recovery.
                    try Task.checkCancellation()
                    throw failure
                }
            }
        }
        return try await base.translate(texts, from: language)
    }
}
