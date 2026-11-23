import AppKit

/// A borderless panel, centered on a screen's visible area, that takes key presses without activating Abra.
final class OverlayPanel: NSPanel {
    /// Called for key presses. Returns whether the key was handled.
    var onKey: ((NSEvent) -> Bool)?

    init(screen: NSScreen, content: NSView) {
        let size = content.frame.size
        let visible = screen.visibleFrame
        let frame = NSRect(
            x: (visible.midX - size.width / 2).rounded(),
            y: (visible.midY - size.height / 2).rounded(),
            width: size.width,
            height: size.height
        )
        // Non-activating so the target app stays active and keeps the menu bar and keyboard focus after
        // the overlay closes. Since macOS 14 a request to activate Abra could be refused anyway.
        super.init(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        level = .statusBar
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        hidesOnDeactivate = false
        backgroundColor = .clear
        isOpaque = false
        hasShadow = true
        contentView = content
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func keyDown(with event: NSEvent) {
        // No super call: unhandled keys would beep.
        _ = onKey?(event)
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        onKey?(event) ?? false
    }
}
