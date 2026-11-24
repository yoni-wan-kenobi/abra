import AppKit

/// A darker, slightly recessed area, like the one the overlay's grid sits in.
final class TrayView: NSView {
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
