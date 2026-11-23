import CoreGraphics
import Testing
@testable import AbraCore

struct ScreenGeometryTests {
    private func frame(_ preset: Preset, in visible: CGRect) -> CGRect {
        ScreenGeometry.snapFrame(for: preset.gridRect, in: visible)
    }

    @Test func presetFramesOnSimpleScreen() {
        let v = CGRect(x: 0, y: 0, width: 1800, height: 1000)
        #expect(frame(.full, in: v) == CGRect(x: 0, y: 0, width: 1800, height: 1000))
        #expect(frame(.leftHalf, in: v) == CGRect(x: 0, y: 0, width: 900, height: 1000))
        #expect(frame(.rightHalf, in: v) == CGRect(x: 900, y: 0, width: 900, height: 1000))
        #expect(frame(.leftThird, in: v) == CGRect(x: 0, y: 0, width: 600, height: 1000))
        #expect(frame(.rightTwoThirds, in: v) == CGRect(x: 600, y: 0, width: 1200, height: 1000))
        #expect(frame(.middleThird, in: v) == CGRect(x: 600, y: 0, width: 600, height: 1000))
        #expect(frame(.rightThird, in: v) == CGRect(x: 1200, y: 0, width: 600, height: 1000))
    }

    @Test func neighborsShareEdgesWhenWidthDoesNotDivide() {
        let v = CGRect(x: 0, y: 0, width: 1000, height: 800)
        let left = frame(.leftThird, in: v)
        let middle = frame(.middleThird, in: v)
        let right = frame(.rightThird, in: v)
        #expect(left.maxX == 333)
        #expect(middle.minX == 333)
        #expect(middle.maxX == 667)
        #expect(right.minX == 667)
        #expect(right.maxX == 1000)
    }

    @Test func rowsCountFromTheTop() {
        let v = CGRect(x: 0, y: 0, width: 1200, height: 600)
        let rect = GridRect(columns: 0...5, rows: 0...2)
        #expect(ScreenGeometry.snapFrame(for: rect, in: v) == CGRect(x: 0, y: 300, width: 1200, height: 300))
    }

    @Test func offsetScreenWithDockAndMenuBar() {
        let v = CGRect(x: 1800, y: 80, width: 1200, height: 820)
        #expect(frame(.leftHalf, in: v) == CGRect(x: 1800, y: 80, width: 600, height: 820))
    }

    @Test func screenLeftOfPrimary() {
        let v = CGRect(x: -1440, y: 0, width: 1440, height: 875)
        #expect(frame(.rightThird, in: v) == CGRect(x: -480, y: 0, width: 480, height: 875))
    }

    @Test func axConversionOnPrimary() {
        let ax = ScreenGeometry.axFrame(fromCocoa: CGRect(x: 0, y: 0, width: 600, height: 975), primaryScreenHeight: 1000)
        #expect(ax == CGRect(x: 0, y: 25, width: 600, height: 975))
    }

    @Test func axConversionScreenAbovePrimary() {
        let ax = ScreenGeometry.axFrame(fromCocoa: CGRect(x: 0, y: 1000, width: 1920, height: 1055), primaryScreenHeight: 1000)
        #expect(ax == CGRect(x: 0, y: -1055, width: 1920, height: 1055))
    }

    @Test func axConversionScreenLeftAndLower() {
        let ax = ScreenGeometry.axFrame(fromCocoa: CGRect(x: -1440, y: -200, width: 1440, height: 900), primaryScreenHeight: 1000)
        #expect(ax == CGRect(x: -1440, y: 300, width: 1440, height: 900))
    }

    private let screens = [
        CGRect(x: 0, y: 0, width: 1800, height: 1125),
        CGRect(x: 1800, y: 0, width: 1920, height: 1080),
    ]

    @Test func screenIndexFindsScreens() {
        #expect(ScreenGeometry.screenIndex(containing: CGPoint(x: 100, y: 100), in: screens) == 0)
        #expect(ScreenGeometry.screenIndex(containing: CGPoint(x: 1900, y: 500), in: screens) == 1)
        #expect(ScreenGeometry.screenIndex(containing: CGPoint(x: 1800, y: 500), in: screens) == 1)
        #expect(ScreenGeometry.screenIndex(containing: CGPoint(x: 5000, y: 5000), in: screens) == nil)
    }

    @Test func screenIndexCountsTopEdge() {
        #expect(ScreenGeometry.screenIndex(containing: CGPoint(x: 100, y: 1125), in: screens) == 0)
    }

    @Test func gridHeightFollowsScreenShape() {
        #expect(ScreenGeometry.gridHeight(forWidth: 412, visibleFrame: CGRect(x: 0, y: 0, width: 1800, height: 1000)) == 229)
        #expect(ScreenGeometry.gridHeight(forWidth: 412, visibleFrame: CGRect(x: 0, y: 0, width: 1080, height: 1920)) == 732)
    }
}
