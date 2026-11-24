import AbraCore
import AppKit

/// A grid of cells. Click and drag to select a block of cells; releasing reports it through `onSelect`.
final class GridView: NSView {
    private static let cellRadius: CGFloat = 5
    private static let selectionRadius: CGFloat = 7

    var onSelect: ((GridRect) -> Void)?

    var size: GridSize {
        didSet {
            guard size != oldValue else { return }
            hovered = nil
            dragStart = nil
            needsDisplay = true
        }
    }

    /// The highlighted block. Set it to show an existing area; a drag replaces it.
    var selection: GridRect? { didSet { needsDisplay = true } }

    var isEnabled = true {
        didSet {
            guard isEnabled != oldValue else { return }
            hovered = nil
            dragStart = nil
            selection = nil
        }
    }

    private var hovered: GridCell? { didSet { needsDisplay = true } }
    private var dragStart: GridCell?

    init(frame: NSRect, size: GridSize) {
        self.size = size
        super.init(frame: frame)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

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

    /// Dense grids get thinner gaps so their cells stay cell-shaped.
    private var gap: CGFloat { max(size.columns, size.rows) > 8 ? 2 : 4 }

    override func draw(_ dirtyRect: NSRect) {
        for row in 0..<size.rows {
            for column in 0..<size.columns {
                let cell = GridCell(column: column, row: row)
                let isHovered = cell == hovered && dragStart == nil
                Theme.text.withAlphaComponent(isHovered ? 0.18 : 0.07).setFill()
                let rect = GridRect(columns: column...column, rows: row...row).viewRect(in: bounds, gap: gap, size: size)
                Self.roundedRect(rect, radius: min(Self.cellRadius, rect.height * 0.3, rect.width * 0.3)).fill()
            }
        }

        guard let selection else { return }
        let shape = Self.roundedRect(selection.viewRect(in: bounds, gap: gap, size: size), radius: Self.selectionRadius)
        Theme.gold.setFill()
        shape.fill()

        NSGraphicsContext.saveGraphicsState()
        shape.addClip()
        NSColor.white.withAlphaComponent(0.55).setStroke()
        shape.lineWidth = 3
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
        GridCell.at(convert(event.locationInWindow, from: nil), in: bounds, size: size)
    }

    /// Small cells on a dense grid would otherwise get corners larger than half their size.
    private static func roundedRect(_ rect: CGRect, radius: CGFloat) -> NSBezierPath {
        let r = min(radius, rect.width / 2, rect.height / 2)
        return NSBezierPath(roundedRect: rect, xRadius: r, yRadius: r)
    }
}
