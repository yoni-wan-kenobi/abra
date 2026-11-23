import AppKit
import ApplicationServices

/// The app and window the overlay acts on, captured when it opens.
struct TargetWindow {
    let app: NSRunningApplication
    let window: AXUIElement?
    let title: String

    /// The frontmost app and its focused (or main) window. Nil when no app is frontmost or Abra is.
    static func captureFrontmost() -> TargetWindow? {
        guard let app = NSWorkspace.shared.frontmostApplication,
              app.processIdentifier != ProcessInfo.processInfo.processIdentifier else { return nil }
        let appElement = AXUIElementCreateApplication(app.processIdentifier)
        // A hung app would otherwise block Abra's main thread while AX waits for it.
        AXUIElementSetMessagingTimeout(appElement, 0.25)
        let window = element(kAXFocusedWindowAttribute, of: appElement) ?? element(kAXMainWindowAttribute, of: appElement)
        let title = window.flatMap { attribute(kAXTitleAttribute, of: $0) as? String } ?? ""
        return TargetWindow(app: app, window: window, title: title)
    }

    private static func attribute(_ name: String, of element: AXUIElement) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else { return nil }
        return value
    }

    private static func element(_ name: String, of element: AXUIElement) -> AXUIElement? {
        guard let value = attribute(name, of: element), CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        return (value as! AXUIElement)
    }
}
