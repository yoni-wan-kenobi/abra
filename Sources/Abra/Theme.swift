import AppKit

/// Abra's colors. The overlay is always dark, so there is one set.
enum Theme {
    static let gold = NSColor(hex: 0xF2C14E)
    static let panel = NSColor(hex: 0x1E1A15)
    static let text = NSColor(hex: 0xF5EFE6)
    static let mutedText = text.withAlphaComponent(0.6)
}

private extension NSColor {
    convenience init(hex: UInt32) {
        self.init(
            srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}
