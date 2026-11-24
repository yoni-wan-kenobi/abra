import CoreGraphics

public enum ScreenGeometry {
    /// Window frame in Cocoa coordinates (bottom-left origin) for `rect` on a `grid` laid over a screen's `visibleFrame`.
    public static func snapFrame(for rect: GridRect, grid: GridSize, in visibleFrame: CGRect) -> CGRect {
        let columnCount = CGFloat(grid.columns), rowCount = CGFloat(grid.rows)
        // Each grid edge is rounded on its own so neighboring snaps share an edge with no gap or overlap.
        func x(_ c: Int) -> CGFloat { visibleFrame.minX + (visibleFrame.width * CGFloat(c) / columnCount).rounded() }
        func yFromTop(_ r: Int) -> CGFloat { visibleFrame.maxY - (visibleFrame.height * CGFloat(r) / rowCount).rounded() }
        let left = x(rect.columns.lowerBound), right = x(rect.columns.upperBound + 1)
        let top = yFromTop(rect.rows.lowerBound), bottom = yFromTop(rect.rows.upperBound + 1)
        return CGRect(x: left, y: bottom, width: right - left, height: top - bottom)
    }

    /// Converts a Cocoa frame to Accessibility coordinates (top-left origin of the primary screen).
    public static func axFrame(fromCocoa rect: CGRect, primaryScreenHeight: CGFloat) -> CGRect {
        CGRect(x: rect.minX, y: primaryScreenHeight - (rect.minY + rect.height), width: rect.width, height: rect.height)
    }

    /// Index of the frame containing `point`, or nil.
    public static func screenIndex(containing point: CGPoint, in frames: [CGRect]) -> Int? {
        // Cocoa reports the mouse on the top row of pixels as y == maxY, so the top edge counts as inside.
        frames.firstIndex { point.x >= $0.minX && point.x < $0.maxX && point.y > $0.minY && point.y <= $0.maxY }
    }

    /// Grid height for `width` that matches the screen's aspect ratio, in whole points.
    public static func gridHeight(forWidth width: CGFloat, visibleFrame: CGRect) -> CGFloat {
        (width * visibleFrame.height / visibleFrame.width).rounded()
    }
}
