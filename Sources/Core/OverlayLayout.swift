import CoreGraphics

/// Works out how much free room each translation has. English is usually longer than
/// Korean, so a label may grow into empty space but never over neighbouring text.
enum OverlayLayout {
    struct Slot: Equatable, Sendable {
        let frame: CGRect
        let isCentred: Bool
    }

    private static let maxGrowth: CGFloat = 2.6
    private static let leadingZone: CGFloat = 0.22

    /// `fixed` is text that stays as it is. `growing` is text that gets its own, possibly
    /// wider, translation: the gap to such a neighbour is shared half and half.
    static func slot(
        for block: TextBlock, avoiding fixed: [CGRect], sharingWith growing: [CGRect] = [], in canvas: CGSize
    ) -> Slot {
        let box = block.frame
        let gap = block.lineHeight * 0.3
        let margin = canvas.width * 0.015

        let fixedInRow = fixed.filter { isInRow($0, of: box) }
        let growingInRow = growing.filter { isInRow($0, of: box) }
        let leftLimits = fixedInRow.filter { $0.midX < box.midX }.map { $0.maxX + gap }
            + growingInRow.filter { $0.midX < box.midX }.map { ($0.maxX + box.minX + gap) / 2 }
        let rightLimits = fixedInRow.filter { $0.midX > box.midX }.map { $0.minX - gap }
            + growingInRow.filter { $0.midX > box.midX }.map { ($0.minX + box.maxX - gap) / 2 }
        let leftEdge = leftLimits.max() ?? margin
        let rightEdge = rightLimits.min() ?? canvas.width - margin

        let isCentred = abs(box.midX - canvas.width / 2) < canvas.width * 0.04
            || box.minX > canvas.width * leadingZone
        let horizontal = isCentred
            ? centredSpan(box, left: leftEdge, right: rightEdge)
            : leadingSpan(box, right: rightEdge)

        // A translated neighbour below may become wider, so its whole possible width counts.
        let widened = growing.map { $0.insetBy(dx: -$0.width * (maxGrowth - 1), dy: 0) }
        let below = (fixed + widened)
            .filter { $0.minY > box.midY && $0.minX < horizontal.upper && $0.maxX > horizontal.lower }
            .map { $0.minY - gap * 0.5 }
            .min() ?? canvas.height
        let bottom = max(box.maxY, min(below, box.maxY + block.lineHeight * 0.7))

        return Slot(
            frame: CGRect(
                x: horizontal.lower, y: box.minY,
                width: horizontal.upper - horizontal.lower, height: bottom - box.minY
            ),
            isCentred: isCentred
        )
    }

    private static func isInRow(_ other: CGRect, of box: CGRect) -> Bool {
        // Boxes of two tight rows can touch by a pixel or two; that is not the same row.
        min(other.maxY, box.maxY) - max(other.minY, box.minY) > min(other.height, box.height) * 0.2
    }

    /// Largest size in `sizes` (any order) that `fits`; the smallest one if none does.
    static func largestFitting(_ sizes: [CGFloat], fits: (CGFloat) -> Bool) -> CGFloat? {
        let descending = sizes.sorted(by: >)
        return descending.first(where: fits) ?? descending.last
    }

    private static func centredSpan(
        _ box: CGRect, left: CGFloat, right: CGFloat
    ) -> (lower: CGFloat, upper: CGFloat) {
        let room = min(box.midX - left, right - box.midX)
        let half = max(box.width / 2, min(room, box.width * maxGrowth / 2))
        return (box.midX - half, box.midX + half)
    }

    private static func leadingSpan(_ box: CGRect, right: CGFloat) -> (lower: CGFloat, upper: CGFloat) {
        (box.minX, max(box.maxX, min(right, box.minX + box.width * maxGrowth)))
    }
}
