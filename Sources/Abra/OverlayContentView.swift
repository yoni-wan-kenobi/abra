import AbraCore
import AppKit

/// The dark rounded overlay: header on top, grid in a tray below, sized to the screen's aspect ratio.
final class OverlayContentView: NSView {
    private static let width: CGFloat = 440
    private static let padding: CGFloat = 12
    private static let headerInset = NSEdgeInsets(top: 2, left: 4, bottom: 12, right: 4)
    private static let headerHeight: CGFloat = 34
    private static let headerGap: CGFloat = 12
    private static let trayPadding: CGFloat = 8
    private static let trayRadius: CGFloat = 12
    private static let cornerRadius: CGFloat = 18

    let gridView: GridView
    private let tray: TrayView
    private let onClose: () -> Void

    /// Whether the grid takes drags. A disabled grid fades, since dragging on it does nothing.
    var isGridEnabled = true {
        didSet {
            gridView.isEnabled = isGridEnabled
            tray.alphaValue = isGridEnabled ? 1 : 0.4
        }
    }

    init(visibleFrame: CGRect, onClose: @escaping () -> Void) {
        self.onClose = onClose
        let innerWidth = Self.width - 2 * Self.padding
        let dividerY = Self.padding + Self.headerInset.top + Self.headerHeight + Self.headerInset.bottom
        let trayTop = dividerY + 1 + Self.headerGap
        let gridWidth = innerWidth - 2 * Self.trayPadding
        let gridHeight = ScreenGeometry.gridHeight(forWidth: gridWidth, visibleFrame: visibleFrame)
        let trayHeight = gridHeight + 2 * Self.trayPadding
        gridView = GridView(frame: NSRect(x: Self.trayPadding, y: Self.trayPadding, width: gridWidth, height: gridHeight))
        tray = TrayView(frame: NSRect(x: Self.padding, y: trayTop, width: innerWidth, height: trayHeight), radius: Self.trayRadius)
        super.init(frame: NSRect(x: 0, y: 0, width: Self.width, height: trayTop + trayHeight + Self.padding))

        appearance = NSAppearance(named: .darkAqua)
        wantsLayer = true
        layer?.cornerRadius = Self.cornerRadius
        layer?.borderWidth = 1
        layer?.borderColor = Theme.gold.withAlphaComponent(0.38).cgColor

        let background = NSVisualEffectView(frame: bounds)
        background.material = .hudWindow
        background.blendingMode = .behindWindow
        background.state = .active
        background.maskImage = Self.roundedMask(radius: Self.cornerRadius)
        addSubview(background)

        let tint = Self.layerView(frame: bounds, color: Theme.panel.withAlphaComponent(0.75))
        tint.layer?.cornerRadius = Self.cornerRadius
        addSubview(tint)

        // A faint highlight along the top inside edge, stopping where the corners start to curve.
        addSubview(Self.layerView(
            frame: NSRect(x: Self.cornerRadius, y: 1, width: Self.width - 2 * Self.cornerRadius, height: 1),
            color: NSColor.white.withAlphaComponent(0.08)
        ))
        addSubview(Self.layerView(
            frame: NSRect(x: Self.padding, y: dividerY, width: innerWidth, height: 1),
            color: Theme.text.withAlphaComponent(0.09)
        ))

        tray.addSubview(gridView)
        addSubview(tray)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    /// Adds the header row. Called once, when the target window is known.
    func setHeader(_ header: HeaderContent) {
        let frame = NSRect(
            x: Self.padding + Self.headerInset.left,
            y: Self.padding + Self.headerInset.top,
            width: Self.width - 2 * Self.padding - Self.headerInset.left - Self.headerInset.right,
            height: Self.headerHeight
        )
        addSubview(HeaderView(frame: frame, content: header, onClose: onClose))
    }

    override var isFlipped: Bool { true }

    private static func layerView(frame: NSRect, color: NSColor) -> NSView {
        let view = NSView(frame: frame)
        view.wantsLayer = true
        view.layer?.backgroundColor = color.cgColor
        return view
    }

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

/// The darker, slightly recessed area the grid sits in.
private final class TrayView: NSView {
    init(frame: NSRect, radius: CGFloat) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.backgroundColor = NSColor.black.withAlphaComponent(0.28).cgColor
        layer?.cornerRadius = radius
        layer?.masksToBounds = true

        // An inner shadow: a filled ring around the tray casts its shadow inward, and the corner mask hides the ring.
        let ring = CGMutablePath()
        ring.addRect(bounds.insetBy(dx: -10, dy: -10))
        ring.addRoundedRect(in: bounds, cornerWidth: radius, cornerHeight: radius)
        let shadow = CAShapeLayer()
        shadow.path = ring
        shadow.fillRule = .evenOdd
        shadow.fillColor = NSColor.black.cgColor
        shadow.shadowColor = NSColor.black.cgColor
        shadow.shadowOpacity = 0.45
        shadow.shadowRadius = 1.5
        shadow.shadowOffset = CGSize(width: 0, height: -1)
        layer?.addSublayer(shadow)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }
}
