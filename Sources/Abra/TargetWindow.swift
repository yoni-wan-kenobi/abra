import AppKit
import ApplicationServices

/// The app and window the overlay acts on, captured when it opens.
struct TargetWindow {
    let app: NSRunningApplication
    let window: AXUIElement?
    let title: String

    /// The frontmost app. Nil when no app is frontmost or Abra is.
    static func frontmostApp() -> NSRunningApplication? {
        guard let app = NSWorkspace.shared.frontmostApplication,
              app.processIdentifier != ProcessInfo.processInfo.processIdentifier else { return nil }
        return app
    }

    /// `app` and its focused (or main) window.
    static func capture(_ app: NSRunningApplication) -> TargetWindow {
        let appElement = applicationElement(for: app)
        let window = element(kAXFocusedWindowAttribute, of: appElement) ?? element(kAXMainWindowAttribute, of: appElement)
        // The timeout is per element, so the window needs its own.
        if let window { AXUIElementSetMessagingTimeout(window, messagingTimeout) }
        let title = window.flatMap { attribute(kAXTitleAttribute, of: $0) as? String } ?? ""
        return TargetWindow(app: app, window: window, title: title)
    }

    // A hung app would otherwise block Abra's main thread while AX waits for it.
    private static let messagingTimeout: Float = 0.25

    private static func applicationElement(for app: NSRunningApplication) -> AXUIElement {
        let element = AXUIElementCreateApplication(app.processIdentifier)
        AXUIElementSetMessagingTimeout(element, messagingTimeout)
        return element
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

extension TargetWindow {
    private static let fullScreenAttribute = "AXFullScreen"
    private static let enhancedUIAttribute = "AXEnhancedUserInterface"

    /// Moves and resizes the window to the frame `frame` returns (Accessibility coordinates), taking it out of
    /// full screen first. `frame` runs on the main queue right before the move, since leaving full screen can
    /// change the screen's visible area; nil leaves the window where it is. AX errors are ignored.
    /// `completion` always runs, on the main queue.
    func move(toAX frame: @escaping () -> CGRect?, completion: @escaping () -> Void) {
        guard let window else {
            DispatchQueue.main.async(execute: completion)
            return
        }
        guard Self.attribute(Self.fullScreenAttribute, of: window) as? Bool == true else {
            if let frame = frame() { setFrame(frame, of: window) }
            DispatchQueue.main.async(execute: completion)
            return
        }
        AXUIElementSetAttributeValue(window, Self.fullScreenAttribute as CFString, kCFBooleanFalse)
        Self.waitForFullScreenExit(of: window, until: .now() + 2) {
            if let frame = frame() { setFrame(frame, of: window) }
            completion()
        }
    }

    /// Brings the app forward and raises the window.
    func focus() {
        if !app.isActive { app.activate() }
        if let window { AXUIElementPerformAction(window, kAXRaiseAction as CFString) }
    }

    private static func waitForFullScreenExit(
        of window: AXUIElement, until deadline: DispatchTime, then action: @escaping () -> Void
    ) {
        if attribute(fullScreenAttribute, of: window) as? Bool == false || DispatchTime.now() >= deadline {
            // The exit animation keeps running after the attribute reads false.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8, execute: action)
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            waitForFullScreenExit(of: window, until: deadline, then: action)
        }
    }

    private func setFrame(_ frame: CGRect, of window: AXUIElement) {
        var size = frame.size
        var position = frame.origin
        guard let sizeValue = AXValueCreate(.cgSize, &size),
              let positionValue = AXValueCreate(.cgPoint, &position) else { return }

        let appElement = Self.applicationElement(for: app)
        // With enhanced UI on, some apps (Chrome) animate the resize and end up in the wrong spot.
        let wasEnhanced = Self.attribute(Self.enhancedUIAttribute, of: appElement) as? Bool == true
        if wasEnhanced { AXUIElementSetAttributeValue(appElement, Self.enhancedUIAttribute as CFString, kCFBooleanFalse) }

        // Size before the move so the window fits where it lands, and again after it, since the first set is
        // clamped to the screen the window started on.
        AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, sizeValue)
        AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, positionValue)
        AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, sizeValue)

        if wasEnhanced { AXUIElementSetAttributeValue(appElement, Self.enhancedUIAttribute as CFString, kCFBooleanTrue) }
    }
}
