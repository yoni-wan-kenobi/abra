import ServiceManagement

enum LoginItem {
    /// Registers the app to launch at login if it isn't already.
    static func ensureRegistered() {
        guard SMAppService.mainApp.status != .enabled else { return }
        do {
            try SMAppService.mainApp.register()
        } catch {
            NSLog("Abra: login item registration failed: \(error)")
        }
    }
}
