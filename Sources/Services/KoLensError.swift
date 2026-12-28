import Foundation

/// Every failure the user can meet, in words that say what to do next.
enum KoLensError: LocalizedError, CustomLocalizedStringResourceConvertible, Equatable {
    case unreadableImage
    case readingFailed
    case noKoreanText
    case languagePackMissing
    case koreanNotSupported
    case translationFailed

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .unreadableImage:
            "The picture could not be read. Take the screenshot again."
        case .readingFailed:
            "The text on this screen could not be read. Please try again."
        case .noKoreanText:
            "No Korean text was found on this screen."
        case .languagePackMissing:
            "The Korean language pack is not downloaded. Open KoLens and tap Download."
        case .koreanNotSupported:
            "This iPhone cannot translate Korean on the device. Check that iOS is up to date."
        case .translationFailed:
            "The translation did not finish. Please try again."
        }
    }

    var errorDescription: String? { String(localized: localizedStringResource) }
}
