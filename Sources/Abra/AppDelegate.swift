import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let overlayController = OverlayController()
    private var statusItemController: StatusItemController?
    private var hotKey: HotKey?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        _ = Permissions.isTrusted(prompt: true)
        let controller = overlayController
        statusItemController = StatusItemController(onToggle: controller.toggle)
        hotKey = HotKey(keyCode: AbraShortcut.keyCode, modifiers: AbraShortcut.modifiers) { controller.toggle() }
        LoginItem.ensureRegistered()
    }
}
