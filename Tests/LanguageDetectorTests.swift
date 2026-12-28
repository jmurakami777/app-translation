import XCTest
@testable import KoLens

/// Runs only on Apple systems: the detector needs their character sets.
final class LanguageDetectorTests: XCTestCase {
    func testFindsTheLanguageOfAScreen() {
        let screens: [(texts: [String], language: SourceLanguage?)] = [
            (["확인", "취소"], .korean), (["언어 선택", "한국어", "日本語", "中文"], .korean),
            (["田中さん、こんにちは", "口座残高", "한국어"], .japanese), (["注意", "通信中", "取消", "決定"], .japanese),
            (["1,234円"], .japanese), (["日", "月", "火", "水", "木", "金", "土", "1", "2"], .japanese),
            (["账户余额", "转账", "取消"], .simplifiedChinese), (["日", "四", "五", "六"], .simplifiedChinese),
            (["帳戶餘額", "轉帳", "取消"], .traditionalChinese), (["優の良品 本日特價", "加入購物車"], .traditionalChinese),
            // A list of prefectures has no Japanese syllables. The Hong Kong page has misread characters.
            (["都道府県", "北海道", "青森県", "岩手県", "宮城県", "秋田県"], .japanese),
            (["埋單優惠", "一張帳單-多項優惠", "三つ一", "連結信用卡", "如何使用", "火鍋店", "通用現金券", "灣仔/銅鑼灣",
              "立即購買", "已收藏", "優恵-満さ", "優恵専區", "付款記錄"], .traditionalChinese),
            (["Settings", "12:30", "100%"], nil), ([], nil),
        ]
        for screen in screens {
            XCTAssertEqual(LanguageDetector.language(of: screen.texts), screen.language, "\(screen.texts)")
        }
    }

    /// Without Japanese syllables only the characters themselves tell the languages apart.
    func testRandomLabelsAreRarelyMistaken() {
        let tables: [(SourceLanguage, [String: String])] = [
            (.japanese, Glossary.japanese), (.simplifiedChinese, Glossary.simplifiedChinese),
            (.traditionalChinese, Glossary.traditionalChinese),
        ]
        var random = SeededRandom(state: 2028)
        for (language, table) in tables {
            let labels = table.keys.filter { LetterCount($0).han == $0.count }.sorted()
            let mistakes = (0..<500).filter { _ in
                let screen = (0..<10).map { _ in labels.randomElement(using: &random) ?? "" }
                return LanguageDetector.language(of: screen) != language
            }
            XCTAssertLessThan(mistakes.count, 25, "\(language)")
        }
    }
}
