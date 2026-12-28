import Foundation

/// Finds the parts of a text line that stand far apart, such as the tabs of a page.
enum WideGaps {
    // In line heights
    private static let thinRun: CGFloat = 0.22
    private static let reach: CGFloat = 0.15

    /// How much a colour value from 0 to 255 changes at an edge. A gradient changes more slowly.
    private static let edge = 15

    private struct Run {
        let columns: Range<Int>
        let isEmpty: Bool
    }

    /// The columns of each part, from left to right. A line without wide gaps has one part.
    static func parts(of frame: CGRect, minimumGap: CGFloat, in grid: PixelGrid) -> [Range<Int>] {
        // Every column is compared with the one on its left.
        let inside = CGRect(x: 1, y: 0, width: grid.width - 1, height: grid.height)
        let area = frame.integral.intersection(inside)
        guard !area.isNull, area.width >= 1, area.height >= 1 else { return [] }

        let columns = Int(area.minX)..<Int(area.maxX)
        let rows = Int(area.minY)..<Int(area.maxY)
        let more = Int((frame.height * reach).rounded(.up))
        let moreRows = max(0, rows.lowerBound - more)..<min(grid.height, rows.upperBound + more)

        let emptyColumns = columns.map { isEmpty(column: $0, rows: rows, in: grid) }
        let thinnest = Int(frame.height * thinRun)
        let runs = joined(makeRuns(emptyColumns, from: columns.lowerBound).map { run in
            let isBorder = !run.isEmpty && run.columns.count <= thinnest
                && crosses(moreRows, columns: run.columns, in: grid)
            return Run(columns: run.columns, isEmpty: run.isEmpty || isBorder)
        })
        return parts(from: runs, minimumGap: minimumGap)
    }

    /// No edge between this column and the one before, and none within it: the flat stroke of 一 has
    /// only the second kind.
    private static func isEmpty(column x: Int, rows: Range<Int>, in grid: PixelGrid) -> Bool {
        rows.allSatisfy { y in
            !grid.differs(x, y, from: x - 1, y, by: edge)
                && (y == rows.lowerBound || !grid.differs(x, y, from: x, y - 1, by: edge))
        }
    }

    /// The border of a button or a dividing line reaches above and below the text. A letter does not.
    private static func crosses(_ rows: Range<Int>, columns: Range<Int>, in grid: PixelGrid) -> Bool {
        rows.allSatisfy { y in columns.contains { grid.differs($0, y, from: $0 - 1, y, by: edge) } }
    }

    private static func makeRuns(_ emptyColumns: [Bool], from first: Int) -> [Run] {
        joined(emptyColumns.enumerated().map { index, isEmpty in
            Run(columns: first + index..<first + index + 1, isEmpty: isEmpty)
        })
    }

    private static func joined(_ runs: [Run]) -> [Run] {
        runs.reduce(into: []) { result, run in
            if let last = result.last, last.isEmpty == run.isEmpty {
                result[result.count - 1] = Run(
                    columns: last.columns.lowerBound..<run.columns.upperBound, isEmpty: run.isEmpty
                )
            } else {
                result.append(run)
            }
        }
    }

    private static func parts(from runs: [Run], minimumGap: CGFloat) -> [Range<Int>] {
        var previousEnd: Int?
        return runs.filter { !$0.isEmpty }.reduce(into: []) { result, run in
            if let end = previousEnd, CGFloat(run.columns.lowerBound - end) < minimumGap {
                result[result.count - 1] = result[result.count - 1].lowerBound..<run.columns.upperBound
            } else {
                result.append(run.columns)
            }
            previousEnd = run.columns.upperBound
        }
    }
}
