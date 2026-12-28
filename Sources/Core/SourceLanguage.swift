/// The languages KoLens reads. The raw values are Apple's language codes.
enum SourceLanguage: String, CaseIterable, Sendable {
    case korean = "ko"
    case japanese = "ja"
    case simplifiedChinese = "zh-Hans"
    case traditionalChinese = "zh-Hant"

    /// For messages and the list of languages on the home screen.
    var name: String {
        switch self {
        case .korean: "Korean"
        case .japanese: "Japanese"
        case .simplifiedChinese: "Simplified Chinese"
        case .traditionalChinese: "Traditional Chinese"
        }
    }

    /// 元 is the yuan in mainland China and the dollar in Taiwan and Hong Kong.
    var currency: String {
        switch self {
        case .korean: "won"
        case .japanese: "yen"
        case .simplifiedChinese: "yuan"
        case .traditionalChinese: "NT$/HK$"
        }
    }

    /// Whether a text has letters of this language, so that there is something to translate.
    func isWritten(in text: String) -> Bool {
        let letters = LetterCount(text)
        return self == .korean ? letters.hangul > 0 : letters.kana + letters.han > 0
    }
}
