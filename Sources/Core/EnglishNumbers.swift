import Foundation

/// The numbers in an English text, whether written in digits, in words or inside a date.
struct EnglishNumbers {
    let values: [Double]
    /// "12.28" can be December 28, so its parts are kept as well.
    let dateParts: [Double]
    private let words: Set<String>

    init(in text: String) {
        let lowered = text.lowercased()
        words = Set(lowered.split { !$0.isLetter }.map(String.init))
        dateParts = Self.dottedPattern.matches(in: lowered)
            .flatMap(\.groups)
            .compactMap { part in part.flatMap { Double($0) } }

        let withoutDates = TextPattern.date.replacing(in: lowered) { match in
            match.groups.map { $0 ?? "" }.joined(separator: " ")
        }
        let digits = Self.wordPattern.replacing(in: withoutDates) { match in
            let word = match.groups[0] ?? ""
            return Self.numberWords[word].map(String.init) ?? word
        }
        values = Self.numberPattern.matches(in: digits).map { match in
            // "million won" alone, as in a table heading, is 1 million.
            let number = match.groups[0].map(KoreanNumberSpelling.value) ?? 1
            let factors = (match.groups[1] ?? match.groups[2] ?? "").split { !$0.isLetter }
            return factors.compactMap { Self.units[String($0)] }.reduce(number, *)
        }
    }

    func namesMonth(_ month: Int) -> Bool {
        !words.isDisjoint(with: Self.monthNames[month - 1])
    }

    var namesNoonOrMidnight: Bool {
        !words.isDisjoint(with: ["noon", "midnight"])
    }

    private static let units: [String: Double] = [
        "k": 1e3, "hundred": 1e2, "thousand": 1e3, "million": 1e6, "billion": 1e9, "trillion": 1e12,
    ]
    private static let numberWords = [
        "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8,
        "nine": 9, "ten": 10, "eleven": 11, "twelve": 12, "twenty": 20, "thirty": 30, "forty": 40,
        "fifty": 50, "sixty": 60, "seventy": 70, "eighty": 80, "ninety": 90,
        "once": 1, "twice": 2, "double": 2, "triple": 3, "first": 1, "second": 2, "third": 3,
        "fourth": 4, "fifth": 5, "sixth": 6, "seventh": 7, "eighth": 8, "ninth": 9, "tenth": 10,
    ]
    private static let monthNames: [Set<String>] = [
        ["january", "jan"], ["february", "feb"], ["march", "mar"], ["april", "apr"], ["may"],
        ["june", "jun"], ["july", "jul"], ["august", "aug"], ["september", "sep", "sept"],
        ["october", "oct"], ["november", "nov"], ["december", "dec"],
    ]
    private static let wordPattern = TextPattern("([a-z]+)")
    private static let dottedPattern = TextPattern("(?<![0-9.,])([0-9]{4}|[0-9]{1,2})\\.([0-9]{1,2})(?![0-9.])")
    private static let unitNames = "hundred|thousand|million|billion|trillion"
    private static let numberPattern = TextPattern(
        "(\(KoreanNumberSpelling.number))((?:[\\s-]*(?:\(unitNames)|k)\\b)*)|\\b(\(unitNames))\\b"
    )
}
