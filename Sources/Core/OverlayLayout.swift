import Foundation

/// Works out how much free room each translation has. English is usually longer than the
/// original, so a label may grow into empty space but never over neighbouring text.
enum OverlayLayout {
    struct Slot: Equatable, Sendable {
        let frame: CGRect
        let isCentred: Bool
    }

    private typealias Span = (lower: CGFloat, upper: CGFloat)

    private static let maxGrowth: CGFloat = 2.6
    /// A two-letter label such as "이체" may grow to this many line heights.
    private static let shortLabelLines: CGFloat = 6
    /// How far, in line heights, another line may be away and still belong to the same column.
    private static let columnReach: CGFloat = 3.5

    /// `fixed` is text that stays as it is. `growing` is text that gets its own, possibly
    /// wider, translation: the gap to such a neighbour is shared half and half.
    /// `area` is the plain background around the text, if it is known.
    static func slot(
        for block: TextBlock, avoiding fixed: [CGRect], sharingWith growing: [CGRect] = [],
        within area: ClosedRange<CGFloat>? = nil, in canvas: CGSize
    ) -> Slot {
        let box = block.frame
        let area = area ?? 0...canvas.width
        let centred = isCentred(block, among: fixed + growing, within: area, in: canvas)
        let room = freeSpan(for: block, fixed: fixed, growing: growing, within: area, canvasWidth: canvas.width)
        let widest = widestWidth(box.width, lineHeight: block.lineHeight)
        let span = centred
            ? centredSpan(box, widest: widest, room: room)
            : leadingSpan(box, widest: widest, room: room)
        let bottom = lowestEdge(for: block, across: span, fixed: fixed, growing: growing, canvasHeight: canvas.height)

        return Slot(
            frame: CGRect(x: span.lower, y: box.minY, width: span.upper - span.lower, height: bottom - box.minY),
            isCentred: centred
        )
    }

    /// Largest size in `sizes` (any order) that `fits`; the smallest one if none does.
    static func largestFitting(_ sizes: [CGFloat], fits: (CGFloat) -> Bool) -> CGFloat? {
        let descending = sizes.sorted(by: >)
        return descending.first(where: fits) ?? descending.last
    }

    // MARK: - Alignment

    private static func isCentred(
        _ block: TextBlock, among others: [CGRect], within area: ClosedRange<CGFloat>, in canvas: CGSize
    ) -> Bool {
        if let alignment = block.alignment { return alignment == .centred }
        let box = block.frame
        if isIconRow(box, with: others.filter { isInRow($0, of: box) }) { return true }

        // Title, subtitle and price next to a photo share a left edge. Growing to the left
        // would cover the photo.
        let tolerance = block.lineHeight * 0.35
        let column = others.filter { other in
            let distance = max(other.minY - box.maxY, box.minY - other.maxY)
            return !isInRow(other, of: box)
                && distance < block.lineHeight * columnReach
                && abs(other.minX - box.minX) <= tolerance
        }
        if column.contains(where: { abs($0.midX - box.midX) > tolerance }) { return false }

        // A button text stands in the middle of its button, a title in the middle of the screen.
        let isOnMiddleOfScreen = isInMiddle(box, of: 0...canvas.width, tolerance: 0.02)
        if isOnMiddleOfScreen || isInMiddle(box, of: area, tolerance: 0.04) { return true }
        // Alone in the left half it is more often a title beside a photo than a button.
        return column.isEmpty && box.minX > canvas.width / 2
    }

    /// Text that nearly fills the area is always in its middle, which proves nothing.
    private static func isInMiddle(_ box: CGRect, of area: ClosedRange<CGFloat>, tolerance: CGFloat) -> Bool {
        let width = area.upperBound - area.lowerBound
        let distance = abs((area.lowerBound + area.upperBound) / 2 - box.midX)
        return distance < width * tolerance && box.width < width * 0.7
    }

    /// Tab bars and icon grids: every label stands centred under its icon.
    private static func isIconRow(_ box: CGRect, with neighbours: [CGRect]) -> Bool {
        guard neighbours.count == 2 else { return neighbours.count > 2 }
        let centres = (neighbours + [box]).map(\.midX).sorted()
        let first = centres[1] - centres[0]
        let second = centres[2] - centres[1]
        return abs(first - second) <= max(first, second) * 0.1
    }

    // MARK: - Horizontal room

    private static func freeSpan(
        for block: TextBlock, fixed: [CGRect], growing: [CGRect],
        within area: ClosedRange<CGFloat>, canvasWidth: CGFloat
    ) -> Span {
        let box = block.frame
        let gap = block.lineHeight * 0.3
        let margin = canvasWidth * 0.015
        let fixedInRow = fixed.filter { isInRow($0, of: box) }
        let growingInRow = growing.filter { isInRow($0, of: box) }

        let leftLimits = fixedInRow.filter { $0.midX < box.midX }.map { $0.maxX + gap }
            + growingInRow.filter { $0.midX < box.midX }.map { ($0.maxX + box.minX + gap) / 2 }
        let rightLimits = fixedInRow.filter { $0.midX > box.midX }.map { $0.minX - gap }
            + growingInRow.filter { $0.midX > box.midX }.map { ($0.minX + box.maxX - gap) / 2 }
        return (
            leftLimits.reduce(max(margin, area.lowerBound), max),
            rightLimits.reduce(min(canvasWidth - margin, area.upperBound), min)
        )
    }

    private static func isInRow(_ other: CGRect, of box: CGRect) -> Bool {
        // Boxes of two tight rows can touch by a pixel or two; that is not the same row.
        min(other.maxY, box.maxY) - max(other.minY, box.minY) > min(other.height, box.height) * 0.2
    }

    private static func widestWidth(_ width: CGFloat, lineHeight: CGFloat) -> CGFloat {
        max(width * maxGrowth, lineHeight * shortLabelLines)
    }

    private static func centredSpan(_ box: CGRect, widest: CGFloat, room: Span) -> Span {
        let reach = min(box.midX - room.lower, room.upper - box.midX, widest / 2)
        let half = max(box.width / 2, reach)
        return (box.midX - half, box.midX + half)
    }

    private static func leadingSpan(_ box: CGRect, widest: CGFloat, room: Span) -> Span {
        (box.minX, max(box.maxX, min(room.upper, box.minX + widest)))
    }

    // MARK: - Vertical room

    private static func lowestEdge(
        for block: TextBlock, across span: Span, fixed: [CGRect], growing: [CGRect], canvasHeight: CGFloat
    ) -> CGFloat {
        let box = block.frame
        // A translated neighbour below may become wider, so its whole possible width counts.
        let widened = growing.map { other in
            let extra = widestWidth(other.width, lineHeight: other.height) - other.width
            return other.insetBy(dx: -extra, dy: 0)
        }
        let below = (fixed + widened)
            .filter { $0.minY > box.midY && $0.minX < span.upper && $0.maxX > span.lower }
            .map { $0.minY - block.lineHeight * 0.15 }
            .min() ?? canvasHeight
        return max(box.maxY, min(below, box.maxY + block.lineHeight * 0.7))
    }
}
