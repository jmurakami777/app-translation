/// How many letters of each East Asian script a text has.
struct LetterCount: Equatable, Sendable {
    let hangul: Int
    /// Japanese syllables. The long mark ー is left out, because dashes are often read as one.
    let kana: Int
    /// Characters that Chinese and Japanese share.
    let han: Int

    var total: Int { hangul + kana + han }
}

extension LetterCount {
    init(_ text: String) {
        var hangul = 0, kana = 0, han = 0
        for scalar in text.unicodeScalars {
            switch scalar.value {
            case 0xAC00...0xD7A3, 0x1100...0x11FF, 0x3130...0x318F: hangul += 1
            case 0x3041...0x3096, 0x30A1...0x30FA: kana += 1
            case 0x4E00...0x9FFF, 0x3400...0x4DBF, 0xF900...0xFAFF, 0x3005: han += 1
            default: break
            }
        }
        self.init(hangul: hangul, kana: kana, han: han)
    }
}
