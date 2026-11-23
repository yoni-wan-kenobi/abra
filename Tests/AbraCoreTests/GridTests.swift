import CoreGraphics
import Testing
@testable import AbraCore

struct GridTests {
    let bounds = CGRect(x: 0, y: 0, width: 600, height: 300)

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
}
