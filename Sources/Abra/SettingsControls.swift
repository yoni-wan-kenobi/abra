import AbraCore
import AppKit

/// A flat rounded button in Abra's colors that brightens on hover.
final class AbraButton: NSButton {
    var label: String { didSet { update() } }

    override var isEnabled: Bool { didSet { update() } }

    private var isHovered = false { didSet { update() } }

    init(label: String) {
        self.label = label
        super.init(frame: .zero)
        isBordered = false
        focusRingType = .none
        refusesFirstResponder = true
        wantsLayer = true
        layer?.cornerRadius = 6
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
        update()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseEntered(with event: NSEvent) { isHovered = true }

    override func mouseExited(with event: NSEvent) { isHovered = false }

    private func update() {
        layer?.backgroundColor = Theme.text.withAlphaComponent(isHovered && isEnabled ? 0.2 : 0.1).cgColor
        alphaValue = isEnabled ? 1 : 0.4
        attributedTitle = NSAttributedString(string: label, attributes: [
            .foregroundColor: Theme.text,
            .font: NSFont.systemFont(ofSize: 12.5, weight: .medium),
        ])
    }
}

/// Shows a recorded key or shortcut in gold, with a brighter edge while recording.
final class KeyField: NSView {
    var text = "" { didSet { needsDisplay = true } }
    var isRecording = false { didSet { needsDisplay = true } }

    override func draw(_ dirtyRect: NSRect) {
        let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: 6, yRadius: 6)
        NSColor.black.withAlphaComponent(0.3).setFill()
        path.fill()
        Theme.gold.withAlphaComponent(isRecording ? 1 : 0.45).setStroke()
        path.lineWidth = 1
        path.stroke()

        let attributes: [NSAttributedString.Key: Any] = [
            .foregroundColor: isRecording ? Theme.mutedText : Theme.gold,
            .font: isRecording ? NSFont.systemFont(ofSize: 12) : NSFont.systemFont(ofSize: 13, weight: .semibold),
        ]
        let size = text.size(withAttributes: attributes)
        text.draw(at: NSPoint(x: bounds.midX - size.width / 2, y: bounds.midY - size.height / 2), withAttributes: attributes)
    }
}

/// The preset list: each row shows the key, a picture of the area, and the grid size.
final class PresetListView: NSView {
    private static let rowHeight: CGFloat = 30
    private static let inset: CGFloat = 4

    var presets: [Preset] = [] {
        didSet {
            updateHeight()
            needsDisplay = true
        }
    }

    var selectedID: UUID? { didSet { needsDisplay = true } }
    var onSelect: ((UUID) -> Void)?

    override var isFlipped: Bool { true }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    /// Grows to fit every row, and never shrinks below the visible area so clicks below the last row still land here.
    func updateHeight() {
        let rowsHeight = CGFloat(presets.count) * Self.rowHeight + 2 * Self.inset
        setFrameSize(NSSize(width: frame.width, height: max(rowsHeight, enclosingScrollView?.contentSize.height ?? 0)))
    }

    func scrollToSelection() {
        guard let index = presets.firstIndex(where: { $0.id == selectedID }) else { return }
        scrollToVisible(rowRect(index))
    }

    override func draw(_ dirtyRect: NSRect) {
        for (index, preset) in presets.enumerated() {
            drawRow(preset, in: rowRect(index), isSelected: preset.id == selectedID)
        }
    }

    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        let index = Int(floor((point.y - Self.inset) / Self.rowHeight))
        guard presets.indices.contains(index) else { return }
        onSelect?(presets[index].id)
    }

    private func rowRect(_ index: Int) -> NSRect {
        NSRect(x: Self.inset, y: Self.inset + CGFloat(index) * Self.rowHeight, width: bounds.width - 2 * Self.inset, height: Self.rowHeight - 2)
    }

    private func drawRow(_ preset: Preset, in row: NSRect, isSelected: Bool) {
        if isSelected {
            let background = NSBezierPath(roundedRect: row.insetBy(dx: 0.5, dy: 0.5), xRadius: 5, yRadius: 5)
            Theme.gold.withAlphaComponent(0.16).setFill()
            background.fill()
            Theme.gold.withAlphaComponent(0.5).setStroke()
            background.stroke()
        }

        let label = preset.keyCode.map { KeyNames.label(for: $0) } ?? "–"
        let capAttributes: [NSAttributedString.Key: Any] = [
            .foregroundColor: isSelected ? Theme.panel : Theme.text,
            .font: NSFont.systemFont(ofSize: 11.5, weight: .semibold),
        ]
        let labelSize = label.size(withAttributes: capAttributes)
        let cap = NSRect(x: row.minX + 6, y: row.midY - 10, width: max(20, ceil(labelSize.width) + 10), height: 20)
        (isSelected ? Theme.gold : Theme.text.withAlphaComponent(0.1)).setFill()
        NSBezierPath(roundedRect: cap, xRadius: 5, yRadius: 5).fill()
        label.draw(at: NSPoint(x: cap.midX - labelSize.width / 2, y: cap.midY - labelSize.height / 2), withAttributes: capAttributes)

        let thumb = NSRect(x: max(row.minX + 38, cap.maxX + 8), y: row.midY - 12.5, width: 40, height: 25)
        Theme.text.withAlphaComponent(0.08).setFill()
        NSBezierPath(roundedRect: thumb, xRadius: 3, yRadius: 3).fill()
        let unit = preset.area.unitRect(in: preset.grid)
        let area = NSRect(
            x: thumb.minX + unit.minX * thumb.width,
            y: thumb.minY + unit.minY * thumb.height,
            width: unit.width * thumb.width,
            height: unit.height * thumb.height
        )
        Theme.gold.setFill()
        NSBezierPath(roundedRect: area, xRadius: 2, yRadius: 2).fill()

        let sizeText = "\(preset.grid.columns)×\(preset.grid.rows)"
        let sizeAttributes: [NSAttributedString.Key: Any] = [.foregroundColor: Theme.mutedText, .font: NSFont.systemFont(ofSize: 11)]
        let textSize = sizeText.size(withAttributes: sizeAttributes)
        sizeText.draw(at: NSPoint(x: row.maxX - 8 - textSize.width, y: row.midY - textSize.height / 2), withAttributes: sizeAttributes)
    }
}

/// A view with a top-left origin, for laying out by hand from the top down.
final class FlippedView: NSView {
    override var isFlipped: Bool { true }
}
