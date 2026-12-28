import Foundation

/// Joins wrapped lines of one paragraph so they are translated as a whole sentence.
/// It is deliberately cautious: joining two separate menu items is worse than
/// translating half a sentence.
enum LineGrouper {
    private static let maxGapRatio: CGFloat = 0.65
    /// Lines further apart than this are a paragraph with loose spacing or two entries of a list.
    private static let usualGapRatio: CGFloat = 0.45
    private static let heightRatioRange: ClosedRange<CGFloat> = 0.8...1.25
    private static let minimumWrappedLength = 10
    private static let sentenceEnds: Set<Character> = [".", "?", "!", ":", "。"]
    private static let bullets: Set<Character> = Set("•·・●■-–※*✓①②③④⑤⑥⑦⑧⑨")
    /// "정보제공 : 더치트" (information from: ...), but not the time in "오전 10:30" or the end of a
    /// sentence such as "다음과 같습니다:" (as follows).
    private static let label = TextPattern("^[^0-9:]{1,8}:\\s*\\S")

    static func group(_ lines: [TextLine], in language: SourceLanguage) -> [TextBlock] {
        let ordered = lines
            .filter { !$0.frame.isEmpty }
            .sorted { ($0.frame.minY, $0.frame.minX) < ($1.frame.minY, $1.frame.minX) }
        let rightEdge = ordered.map(\.frame.maxX).max() ?? 0

        let paragraphs = ordered.reduce(into: [[TextLine]]()) { result, line in
            let match = result.lastIndex { paragraph in
                paragraph.last.map { continues($0, with: line, rightEdge: rightEdge, in: language) } ?? false
            }
            if let match {
                result[match].append(line)
            } else {
                result.append([line])
            }
        }
        return paragraphs.map { makeBlock($0, in: language) }
    }

    private static func continues(
        _ upper: TextLine, with lower: TextLine, rightEdge: CGFloat, in language: SourceLanguage
    ) -> Bool {
        let height = upper.frame.height
        let gap = lower.frame.minY - upper.frame.maxY
        guard gap > -height * 0.3, gap <= height * maxGapRatio else { return false }
        guard heightRatioRange.contains(lower.frame.height / height) else { return false }

        let isLeftAligned = abs(upper.frame.minX - lower.frame.minX) <= height * 0.6
        let isCentred = abs(upper.frame.midX - lower.frame.midX) <= height * 0.6
        guard isLeftAligned || isCentred else { return false }

        // A wrapped line is long and fills the width; a menu label usually is not.
        guard upper.text.count >= minimumWrappedLength,
              upper.frame.width >= lower.frame.width * 0.8,
              let last = upper.text.last, !sentenceEnds.contains(last) else { return false }
        guard gap <= height * usualGapRatio || isFull(upper, before: lower, rightEdge: rightEdge, in: language),
              !startsSomethingNew(lower.text) else { return false }

        // A price above or below a text is no part of its sentence.
        return [upper, lower].allSatisfy {
            language.isWritten(in: $0.text) && FixedTranslation.lookup($0.text, in: language) == nil
        }
    }

    /// The first word of the next line had no more room in this one.
    private static func isFull(
        _ upper: TextLine, before lower: TextLine, rightEdge: CGFloat, in language: SourceLanguage
    ) -> Bool {
        let firstWord = language == .korean ? lower.text.prefix { !$0.isWhitespace } : lower.text.prefix(1)
        let width = lower.frame.width * CGFloat(firstWord.count) / CGFloat(max(1, lower.text.count))
        return upper.frame.maxX + max(width, upper.frame.height * 3) >= rightEdge
    }

    /// The next point of a list or the next label with its value.
    private static func startsSomethingNew(_ text: String) -> Bool {
        text.first.map(bullets.contains) ?? true || !label.matches(in: text).isEmpty
    }

    private static func makeBlock(_ lines: [TextLine], in language: SourceLanguage) -> TextBlock {
        let frame = lines.dropFirst().reduce(lines[0].frame) { $0.union($1.frame) }
        let averageHeight = lines.map(\.frame.height).reduce(0, +) / CGFloat(lines.count)
        return TextBlock(
            text: join(lines.map(\.text), in: language),
            frame: frame,
            lineHeight: averageHeight,
            alignment: alignment(of: lines, lineHeight: averageHeight),
            isDoubtful: lines.contains { $0.certainty == .doubtful },
            hasUnclearAmount: lines.contains(where: \.hasUnclearAmount)
        )
    }

    /// Japanese and Chinese have no spaces between words, but "Apple" and "Pay" need one.
    static func join(_ texts: [String], in language: SourceLanguage) -> String {
        guard language != .korean else { return texts.joined(separator: " ") }
        return texts.dropFirst().reduce(texts[0]) { result, next in
            let edges = [result.last, next.first].compactMap { $0 }
            let isWestern = edges.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber) }
            return result + (isWestern ? " " : "") + next
        }
    }

    private static func alignment(of lines: [TextLine], lineHeight: CGFloat) -> TextBlock.Alignment? {
        let left = spread(lines.map(\.frame.minX))
        let middle = spread(lines.map(\.frame.midX))
        // Lines of equal width fit both; then the position on the screen decides.
        guard abs(left - middle) > lineHeight * 0.1 else { return nil }
        return left < middle ? .leading : .centred
    }

    private static func spread(_ values: [CGFloat]) -> CGFloat {
        (values.max() ?? 0) - (values.min() ?? 0)
    }
}
