import Foundation

/// Vision reads the tabs of a page as one line, because they stand in one row, and it is unsure about
/// small letters. Cut out of the picture and read again on its own, each part becomes clear, and an icon
/// beside a text is no longer taken for a letter. This decides what to cut out and what the answers mean.
struct SecondLook {
    // In line heights
    /// A space between two words has about 0.25, the gap between two tabs mostly more than 0.8.
    private static let minimumGap: CGFloat = 0.7
    /// Brackets, commas and colons of the full width fill only half of it.
    private static let roomOfPunctuation: CGFloat = 0.35
    /// Each letter of an upright text has at least 0.5, a digit or sign half of it.
    private static let narrowestLetter: CGFloat = 0.3
    private static let widestLetter: CGFloat = 1.1
    private static let sideMargin: CGFloat = 0.35
    private static let otherMargin: CGFloat = 0.15

    /// The icons of a status bar are read as 三つ一.
    private static let mostLettersInIcons = 3
    /// Icons look like single digits at most: "三9口".
    private static let amount = TextPattern("[0-9][0-9,.]*[0-9]|[0-9]\\s?[천만억千万萬亿億원円元圓圆%월일月日]")
    private static let halfEmptyAtTheEnd: Set<Character> = Set(":;,。、.)]}」』】〉》!?")
    private static let halfEmptyAtTheStart: Set<Character> = Set("([{「『【〈《")
    private static let commas: Set<Character> = [",", "、"]

    private enum Plan {
        case keep([TextLine])
        case readAgain([Range<Int>])
    }

    private struct Part {
        let columns: Range<Int>
        let text: String
        let certainty: Certainty
        let hasUnclearAmount: Bool
    }

    private let line: TextLine
    private let language: SourceLanguage
    private let plan: Plan

    init(at line: TextLine, in grid: PixelGrid, language: SourceLanguage) {
        self.line = line
        self.language = language
        plan = Self.plan(for: line, in: grid, language: language)
    }

    /// The parts of the picture to read again. Empty when the first look was good enough.
    var cutOuts: [CGRect] {
        guard case .readAgain(let parts) = plan else { return [] }
        let height = line.frame.height
        return parts.map {
            line.frame(of: $0).insetBy(dx: -height * Self.sideMargin, dy: -height * Self.otherMargin)
        }
    }

    /// The smallest comes first, because time may run out. Without a second look a row of tabs stays one
    /// long text, and an unsure amount gets an orange frame.
    var rank: Int { cutOuts.count > 1 ? 0 : line.withoutSecondLook.hasUnclearAmount ? 1 : 2 }

    /// `answers` has the text of each cut-out, or nil for an icon. An icon becomes a line without text,
    /// so that no translation covers it.
    func lines(from answers: [TextLine?]) -> [TextLine] {
        switch plan {
        case .keep(let lines):
            return lines
        case .readAgain(let columns):
            let parts = joiningPunctuation(in: makeParts(columns, answers))
            let isOneText = parts.count == 1 && line.certainty == .certain
            let isLost = parts.allSatisfy(\.text.isEmpty) && line.certainty > .doubtful
            guard !isOneText, !isLost else {
                let hasUnclearAmount = parts.contains(where: \.hasUnclearAmount)
                return [TextLine(
                    text: line.text, frame: line.frame, certainty: line.certainty, hasUnclearAmount: hasUnclearAmount
                )]
            }
            return parts.map {
                TextLine(
                    text: $0.text, frame: line.frame(of: $0.columns), certainty: $0.certainty,
                    hasUnclearAmount: $0.hasUnclearAmount
                )
            }
        }
    }

    // MARK: - Before the second look

    private static func plan(for line: TextLine, in grid: PixelGrid, language: SourceLanguage) -> Plan {
        guard language.isWritten(in: line.text) else { return .keep([line]) }
        // Vertical or tilted. The translation would be far too large.
        guard hasRoom(for: line.text, in: line.frame.width, height: line.frame.height) else {
            return .keep([line.withoutText])
        }
        let parts = WideGaps.parts(of: line.frame, minimumGap: line.frame.height * minimumGap, in: grid)
        if let letters = loneLetters(of: line, parts: parts, language: language) {
            return .keep(zip(letters, parts).map {
                TextLine(text: $0, frame: line.frame(of: $1), certainty: line.certainty)
            })
        }
        if parts.count > 1, !isSpacedOut(line, parts: parts) { return .readAgain(parts) }
        guard line.certainty < .certain else { return .keep([line]) }
        let start = parts.first?.lowerBound ?? Int(line.frame.minX)
        let end = parts.last?.upperBound ?? Int(line.frame.maxX)
        return .readAgain([start..<max(start, end)])
    }

    private static func hasRoom(for text: String, in width: CGFloat, height: CGFloat) -> Bool {
        let letterCount = LetterCount(text).total
        guard letterCount > 0 else { return true }
        let otherCount = text.filter { !$0.isWhitespace }.count - letterCount
        return width >= height * narrowestLetter * (CGFloat(letterCount) + CGFloat(otherCount) / 2)
    }

    /// The letters of a row in which each has its own meaning, such as weekdays: "일 월 화 수 목 금 토"
    private static func loneLetters(
        of line: TextLine, parts: [Range<Int>], language: SourceLanguage
    ) -> [String]? {
        guard parts.count > 1, areLetters(parts, height: line.frame.height) else { return nil }
        let calendar = CalendarLetters(in: language)
        let found = letters(of: line)
        let letters = calendar.week(with: found, places: parts.count) ?? found
        let areKnown = letters.allSatisfy { calendar.isKnown($0) || Glossary.lookup($0, in: language) != nil }
        return letters.count == parts.count && areKnown ? letters : nil
    }

    /// One word with wide spaces between its letters: "확  인"
    private static func isSpacedOut(_ line: TextLine, parts: [Range<Int>]) -> Bool {
        areLetters(parts, height: line.frame.height) && letters(of: line).count == parts.count
            && LetterCount(line.text).total == parts.count
    }

    private static func areLetters(_ parts: [Range<Int>], height: CGFloat) -> Bool {
        parts.allSatisfy { CGFloat($0.count) <= height * widestLetter }
    }

    private static func letters(of line: TextLine) -> [String] {
        line.text.filter { !$0.isWhitespace }.map { String($0) }
    }

    // MARK: - After the second look

    private func makeParts(_ columns: [Range<Int>], _ answers: [TextLine?]) -> [Part] {
        let words = wordsOfTheFirstLook(for: answers)
        let readings = zip(columns, zip(answers, words)).map { columns, texts -> TextLine in
            let reading = better(texts.0, texts.1)
            let isText = Self.hasRoom(for: reading.text, in: CGFloat(columns.count), height: line.frame.height)
            return isText ? reading : line.withoutText
        }
        // An answer that lost against an unsure first look counts as well.
        let seenAgain = zip(readings, answers).map { reading, answer in
            line.certainty < .certain ? answer?.text ?? reading.text : reading.text
        }
        let hasOtherAmounts = SeenAmounts(in: line.text) != SeenAmounts(in: seenAgain.joined(separator: " "))
        return columns.indices.map { index in
            let reading = readings[index]
            // Without the word it is unknown which part has lost a digit.
            let mayHaveAmount = words[index].map { !SeenAmounts(in: "\($0) \(seenAgain[index])").isEmpty } ?? true
            return Part(
                columns: columns[index], text: reading.text,
                certainty: isDoubtful(reading) ? .doubtful : .certain,
                hasUnclearAmount: hasOtherAmounts && mayHaveAmount
            )
        }
    }

    /// What the first look has read in each part. Nil when it is not clear which word belongs where:
    /// "안 받기" behind an icon has two words as well.
    private func wordsOfTheFirstLook(for answers: [TextLine?]) -> [String?] {
        guard answers.count > 1 else { return [line.text] }
        let words = Self.words(of: line.text)
        let pairs = zip(words, words.dropFirst()).map { $0 + $1 }
        let isClear = words.count == answers.count && answers.indices.allSatisfy { index in
            let found = Self.words(of: answers[index]?.text ?? "")
            let hasOtherWord = words.indices.contains { $0 != index && found.contains(words[$0]) }
            let hasTwoWords = pairs.contains { found.joined().contains($0) }
            return !hasOtherWord && !hasTwoWords
        }
        return isClear ? words : [String?](repeating: nil, count: answers.count)
    }

    private static func words(of text: String) -> [String] {
        text.split(whereSeparator: \.isWhitespace).map { String($0) }
    }

    /// The second look is closer, so it wins unless it is less sure.
    private func better(_ answer: TextLine?, _ word: String?) -> TextLine {
        guard let word else { return answer ?? line.withoutText }
        if let answer, answer.certainty >= line.certainty { return answer }
        guard line.certainty > .doubtful || !isIcon(word) else { return line.withoutText }
        return TextLine(text: word, frame: line.frame, certainty: line.certainty)
    }

    /// Nothing can be read in the cut-out of this doubtful word. A lone letter is hard to read without the
    /// others beside it, and an icon is never taken for a long text, a known label or an amount.
    private func isIcon(_ word: String) -> Bool {
        word.count > 1 && LetterCount(word).total <= Self.mostLettersInIcons
            && Self.amount.matches(in: word).isEmpty && FixedTranslation.lookup(word, in: language) == nil
    }

    /// Less sure than the first look, which has read something else.
    private func isDoubtful(_ reading: TextLine) -> Bool {
        let isConfirmed = line.certainty > .doubtful && line.text.contains(reading.text)
        return !isConfirmed && (reading.certainty == .doubtful || reading.certainty < line.certainty)
    }

    /// A gap behind a comma is no gap between two texts.
    private func joiningPunctuation(in parts: [Part]) -> [Part] {
        parts.dropFirst().reduce(into: Array(parts.prefix(1))) { result, next in
            let previous = result[result.count - 1]
            guard belongTogether(previous, next) else {
                result.append(next)
                return
            }
            result[result.count - 1] = Part(
                columns: previous.columns.lowerBound..<next.columns.upperBound,
                text: LineGrouper.join([previous.text, next.text], in: language),
                certainty: min(previous.certainty, next.certainty),
                hasUnclearAmount: previous.hasUnclearAmount || next.hasUnclearAmount
            )
        }
    }

    private func belongTogether(_ left: Part, _ right: Part) -> Bool {
        guard let end = left.text.last, let start = right.text.first else { return false }
        let halfEmptyCount = (Self.halfEmptyAtTheEnd.contains(end) ? 1 : 0)
            + (Self.halfEmptyAtTheStart.contains(start) ? 1 : 0)
        let smallestGap = Self.minimumGap + Self.roomOfPunctuation * CGFloat(halfEmptyCount)
        let gap = CGFloat(right.columns.lowerBound - left.columns.upperBound)
        return Self.commas.contains(end) || gap < line.frame.height * smallestGap
    }
}

extension TextLine {
    /// An amount that only one unsure look has seen needs a check.
    var withoutSecondLook: TextLine {
        let isUnclear = certainty < .certain && !SeenAmounts(in: text).isEmpty
        return TextLine(text: text, frame: frame, certainty: certainty, hasUnclearAmount: isUnclear)
    }
}

private extension TextLine {
    var withoutText: TextLine { TextLine(text: "", frame: frame) }

    /// Some columns of this line, as high as the whole line.
    func frame(of columns: Range<Int>) -> CGRect {
        CGRect(x: CGFloat(columns.lowerBound), y: frame.minY, width: CGFloat(columns.count), height: frame.height)
    }
}
