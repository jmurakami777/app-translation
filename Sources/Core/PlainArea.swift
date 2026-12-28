import Foundation

/// Finds how far the plain background reaches beside a text, so that a longer translation
/// does not cover a photo, an icon or the edge of a button.
enum PlainArea {
    private static let rowCount = 12
    private static let step = 2
    /// One thin line, such as an underline, may cross the rows.
    private static let allowedRows = 1

    // Colour distances from 0 to 1. A slow change is a gradient, a jump is an edge.
    private static let gradient = 0.015
    private static let edge = 0.03
    private static let otherBackground = 0.15

    /// The left and right end of the free background; nil when the text stands on a picture.
    static func span(
        beside box: CGRect, lineHeight: CGFloat, background: RGB, in grid: PixelGrid
    ) -> ClosedRange<CGFloat>? {
        let rows = (0..<rowCount)
            .map { Int(box.minY + box.height * (CGFloat($0) + 0.5) / CGFloat(rowCount)) }
            .filter { (0..<grid.height).contains($0) }
        let start = lineHeight * 0.25
        let gap = lineHeight * 0.15
        let left = reach(from: box.minX - start, by: -step, rows: rows, background: background, in: grid)
        let right = reach(from: box.maxX + start, by: step, rows: rows, background: background, in: grid)
        if left == nil, right == nil { return nil }

        let lower = left.map { min(box.minX, $0 + gap) } ?? box.minX
        let upper = right.map { max(box.maxX, $0 - gap) } ?? box.maxX
        return lower...upper
    }

    /// Walks away from the text until something else than background appears.
    private static func reach(
        from start: CGFloat, by step: Int, rows: [Int], background: RGB, in grid: PixelGrid
    ) -> CGFloat? {
        var x = Int(start)
        guard (0..<grid.width).contains(x) else { return start }
        var last = rows.map { grid.color(x: x, y: $0) }
        let foreign = last.filter { $0.distance(to: background) > otherBackground }
        guard foreign.count <= allowedRows else { return nil }

        while (0..<grid.width).contains(x + step) {
            x += step
            var edges = 0
            for (index, y) in rows.enumerated() {
                let color = grid.color(x: x, y: y)
                let distance = color.distance(to: last[index])
                if distance <= gradient { last[index] = color }
                if distance > edge { edges += 1 }
            }
            if edges > allowedRows { return CGFloat(x - step) }
        }
        return CGFloat(x)
    }
}
