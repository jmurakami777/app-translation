import CoreGraphics

/// Works out how much free room each translation has. English is usually longer than
/// Korean, so a label may grow into empty space but never over neighbouring text.
enum OverlayLayout {
    struct Slot: Equatable, Sendable {
        let frame: CGRect
        let isCentred: Bool
    }

    private typealias Span = (lower: CGFloat, upper: CGFloat)

    private static let maxGrowth: CGFloat = 2.6
    /// A two-letter label such as "이체" may grow to this many line heights.
    private static let shortLabelLines: CGFloat = 6
    private static let leadingZone: CGFloat = 0.22
    private static let iconRowNeighbours = 3

    /// `fixed` is text that stays as it is. `growing` is text that gets its own, possibly
    /// wider, translation: the gap to such a neighbour is shared half and half.
    static func slot(
        for block: TextBlock, avoiding fixed: [CGRect], sharingWith growing: [CGRect] = [], in canvas: CGSize
    ) -> Slot {
        let box = block.frame
        let centred = isCentred(block, among: fixed + growing, in: canvas)
        let room = freeSpan(for: block, fixed: fixed, growing: growing, canvasWidth: canvas.width)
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

    private static func isCentred(_ block: TextBlock, among others: [CGRect], in canvas: CGSize) -> Bool {
        if let alignment = block.alignment { return alignment == .centred }
        let box = block.frame

        // Tab bars and icon grids: every label stands centred under its icon.
        if others.filter({ isInRow($0, of: box) }).count >= iconRowNeighbours { return true }

        // Title, subtitle and price next to a photo share a left edge. Growing to the left
        // would cover the photo.
        let sharesLeftEdge = others.contains { other in
            let distance = max(other.minY - box.maxY, box.minY - other.maxY)
            return !isInRow(other, of: box)
                && distance < block.lineHeight * 2
                && abs(other.minX - box.minX) <= block.lineHeight * 0.35
        }
        if sharesLeftEdge { return false }

        return abs(box.midX - canvas.width / 2) < canvas.width * 0.04
            || box.minX > canvas.width * leadingZone
    }

    // MARK: - Horizontal room

    private static func freeSpan(
        for block: TextBlock, fixed: [CGRect], growing: [CGRect], canvasWidth: CGFloat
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
        return (leftLimits.max() ?? margin, rightLimits.min() ?? canvasWidth - margin)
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
