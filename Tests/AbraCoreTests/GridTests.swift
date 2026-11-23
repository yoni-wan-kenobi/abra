import CoreGraphics
import Testing
@testable import AbraCore

struct GridTests {
    let bounds = CGRect(x: 0, y: 0, width: 600, height: 300)
    let viewBounds = CGRect(x: 0, y: 0, width: 620, height: 320)

    @Test func cellAtCorners() {
        #expect(GridCell.at(CGPoint(x: 0, y: 0), in: bounds) == GridCell(column: 0, row: 0))
        #expect(GridCell.at(CGPoint(x: 599, y: 299), in: bounds) == GridCell(column: 5, row: 5))
        #expect(GridCell.at(CGPoint(x: 100, y: 50), in: bounds) == GridCell(column: 1, row: 1))
    }

    @Test func cellAtClampsOutsidePoints() {
        #expect(GridCell.at(CGPoint(x: -50, y: 400), in: bounds) == GridCell(column: 0, row: 5))
        #expect(GridCell.at(CGPoint(x: 1000, y: -10), in: bounds) == GridCell(column: 5, row: 0))
    }

    @Test func gridRectNormalizes() {
        let rect = GridRect(from: GridCell(column: 4, row: 5), to: GridCell(column: 1, row: 2))
        #expect(rect == GridRect(columns: 1...4, rows: 2...5))
    }

    @Test func gridRectSingleCell() {
        let cell = GridCell(column: 3, row: 0)
        let rect = GridRect(from: cell, to: cell)
        #expect(rect.columns == 3...3)
        #expect(rect.rows == 0...0)
    }

    @Test func viewRectFirstCell() {
        let rect = GridRect(columns: 0...0, rows: 0...0)
        #expect(rect.viewRect(in: viewBounds, gap: 4) == CGRect(x: 0, y: 0, width: 100, height: 50))
    }

    @Test func viewRectLastCell() {
        let rect = GridRect(columns: 5...5, rows: 5...5)
        #expect(rect.viewRect(in: viewBounds, gap: 4) == CGRect(x: 520, y: 270, width: 100, height: 50))
    }

    @Test func viewRectSpan() {
        let rect = GridRect(columns: 2...3, rows: 0...5)
        #expect(rect.viewRect(in: viewBounds, gap: 4) == CGRect(x: 208, y: 0, width: 204, height: 320))
    }

    @Test func viewRectFull() {
        let rect = GridRect(columns: 0...5, rows: 0...5)
        #expect(rect.viewRect(in: viewBounds, gap: 4) == viewBounds)
    }
}
