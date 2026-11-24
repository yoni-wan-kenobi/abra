import CoreGraphics

/// The number of columns and rows in a grid, each 1 to 12.
public struct GridSize: Equatable, Codable, Sendable {
    public static let range = 1...12
    public static let standard = GridSize(columns: 6, rows: 6)

    public let columns: Int
    public let rows: Int

    /// Values outside `range` are clamped into it.
    public init(columns: Int, rows: Int) {
        self.columns = min(max(columns, Self.range.lowerBound), Self.range.upperBound)
        self.rows = min(max(rows, Self.range.lowerBound), Self.range.upperBound)
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(columns: try container.decode(Int.self, forKey: .columns), rows: try container.decode(Int.self, forKey: .rows))
    }
}

/// A cell in a grid. Row 0 is the top.
public struct GridCell: Equatable, Sendable {
    public let column: Int
    public let row: Int

    public init(column: Int, row: Int) {
        self.column = column
        self.row = row
    }

    /// The cell of a `size` grid under `point`, for top-left-origin `bounds`. Points outside are clamped to the edge cells.
    public static func at(_ point: CGPoint, in bounds: CGRect, size: GridSize) -> GridCell {
        func index(_ offset: CGFloat, _ length: CGFloat, _ count: Int) -> Int {
            let raw = Int(floor(offset / length * CGFloat(count)))
            return min(max(raw, 0), count - 1)
        }
        return GridCell(
            column: index(point.x - bounds.minX, bounds.width, size.columns),
            row: index(point.y - bounds.minY, bounds.height, size.rows)
        )
    }
}

/// An inclusive block of grid cells.
public struct GridRect: Equatable, Codable, Sendable {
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

    /// Every cell of a `size` grid.
    public static func full(_ size: GridSize) -> GridRect {
        GridRect(columns: 0...(size.columns - 1), rows: 0...(size.rows - 1))
    }
}

extension GridRect {
    /// The drawing rect of this block on a `size` grid inside top-left-origin `bounds`, with `gap` between cells.
    public func viewRect(in bounds: CGRect, gap: CGFloat, size: GridSize) -> CGRect {
        let columnCount = CGFloat(size.columns), rowCount = CGFloat(size.rows)
        let cellWidth = (bounds.width - gap * (columnCount - 1)) / columnCount
        let cellHeight = (bounds.height - gap * (rowCount - 1)) / rowCount
        let x = bounds.minX + CGFloat(columns.lowerBound) * (cellWidth + gap)
        let y = bounds.minY + CGFloat(rows.lowerBound) * (cellHeight + gap)
        let width = CGFloat(columns.count) * cellWidth + CGFloat(columns.count - 1) * gap
        let height = CGFloat(rows.count) * cellHeight + CGFloat(rows.count - 1) * gap
        return CGRect(x: x, y: y, width: width, height: height)
    }

    /// The share of the screen this block covers on a `size` grid, as a top-left-origin rect inside 0...1.
    public func unitRect(in size: GridSize) -> CGRect {
        let columnCount = CGFloat(size.columns), rowCount = CGFloat(size.rows)
        return CGRect(
            x: CGFloat(columns.lowerBound) / columnCount,
            y: CGFloat(rows.lowerBound) / rowCount,
            width: CGFloat(columns.count) / columnCount,
            height: CGFloat(rows.count) / rowCount
        )
    }

    /// This block, recorded on an `old` grid, moved to the nearest cells of a `new` grid. Always at least one cell.
    public func rescaled(from old: GridSize, to new: GridSize) -> GridRect {
        func span(_ range: ClosedRange<Int>, _ oldCount: Int, _ newCount: Int) -> ClosedRange<Int> {
            let scale = Double(newCount) / Double(oldCount)
            let start = Int((Double(range.lowerBound) * scale).rounded())
            let end = Int((Double(range.upperBound + 1) * scale).rounded())
            guard end > start else {
                // Too small to cover a cell on the new grid: use the cell under its center.
                let center = Int(floor(Double(range.lowerBound + range.upperBound + 1) / 2 * scale))
                let cell = min(center, newCount - 1)
                return cell...cell
            }
            return start...(end - 1)
        }
        return GridRect(columns: span(columns, old.columns, new.columns), rows: span(rows, old.rows, new.rows))
    }

    /// This block with any cells outside a `size` grid cut off.
    public func clamped(to size: GridSize) -> GridRect {
        func clamp(_ range: ClosedRange<Int>, _ count: Int) -> ClosedRange<Int> {
            let lower = min(max(range.lowerBound, 0), count - 1)
            let upper = min(max(range.upperBound, lower), count - 1)
            return lower...upper
        }
        return GridRect(columns: clamp(columns, size.columns), rows: clamp(rows, size.rows))
    }
}
