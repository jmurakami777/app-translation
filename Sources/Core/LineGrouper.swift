import CoreGraphics

/// Joins wrapped lines of one paragraph so they are translated as a whole sentence.
/// It is deliberately cautious: joining two separate menu items is worse than
/// translating half a sentence.
enum LineGrouper {
    private static let maxGapRatio: CGFloat = 0.65
    private static let heightRatioRange: ClosedRange<CGFloat> = 0.8...1.25
    private static let minimumWrappedLength = 10
    private static let sentenceEnds: Set<Character> = [".", "?", "!", ":", "。"]

    static func group(_ lines: [TextLine]) -> [TextBlock] {
        let ordered = lines
            .filter { !$0.frame.isEmpty }
            .sorted { ($0.frame.minY, $0.frame.minX) < ($1.frame.minY, $1.frame.minX) }

        let paragraphs = ordered.reduce(into: [[TextLine]]()) { result, line in
            let match = result.lastIndex { paragraph in
                paragraph.last.map { continues($0, with: line) } ?? false
            }
            if let match {
                result[match].append(line)
            } else {
                result.append([line])
            }
        }
        return paragraphs.map(makeBlock)
    }

    private static func continues(_ upper: TextLine, with lower: TextLine) -> Bool {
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

        return FixedTranslation.lookup(upper.text) == nil && FixedTranslation.lookup(lower.text) == nil
    }

    private static func makeBlock(_ lines: [TextLine]) -> TextBlock {
        let frame = lines.dropFirst().reduce(lines[0].frame) { $0.union($1.frame) }
        let averageHeight = lines.map(\.frame.height).reduce(0, +) / CGFloat(lines.count)
        return TextBlock(
            text: lines.map(\.text).joined(separator: " "),
            frame: frame,
            lineHeight: averageHeight,
            alignment: alignment(of: lines)
        )
    }

    private static func alignment(of lines: [TextLine]) -> TextBlock.Alignment? {
        guard lines.count > 1 else { return nil }
        let isLeftSteadier = spread(lines.map(\.frame.minX)) <= spread(lines.map(\.frame.midX))
        return isLeftSteadier ? .leading : .centred
    }

    private static func spread(_ values: [CGFloat]) -> CGFloat {
        (values.max() ?? 0) - (values.min() ?? 0)
    }
}
