import AbraCore
import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let store = SettingsStore()
    private lazy var overlayController = OverlayController(store: store)
    private var statusItemController: StatusItemController?
    private var hotKey: AbraHotKey?
    private var settingsWindowController: SettingsWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        _ = Permissions.isTrusted(prompt: true)
        let controller = overlayController
        let hotKey = AbraHotKey(store: store) { controller.toggle() }
        self.hotKey = hotKey
        statusItemController = StatusItemController(onToggle: controller.toggle) { [weak self] in self?.showSettings() }
        LoginItem.ensureRegistered()
        if !hotKey.registerSaved() {
            let label = KeyNames.label(for: store.settings.shortcut)
            showSettings(message: "macOS wouldn't register \(label). Record a different shortcut.")
        }
    }

    private func showSettings(message: String? = nil) {
        guard let hotKey else { return }
        let settings = settingsWindowController ?? SettingsWindowController(store: store, hotKey: hotKey)
        settingsWindowController = settings
        settings.show(message: message)
    }
}
