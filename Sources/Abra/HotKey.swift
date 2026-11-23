import Carbon.HIToolbox
import Foundation

enum AbraShortcut {
    // ⌥⌘D while Divvy is still in use; switch `modifiers` to `cmdKey` alone at switch-over.
    static let keyCode: UInt32 = 2
    static let modifiers = UInt32(cmdKey | optionKey)
}

/// A system-wide hotkey. Calls `handler` on the main thread and unregisters in `deinit`.
final class HotKey {
    private let handler: () -> Void
    private var eventHandler: EventHandlerRef?
    private var hotKeyRef: EventHotKeyRef?

    init(keyCode: UInt32, modifiers: UInt32, handler: @escaping () -> Void) {
        self.handler = handler

        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let installStatus = InstallEventHandler(
            GetApplicationEventTarget(),
            { _, _, userData in
                guard let userData else { return OSStatus(eventNotHandledErr) }
                let hotKey = Unmanaged<HotKey>.fromOpaque(userData).takeUnretainedValue()
                DispatchQueue.main.async { hotKey.handler() }
                return noErr
            },
            1,
            &eventType,
            Unmanaged.passUnretained(self).toOpaque(),
            &eventHandler
        )
        if installStatus != noErr {
            NSLog("Abra: InstallEventHandler failed: \(installStatus)")
        }

        let signature = "ABRA".utf8.reduce(OSType(0)) { $0 << 8 | OSType($1) }
        let registerStatus = RegisterEventHotKey(
            keyCode, modifiers, EventHotKeyID(signature: signature, id: 1), GetApplicationEventTarget(), 0, &hotKeyRef
        )
        if registerStatus != noErr {
            NSLog("Abra: RegisterEventHotKey failed: \(registerStatus)")
        }
    }

    deinit {
        if let hotKeyRef { UnregisterEventHotKey(hotKeyRef) }
        if let eventHandler { RemoveEventHandler(eventHandler) }
    }
}
