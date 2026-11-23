import CoreGraphics

public enum Grid {
    public static let size = 6
}

/// A cell in the 6x6 grid. Row 0 is the top.
public struct GridCell: Equatable, Sendable {
    public let column: Int
    public let row: Int

    public init(column: Int, row: Int) {
        self.column = column
        self.row = row
    }

    /// The cell under `point`, for top-left-origin `bounds`. Points outside are clamped to the edge cells.
    public static func at(_ point: CGPoint, in bounds: CGRect) -> GridCell {
        func index(_ offset: CGFloat, _ length: CGFloat) -> Int {
            let raw = Int(floor(offset / length * CGFloat(Grid.size)))
            return min(max(raw, 0), Grid.size - 1)
        }
        return GridCell(
            column: index(point.x - bounds.minX, bounds.width),
            row: index(point.y - bounds.minY, bounds.height)
        )
    }
}

/// An inclusive block of grid cells.
public struct GridRect: Equatable, Sendable {
    public let columns: ClosedRange<Int>
    public let rows: ClosedRange<Int>

    public init(columns: ClosedRange<Int>, rows: ClosedRange<Int>) {
        self.columns = columns
        self.rows = rows
    }

    /// The block spanning two corner cells, in either order.
    public init(from a: GridCell, to b: GridCell) {
        self.init(
            columns: min(a.column, b.column)...max(a.column, b.column),
            rows: min(a.row, b.row)...max(a.row, b.row)
        )
    }
}
