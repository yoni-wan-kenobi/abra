import AppKit

/// Menu bar icon. Left click calls `onToggle`; right click shows a Quit menu.
final class StatusItemController: NSObject {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let onToggle: () -> Void

    init(onToggle: @escaping () -> Void) {
        self.onToggle = onToggle
        super.init()
        guard let button = statusItem.button else { return }
        button.image = Self.makeIcon()
        button.target = self
        button.action = #selector(clicked)
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }

    @objc private func clicked() {
        if NSApp.currentEvent?.type == .rightMouseUp {
            let menu = NSMenu()
            menu.addItem(withTitle: "Quit Abra", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")
            // A permanently attached menu would also open on left click.
            statusItem.menu = menu
            statusItem.button?.performClick(nil)
            statusItem.menu = nil
        } else {
            onToggle()
        }
    }

    private static func makeIcon() -> NSImage {
        let image = NSImage(size: NSSize(width: 16, height: 12), flipped: false) { _ in
            NSColor.black.setStroke()
            let outline = NSBezierPath(roundedRect: NSRect(x: 0.7, y: 0.7, width: 14.6, height: 10.6), xRadius: 2, yRadius: 2)
            outline.lineWidth = 1.4
            outline.stroke()
            for x in [5.6, 10.4] {
                let divider = NSBezierPath()
                divider.move(to: NSPoint(x: x, y: 0.7))
                divider.line(to: NSPoint(x: x, y: 11.3))
                divider.lineWidth = 1.4
                divider.stroke()
            }
            return true
        }
        image.isTemplate = true
        return image
    }
}
