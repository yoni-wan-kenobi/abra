import AbraCore
import Carbon.HIToolbox
import Foundation

/// A system-wide hotkey. Calls `handler` on the main thread and unregisters in `deinit`.
final class HotKey {
    private static var nextID: UInt32 = 1

    private let id: UInt32
    private let handler: () -> Void
    private var eventHandler: EventHandlerRef?
    private var hotKeyRef: EventHotKeyRef?

    /// Nil if macOS refuses the registration.
    init?(shortcut: Shortcut, handler: @escaping () -> Void) {
        id = Self.nextID
        Self.nextID += 1
        self.handler = handler

        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let installStatus = InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, userData in
                guard let event, let userData else { return OSStatus(eventNotHandledErr) }
                let hotKey = Unmanaged<HotKey>.fromOpaque(userData).takeUnretainedValue()
                var pressed = EventHotKeyID()
                let status = GetEventParameter(
                    event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                    nil, MemoryLayout<EventHotKeyID>.size, nil, &pressed
                )
                // Every HotKey's handler sees every hotkey press, so each one only claims its own.
                guard status == noErr, pressed.id == hotKey.id else { return OSStatus(eventNotHandledErr) }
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
            return nil
        }

        let signature = "ABRA".utf8.reduce(OSType(0)) { $0 << 8 | OSType($1) }
        let registerStatus = RegisterEventHotKey(
            UInt32(shortcut.keyCode), Self.carbonModifiers(shortcut.modifiers), EventHotKeyID(signature: signature, id: id),
            GetApplicationEventTarget(), 0, &hotKeyRef
        )
        if registerStatus != noErr {
            NSLog("Abra: RegisterEventHotKey failed: \(registerStatus)")
            return nil
        }
    }

    deinit {
        if let hotKeyRef { UnregisterEventHotKey(hotKeyRef) }
        if let eventHandler { RemoveEventHandler(eventHandler) }
    }

    private static func carbonModifiers(_ modifiers: Shortcut.Modifiers) -> UInt32 {
        var flags = 0
        if modifiers.contains(.command) { flags |= cmdKey }
        if modifiers.contains(.option) { flags |= optionKey }
        if modifiers.contains(.control) { flags |= controlKey }
        if modifiers.contains(.shift) { flags |= shiftKey }
        return UInt32(flags)
    }
}

/// The Abra shortcut: registers the saved one, and swaps it when Settings records a new one.
final class AbraHotKey {
    private let store: SettingsStore
    private let action: () -> Void
    private var hotKey: HotKey?

    init(store: SettingsStore, action: @escaping () -> Void) {
        self.store = store
        self.action = action
    }

    /// Registers the saved shortcut. Returns false if macOS refused it.
    @discardableResult
    func registerSaved() -> Bool {
        hotKey = nil
        hotKey = HotKey(shortcut: store.settings.shortcut, handler: action)
        return hotKey != nil
    }

    /// Unregisters the shortcut, so pressing it while Settings records a new one doesn't open the overlay.
    func suspend() {
        hotKey = nil
    }

    /// Registers `shortcut` and saves it. If macOS refuses it, re-registers the saved one and returns false.
    func change(to shortcut: Shortcut) -> Bool {
        hotKey = nil
        guard let new = HotKey(shortcut: shortcut, handler: action) else {
            registerSaved()
            return false
        }
        hotKey = new
        store.update { $0.shortcut = shortcut }
        return true
    }
}
