import AbraCore
import AppKit
import Carbon.HIToolbox

/// Shows the overlay on every screen, snaps the target window, and handles every way of closing it.
final class OverlayController {
    private let store: SettingsStore
    private var panels: [OverlayPanel] = []
    private var target: TargetWindow?
    private var mouseMonitor: Any?
    private var observers: [NSObjectProtocol] = []
    private var lastClose = Date.distantPast

    var isOpen: Bool { !panels.isEmpty }

    init(store: SettingsStore) {
        self.store = store
    }

    func open() {
        let screens = NSScreen.screens
        guard !isOpen, !screens.isEmpty else { return }

        let isTrusted = Permissions.isTrusted(prompt: false)
        // Read before any panel shows, so it is the app that was in front when the shortcut was pressed.
        let app = isTrusted ? TargetWindow.frontmostApp() : nil

        let grid = store.settings.overlayGrid
        let contents = screens.map { screen in
            let content = OverlayContentView(visibleFrame: screen.visibleFrame, gridSize: grid) { [weak self] in
                self?.close(refocus: true)
            }
            content.gridView.onSelect = { [weak self] rect in self?.snap(rect, grid: grid, on: screen) }
            return content
        }
        panels = zip(screens, contents).map { screen, content in
            let panel = OverlayPanel(screen: screen, content: content)
            panel.onKey = { [weak self] event in self?.handleKey(event) ?? false }
            panel.orderFrontRegardless()
            return panel
        }

        // Key before the AX reads below, which can take most of a second with a slow app. Keys typed meanwhile
        // then wait in Abra's queue until the target is known, instead of reaching that app.
        if let index = Self.screenIndexUnderMouse(in: screens) {
            panels[index].makeKey()
        }

        target = app.map(TargetWindow.capture)
        let header = HeaderContent.make(isTrusted: isTrusted, target: target)
        for content in contents {
            content.setHeader(header)
            content.isGridEnabled = isTrusted && target?.window != nil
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

    /// Hides the overlay. `refocus` gives focus back to the target window, for when the user didn't pick something else.
    func close(refocus: Bool = false) {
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
        if refocus { target?.focus() }
        target = nil
    }

    /// Closes the overlay and moves the target window to `rect` of `grid` on `screen`. Does nothing without a target window.
    func snap(_ rect: GridRect, grid: GridSize, on screen: NSScreen) {
        guard let target, target.window != nil else { return }
        close()
        let frame = { () -> CGRect? in
            // The screen list can be briefly empty, for example while a laptop lid closes.
            guard let primaryScreen = NSScreen.screens.first else { return nil }
            let cocoa = ScreenGeometry.snapFrame(for: rect, grid: grid, in: screen.visibleFrame)
            return ScreenGeometry.axFrame(fromCocoa: cocoa, primaryScreenHeight: primaryScreen.frame.height)
        }
        target.move(toAX: frame) { target.focus() }
    }

    func toggle() {
        if isOpen {
            close(refocus: true)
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
            close(refocus: true)
            return true
        }
        guard let preset = store.settings.preset(forKeyCode: event.keyCode) else { return false }
        let screens = NSScreen.screens
        if let index = Self.screenIndexUnderMouse(in: screens) {
            snap(preset.area, grid: preset.grid, on: screens[index])
        }
        return true
    }

    private static func screenIndexUnderMouse(in screens: [NSScreen]) -> Int? {
        ScreenGeometry.screenIndex(containing: NSEvent.mouseLocation, in: screens.map(\.frame))
            ?? screens.firstIndex(where: { $0.frame == NSScreen.main?.frame })
    }
}
