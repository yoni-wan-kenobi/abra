import AbraCore
import AppKit
import Carbon.HIToolbox

/// Shows the overlay on every screen and handles every way of closing it.
final class OverlayController {
    private var panels: [OverlayPanel] = []
    private var mouseMonitor: Any?
    private var observers: [NSObjectProtocol] = []
    private var lastClose = Date.distantPast

    var isOpen: Bool { !panels.isEmpty }

    func open() {
        let screens = NSScreen.screens
        guard !isOpen, !screens.isEmpty else { return }

        let isTrusted = Permissions.isTrusted(prompt: false)
        let target = isTrusted ? TargetWindow.captureFrontmost() : nil
        let header = HeaderContent.make(isTrusted: isTrusted, target: target)

        panels = screens.map { screen in
            let content = OverlayContentView(visibleFrame: screen.visibleFrame, header: header) { [weak self] in
                self?.close()
            }
            content.gridView.isEnabled = isTrusted && target?.window != nil
            content.gridView.onSelect = { [weak self] _ in self?.close() }
            let panel = OverlayPanel(screen: screen, content: content)
            panel.onKey = { [weak self] event in self?.handleKey(event) ?? false }
            panel.orderFrontRegardless()
            return panel
        }

        let mouseScreen = ScreenGeometry.screenIndex(containing: NSEvent.mouseLocation, in: screens.map(\.frame))
        if let index = mouseScreen ?? screens.firstIndex(where: { $0.frame == NSScreen.main?.frame }) {
            panels[index].makeKey()
        }

        mouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]) {
            [weak self] _ in self?.close()
        }
        let center = NotificationCenter.default
        observers = panels.map { panel in
            center.addObserver(forName: NSWindow.didResignKeyNotification, object: panel, queue: .main) { [weak self] _ in
                // Key may be moving to another overlay panel, which only becomes key after this notification.
                DispatchQueue.main.async { self?.closeIfNoPanelIsKey() }
            }
        }
        observers.append(
            center.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) {
                [weak self] _ in self?.close()
            }
        )
    }

    func close() {
        guard isOpen else { return }
        observers.forEach { NotificationCenter.default.removeObserver($0) }
        observers = []
        if let mouseMonitor { NSEvent.removeMonitor(mouseMonitor) }
        mouseMonitor = nil
        let closing = panels
        panels = []
        closing.forEach { $0.orderOut(nil) }
        lastClose = Date()
        // close() can run inside one of these panels' own event handling (Esc, ✕), so free them after it returns.
        DispatchQueue.main.async { withExtendedLifetime(closing) {} }
    }

    func toggle() {
        if isOpen {
            close()
            return
        }
        // A click on the menu bar icon can close the overlay through resign-key just before it lands here.
        // Without this check, that same click would reopen it.
        guard Date().timeIntervalSince(lastClose) >= 0.3 else { return }
        open()
    }

    private func closeIfNoPanelIsKey() {
        guard isOpen, !panels.contains(where: \.isKeyWindow) else { return }
        close()
    }

    private func handleKey(_ event: NSEvent) -> Bool {
        if event.keyCode == UInt16(kVK_Escape) {
            close()
            return true
        }
        return Preset(keyCode: event.keyCode) != nil
    }
}
