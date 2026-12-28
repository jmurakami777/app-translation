import AppIntents
import UniformTypeIdentifiers

/// Shortcuts action: takes a screenshot, returns the same picture in English.
/// It runs in the background, so the other app stays open.
struct TranslateScreenIntent: AppIntent {
    static let title: LocalizedStringResource = "Translate Screen"
    static let description = IntentDescription(
        "Reads the Korean, Japanese or Chinese text in a screenshot and returns the same picture in English. Works on the iPhone, nothing is uploaded."
    )
    static let supportedModes: IntentModes = .background

    @Parameter(
        title: "Screenshot", supportedContentTypes: [.image],
        inputConnectionBehavior: .connectToPreviousIntentResult
    )
    var screenshot: IntentFile

    static var parameterSummary: some ParameterSummary {
        Summary("Translate \(\.$screenshot) into English")
    }

    func perform() async throws -> some IntentResult & ReturnsValue<IntentFile> {
        let screen = try await ScreenTranslator().translate(screenshot.data)
        guard let png = screen.translated.pngData() else { throw KoLensError.unreadableImage }
        return .result(value: IntentFile(data: png, filename: "Translated screen.png", type: .png))
    }
}

/// Fallback action: opens KoLens and shows the result there, with the list of texts.
struct OpenTranslatedScreenIntent: AppIntent {
    static let title: LocalizedStringResource = "Open Screen in KoLens"
    static let description = IntentDescription(
        "Opens KoLens with the translated screenshot and a list of every text."
    )
    static let supportedModes: IntentModes = .foreground(.immediate)

    @Parameter(
        title: "Screenshot", supportedContentTypes: [.image],
        inputConnectionBehavior: .connectToPreviousIntentResult
    )
    var screenshot: IntentFile

    static var parameterSummary: some ParameterSummary {
        Summary("Open \(\.$screenshot) in KoLens")
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        AppModel.shared.translate(screenshot.data)
        return .result()
    }
}
