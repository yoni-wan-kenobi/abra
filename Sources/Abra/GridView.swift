import AbraCore
import AppKit

/// The 6x6 grid. Click and drag to select a block of cells; releasing reports it through `onSelect`.
final class GridView: NSView {
    private static let gap: CGFloat = 4
    private static let cellRadius: CGFloat = 4
    private static let selectionRadius: CGFloat = 6

    var onSelect: ((GridRect) -> Void)?

    var isEnabled = true {
        didSet {
            guard isEnabled != oldValue else { return }
            hovered = nil
            dragStart = nil
            selection = nil
        }
    }

    private var hovered: GridCell? { didSet { needsDisplay = true } }
    private var selection: GridRect? { didSet { needsDisplay = true } }
    private var dragStart: GridCell?

    override var isFlipped: Bool { true }

    // The overlay on a non-key monitor should start a drag on its first click.
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(
            rect: .zero,
            options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self
        ))
    }

    override func draw(_ dirtyRect: NSRect) {
        for row in 0..<Grid.size {
            for column in 0..<Grid.size {
                let cell = GridCell(column: column, row: row)
                let isHovered = cell == hovered && dragStart == nil
                NSColor.white.withAlphaComponent(isHovered ? 0.18 : 0.08).setFill()
                let rect = GridRect(columns: column...column, rows: row...row).viewRect(in: bounds, gap: Self.gap)
                NSBezierPath(roundedRect: rect, xRadius: Self.cellRadius, yRadius: Self.cellRadius).fill()
            }
        }

        guard let selection else { return }
        let rect = selection.viewRect(in: bounds, gap: Self.gap)
        let shape = NSBezierPath(roundedRect: rect, xRadius: Self.selectionRadius, yRadius: Self.selectionRadius)
        NSColor.systemBlue.withAlphaComponent(0.85).setFill()
        shape.fill()

        NSGraphicsContext.saveGraphicsState()
        shape.addClip()
        NSColor.white.withAlphaComponent(0.35).setStroke()
        shape.lineWidth = 2
        shape.stroke()
        NSGraphicsContext.restoreGraphicsState()
    }

    override func mouseMoved(with event: NSEvent) {
        guard isEnabled else { return }
        hovered = cell(for: event)
    }

    override func mouseExited(with event: NSEvent) {
        hovered = nil
    }

    override func mouseDown(with event: NSEvent) {
        guard isEnabled else { return }
        let cell = cell(for: event)
        dragStart = cell
        selection = GridRect(from: cell, to: cell)
    }

    override func mouseDragged(with event: NSEvent) {
        guard isEnabled, let dragStart else { return }
        selection = GridRect(from: dragStart, to: cell(for: event))
    }

    override func mouseUp(with event: NSEvent) {
        guard isEnabled, let dragStart else { return }
        let rect = GridRect(from: dragStart, to: cell(for: event))
        self.dragStart = nil
        selection = rect
        onSelect?(rect)
    }

    private func cell(for event: NSEvent) -> GridCell {
        GridCell.at(convert(event.locationInWindow, from: nil), in: bounds)
    }
}
