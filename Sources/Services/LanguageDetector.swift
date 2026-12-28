import Foundation

/// Finds out which language a screen is written in.
enum LanguageDetector {
    /// Chinese brands like の, and Vision takes some Chinese characters for Japanese ones. So Japanese must
    /// lead by this share of the letters. On real Japanese screens it leads by more than half of them.
    private static let clearLead = 0.1
    /// The order decides when a text fits several languages, such as 取消 (cancel).
    private static let chinese: [SourceLanguage] = [.simplifiedChinese, .traditionalChinese]

    /// Returns nil for a text without Korean, Japanese or Chinese letters.
    static func language(of texts: [String]) -> SourceLanguage? {
        let text = texts.joined()
        let letters = LetterCount(text)
        let others = letters.kana + letters.han
        guard letters.hangul + others > 0 else { return nil }
        guard letters.hangul < others else { return .korean }

        let chineseCount = chinese.map { writtenCount(of: text, in: $0) }.max() ?? 0
        let lead = letters.kana + writtenCount(of: text, in: .japanese) - chineseCount
        if lead > max(1, Int(Double(others) * clearLead)) { return .japanese }

        let possible = best(of: chinese) { writtenCount(of: text, in: $0) } + (lead < 0 ? [] : [.japanese])
        return best(of: possible) { language in
            FixedTranslation.lookup(all: texts, in: language).compactMap { $0 }.count
        }.first
    }

    private static func writtenCount(of text: String, in language: SourceLanguage) -> Int {
        text.filter { isWritten($0, in: language) }.count
    }

    private static func best(of languages: [SourceLanguage], by score: (SourceLanguage) -> Int) -> [SourceLanguage] {
        let scores = languages.map(score)
        return zip(languages, scores).filter { $0.1 == scores.max() }.map { $0.0 }
    }

    /// The old national character sets hold exactly the characters that each country writes:
    /// 帐 only China, 帳 Taiwan and Japan, 円 only Japan.
    private static func isWritten(_ character: Character, in language: SourceLanguage) -> Bool {
        LetterCount(String(character)).han > 0 && String(character).canBeConverted(to: characterSet(of: language))
    }

    private static func characterSet(of language: SourceLanguage) -> String.Encoding {
        switch language {
        case .korean: encoding(.EUC_KR)
        case .japanese: .shiftJIS
        case .simplifiedChinese: encoding(.EUC_CN)
        case .traditionalChinese: encoding(.big5)
        }
    }

    private static func encoding(_ name: CFStringEncodings) -> String.Encoding {
        String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(name.rawValue)))
    }
}
