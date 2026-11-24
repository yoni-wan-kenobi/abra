import AppKit

/// Menu bar icon. Left click calls `onToggle`; right click or Control-click shows a menu with Settings and Quit.
final class StatusItemController: NSObject {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let onToggle: () -> Void
    private let onSettings: () -> Void

    init(onToggle: @escaping () -> Void, onSettings: @escaping () -> Void) {
        self.onToggle = onToggle
        self.onSettings = onSettings
        super.init()
        guard let button = statusItem.button else { return }
        // The drawn grid icon stands in when Abra runs outside its app bundle, as with `swift run`.
        button.image = Bundle.main.image(forResource: "MenuBarIcon") ?? Self.makeIcon()
        button.target = self
        button.action = #selector(clicked)
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }

    @objc private func clicked() {
        let event = NSApp.currentEvent
        let isControlClick = event?.type == .leftMouseUp && event?.modifierFlags.contains(.control) == true
        if event?.type == .rightMouseUp || isControlClick {
            showMenu()
        } else {
            onToggle()
        }
    }

    @objc private func settingsClicked() {
        onSettings()
    }

    private func showMenu() {
        guard let button = statusItem.button else { return }
        let menu = NSMenu()
        menu.addItem(withTitle: "Settings…", action: #selector(settingsClicked), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Abra", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")
        // Popped up per click: a menu attached to the status item would also open on left click.
        // The button is flipped, so maxY is its bottom edge.
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.maxY), in: button)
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
