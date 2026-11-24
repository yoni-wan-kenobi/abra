import CoreGraphics
import Foundation
import Testing
@testable import AbraCore

struct GridTests {
    let bounds = CGRect(x: 0, y: 0, width: 600, height: 300)
    let viewBounds = CGRect(x: 0, y: 0, width: 620, height: 320)

    @Test func cellAtCorners() {
        #expect(GridCell.at(CGPoint(x: 0, y: 0), in: bounds, size: .standard) == GridCell(column: 0, row: 0))
        #expect(GridCell.at(CGPoint(x: 599, y: 299), in: bounds, size: .standard) == GridCell(column: 5, row: 5))
        #expect(GridCell.at(CGPoint(x: 100, y: 50), in: bounds, size: .standard) == GridCell(column: 1, row: 1))
    }

    @Test func cellAtClampsOutsidePoints() {
        #expect(GridCell.at(CGPoint(x: -50, y: 400), in: bounds, size: .standard) == GridCell(column: 0, row: 5))
        #expect(GridCell.at(CGPoint(x: 1000, y: -10), in: bounds, size: .standard) == GridCell(column: 5, row: 0))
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
        #expect(rect.viewRect(in: viewBounds, gap: 4, size: .standard) == CGRect(x: 0, y: 0, width: 100, height: 50))
    }

    @Test func viewRectLastCell() {
        let rect = GridRect(columns: 5...5, rows: 5...5)
        #expect(rect.viewRect(in: viewBounds, gap: 4, size: .standard) == CGRect(x: 520, y: 270, width: 100, height: 50))
    }

    @Test func viewRectSpan() {
        let rect = GridRect(columns: 2...3, rows: 0...5)
        #expect(rect.viewRect(in: viewBounds, gap: 4, size: .standard) == CGRect(x: 208, y: 0, width: 204, height: 320))
    }

    @Test func viewRectFull() {
        let rect = GridRect(columns: 0...5, rows: 0...5)
        #expect(rect.viewRect(in: viewBounds, gap: 4, size: .standard) == viewBounds)
    }

    @Test func cellAtOnUnevenGrid() {
        let size = GridSize(columns: 4, rows: 3)
        #expect(GridCell.at(CGPoint(x: 599, y: 299), in: bounds, size: size) == GridCell(column: 3, row: 2))
        #expect(GridCell.at(CGPoint(x: 150, y: 100), in: bounds, size: size) == GridCell(column: 1, row: 1))
    }

    @Test func viewRectOnUnevenGrid() {
        let rect = GridRect(columns: 1...1, rows: 0...0)
        let size = GridSize(columns: 2, rows: 4)
        #expect(rect.viewRect(in: CGRect(x: 0, y: 0, width: 204, height: 412), gap: 4, size: size) == CGRect(x: 104, y: 0, width: 100, height: 100))
    }

    @Test func gridSizeClampsToRange() {
        #expect(GridSize(columns: 0, rows: 13) == GridSize(columns: 1, rows: 12))
    }

    @Test func gridSizeClampsWhenDecoded() throws {
        let data = Data(#"{"columns":40,"rows":-2}"#.utf8)
        #expect(try JSONDecoder().decode(GridSize.self, from: data) == GridSize(columns: 12, rows: 1))
    }

    @Test func unitRect() {
        let rect = GridRect(columns: 1...2, rows: 0...1)
        #expect(rect.unitRect(in: GridSize(columns: 4, rows: 4)) == CGRect(x: 0.25, y: 0, width: 0.5, height: 0.5))
    }

    @Test func rescaleKeepsHalves() {
        let leftHalf = GridRect(columns: 0...2, rows: 0...5)
        #expect(leftHalf.rescaled(from: .standard, to: GridSize(columns: 4, rows: 4)) == GridRect(columns: 0...1, rows: 0...3))
    }

    @Test func rescaleSnapsToNearestCells() {
        let middleThird = GridRect(columns: 2...3, rows: 0...5)
        #expect(middleThird.rescaled(from: .standard, to: GridSize(columns: 4, rows: 6)) == GridRect(columns: 1...2, rows: 0...5))
    }

    @Test func rescaleKeepsAtLeastOneCell() {
        let cell = GridRect(columns: 5...5, rows: 0...0)
        let one = GridSize(columns: 1, rows: 1)
        #expect(cell.rescaled(from: GridSize(columns: 12, rows: 12), to: one) == .full(one))
        #expect(cell.rescaled(from: GridSize(columns: 12, rows: 12), to: GridSize(columns: 2, rows: 2)) == GridRect(columns: 0...0, rows: 0...0))
    }

    @Test func clampCutsOffCellsOutsideTheGrid() {
        let rect = GridRect(columns: 3...9, rows: 5...7)
        #expect(rect.clamped(to: GridSize(columns: 4, rows: 4)) == GridRect(columns: 3...3, rows: 3...3))
    }
}
