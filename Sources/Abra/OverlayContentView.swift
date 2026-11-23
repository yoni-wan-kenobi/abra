import AbraCore
import AppKit

/// The dark rounded overlay: header on top, grid area below, sized to the screen's aspect ratio.
final class OverlayContentView: NSView {
    private static let width: CGFloat = 440
    private static let padding: CGFloat = 14
    private static let headerHeight: CGFloat = 34
    private static let headerGap: CGFloat = 12
    private static let cornerRadius: CGFloat = 16

    let gridView: GridView
    private let onClose: () -> Void

    init(visibleFrame: CGRect, onClose: @escaping () -> Void) {
        self.onClose = onClose
        let innerWidth = Self.width - 2 * Self.padding
        let gridHeight = ScreenGeometry.gridHeight(forWidth: innerWidth, visibleFrame: visibleFrame)
        let gridTop = Self.padding + Self.headerHeight + Self.headerGap
        gridView = GridView(frame: NSRect(x: Self.padding, y: gridTop, width: innerWidth, height: gridHeight))
        super.init(frame: NSRect(x: 0, y: 0, width: Self.width, height: gridTop + gridHeight + Self.padding))

        appearance = NSAppearance(named: .darkAqua)
        wantsLayer = true
        layer?.cornerRadius = Self.cornerRadius
        layer?.borderWidth = 1
        layer?.borderColor = NSColor.white.withAlphaComponent(0.12).cgColor

        let background = NSVisualEffectView(frame: bounds)
        background.material = .hudWindow
        background.blendingMode = .behindWindow
        background.state = .active
        background.maskImage = Self.roundedMask(radius: Self.cornerRadius)
        addSubview(background)
        addSubview(gridView)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    /// Adds the header row. Called once, when the target window is known.
    func setHeader(_ header: HeaderContent) {
        let frame = NSRect(x: Self.padding, y: Self.padding, width: Self.width - 2 * Self.padding, height: Self.headerHeight)
        addSubview(HeaderView(frame: frame, content: header, onClose: onClose))
    }

    override var isFlipped: Bool { true }

    /// A stretchable rounded-rect mask, so the blur and the window shadow get rounded corners.
    private static func roundedMask(radius: CGFloat) -> NSImage {
        let edge = radius * 2 + 1
        let image = NSImage(size: NSSize(width: edge, height: edge), flipped: false) { rect in
            NSColor.black.setFill()
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
            return true
        }
        image.capInsets = NSEdgeInsets(top: radius, left: radius, bottom: radius, right: radius)
        image.resizingMode = .stretch
        return image
    }
}
