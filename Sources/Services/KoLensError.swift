import Foundation

/// Every failure the user can meet, in words that say what to do next.
enum KoLensError: LocalizedError, CustomLocalizedStringResourceConvertible, Equatable {
    case unreadableImage
    case readingFailed
    case nothingToTranslate
    case languagePackMissing(SourceLanguage, reason: String)
    case languageNotSupported(SourceLanguage)
    case translationRefused(SourceLanguage, reason: String)
    case translationFailed

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .unreadableImage:
            "The picture could not be read. Take the screenshot again."
        case .readingFailed:
            "The text on this screen could not be read. Please try again."
        case .nothingToTranslate:
            "No Korean, Japanese or Chinese text was found on this screen."
        case .languagePackMissing(let language, let reason):
            "iOS cannot find the \(language.name) language pack. If KoLens shows a Download button for it, tap it. (\(reason))"
        case .languageNotSupported(let language):
            "This iPhone cannot translate \(language.name) on the device. Check that iOS is up to date."
        case .translationRefused(let language, let reason):
            "iOS did not translate the \(language.name) text. Please try again. (\(reason))"
        case .translationFailed:
            "The translation did not finish. Please try again."
        }
    }

    var errorDescription: String? { String(localized: localizedStringResource) }
}
