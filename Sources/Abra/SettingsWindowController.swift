import AbraCore
import AppKit
import Carbon.HIToolbox

/// The Settings window: the Abra shortcut, the overlay's grid size, and the preset list and editor.
/// Every change is saved as soon as it's made.
final class SettingsWindowController: NSObject, NSWindowDelegate {
    private enum Recording: Equatable {
        case shortcut
        case presetKey(UUID)
    }

    private static let width: CGFloat = 560
    private static let margin: CGFloat = 18
    private static let rowHeight: CGFloat = 40
    private static let controlHeight: CGFloat = 24
    private static let listWidth: CGFloat = 168
    private static let editorPadding: CGFloat = 14
    private static let listBarHeight: CGFloat = 26

    private let store: SettingsStore
    private let hotKey: AbraHotKey
    private let window: SettingsWindow

    private let shortcutField = KeyField()
    private let shortcutButton = AbraButton(label: "Record")
    private let overlayColumns = SettingsWindowController.gridPopup()
    private let overlayRows = SettingsWindowController.gridPopup()
    private let messageLabel = SettingsWindowController.label("", size: 12, color: Theme.gold)

    private let listView = PresetListView()
    private let addButton = AbraButton(label: "+")
    private let removeButton = AbraButton(label: "−")

    private let presetColumns = SettingsWindowController.gridPopup()
    private let presetRows = SettingsWindowController.gridPopup()
    private let gridView: GridView
    private let keyField = KeyField()
    private let keyButton = AbraButton(label: "Record")
    private let emptyLabel = SettingsWindowController.label("No presets. Click + to add one.", size: 13, color: Theme.mutedText)
    private var editorViews: [NSView] = []

    private var selectedID: UUID?
    private var recording: Recording?
    private var keyMonitor: Any?

    init(store: SettingsStore, hotKey: AbraHotKey) {
        self.store = store
        self.hotKey = hotKey

        let editorX = Self.margin + Self.listWidth + 1
        let editorWidth = Self.width - Self.margin - editorX
        let gridWidth = editorWidth - 2 * Self.editorPadding - 16
        let screenFrame = NSScreen.main?.visibleFrame ?? CGRect(x: 0, y: 0, width: 16, height: 10)
        let gridHeight = ScreenGeometry.gridHeight(forWidth: gridWidth, visibleFrame: screenFrame)
        gridView = GridView(frame: NSRect(x: 8, y: 8, width: gridWidth, height: gridHeight), size: .standard)

        let generalTop: CGFloat = 14
        let generalHeight = 2 * Self.rowHeight + 1
        let messageTop = generalTop + generalHeight + 6
        let presetsTitleTop = messageTop + 22
        let presetsTop = presetsTitleTop + 24
        let gridTrayTop = Self.editorPadding + Self.controlHeight + 10
        let gridTrayHeight = gridHeight + 16
        let keyRowTop = gridTrayTop + gridTrayHeight + 10
        let hintTop = keyRowTop + Self.controlHeight + 8
        let presetsHeight = hintTop + 16 + Self.editorPadding
        let height = presetsTop + presetsHeight + Self.margin

        window = SettingsWindow(
            contentRect: NSRect(x: 0, y: 0, width: Self.width, height: height),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        super.init()

        window.title = "Abra Settings"
        window.titlebarAppearsTransparent = true
        window.backgroundColor = Theme.panel
        window.appearance = NSAppearance(named: .darkAqua)
        window.isReleasedWhenClosed = false
        window.delegate = self

        let root = FlippedView(frame: NSRect(x: 0, y: 0, width: Self.width, height: height))
        window.contentView = root
        let innerWidth = Self.width - 2 * Self.margin

        // Abra shortcut and overlay grid.
        root.addSubview(TrayView(frame: NSRect(x: Self.margin, y: generalTop, width: innerWidth, height: generalHeight), radius: 10))
        root.addSubview(Self.line(NSRect(x: Self.margin + 12, y: generalTop + Self.rowHeight, width: innerWidth - 24, height: 1)))
        let rightEdge = Self.width - Self.margin - 12
        let shortcutRowY = generalTop + (Self.rowHeight - Self.controlHeight) / 2
        let gridRowY = shortcutRowY + Self.rowHeight + 1
        Self.place(Self.label("Abra shortcut", size: 13, color: Theme.text), in: root, x: Self.margin + 12, centeredOn: shortcutRowY)
        Self.place(Self.label("Overlay grid", size: 13, color: Theme.text), in: root, x: Self.margin + 12, centeredOn: gridRowY)
        shortcutButton.frame = NSRect(x: rightEdge - 76, y: shortcutRowY, width: 76, height: Self.controlHeight)
        shortcutField.frame = NSRect(x: shortcutButton.frame.minX - 8 - 110, y: shortcutRowY, width: 110, height: Self.controlHeight)
        root.addSubview(shortcutField)
        root.addSubview(shortcutButton)
        _ = Self.layOutGridPickers(columns: overlayColumns, rows: overlayRows, endingAt: rightEdge, y: gridRowY, in: root, showsWords: true)
        messageLabel.frame = NSRect(x: Self.margin + 2, y: messageTop, width: innerWidth - 4, height: 16)
        root.addSubview(messageLabel)

        // Presets: list on the left, editor on the right.
        let presetsTitle = Self.label("Presets", size: 13, color: Theme.text, weight: .semibold)
        presetsTitle.frame.origin = NSPoint(x: Self.margin + 2, y: presetsTitleTop)
        presetsTitle.sizeToFit()
        root.addSubview(presetsTitle)
        root.addSubview(TrayView(frame: NSRect(x: Self.margin, y: presetsTop, width: innerWidth, height: presetsHeight), radius: 10))
        root.addSubview(Self.line(NSRect(x: editorX - 1, y: presetsTop, width: 1, height: presetsHeight)))
        let barTop = presetsTop + presetsHeight - Self.listBarHeight
        root.addSubview(Self.line(NSRect(x: Self.margin, y: barTop, width: Self.listWidth, height: 1)))

        let scrollView = NSScrollView(frame: NSRect(x: Self.margin, y: presetsTop, width: Self.listWidth, height: barTop - presetsTop))
        scrollView.drawsBackground = false
        scrollView.hasVerticalScroller = true
        scrollView.autohidesScrollers = true
        scrollView.scrollerStyle = .overlay
        scrollView.borderType = .noBorder
        listView.frame = NSRect(x: 0, y: 0, width: scrollView.contentSize.width, height: scrollView.contentSize.height)
        scrollView.documentView = listView
        root.addSubview(scrollView)
        addButton.frame = NSRect(x: Self.margin + 4, y: barTop + 3, width: 24, height: 20)
        removeButton.frame = NSRect(x: addButton.frame.maxX + 4, y: barTop + 3, width: 24, height: 20)
        root.addSubview(addButton)
        root.addSubview(removeButton)

        let editorLeft = editorX + Self.editorPadding
        let presetGridRowY = presetsTop + Self.editorPadding
        let gridLabel = Self.label("Grid", size: 13, color: Theme.text)
        Self.place(gridLabel, in: root, x: editorLeft, centeredOn: presetGridRowY)
        let pickersEnd = editorLeft + 40 + 60 + 22 + 60
        let pickerLabels = Self.layOutGridPickers(
            columns: presetColumns, rows: presetRows, endingAt: pickersEnd, y: presetGridRowY, in: root, showsWords: false
        )
        let gridTray = TrayView(
            frame: NSRect(x: editorLeft, y: presetsTop + gridTrayTop, width: gridWidth + 16, height: gridTrayHeight), radius: 12
        )
        gridTray.addSubview(gridView)
        root.addSubview(gridTray)
        let keyRowY = presetsTop + keyRowTop
        let keyLabel = Self.label("Key", size: 13, color: Theme.text)
        Self.place(keyLabel, in: root, x: editorLeft, centeredOn: keyRowY)
        keyField.frame = NSRect(x: editorLeft + 40, y: keyRowY, width: 96, height: Self.controlHeight)
        keyButton.frame = NSRect(x: keyField.frame.maxX + 8, y: keyRowY, width: 76, height: Self.controlHeight)
        root.addSubview(keyField)
        root.addSubview(keyButton)
        let hint = Self.label("Drag on the grid to set the area.", size: 11.5, color: Theme.mutedText)
        hint.frame = NSRect(x: editorLeft, y: presetsTop + hintTop, width: editorWidth - 2 * Self.editorPadding, height: 16)
        root.addSubview(hint)
        emptyLabel.alignment = .center
        emptyLabel.frame = NSRect(x: editorX, y: presetsTop + presetsHeight / 2 - 9, width: editorWidth, height: 18)
        root.addSubview(emptyLabel)
        editorViews = [gridLabel, presetColumns, presetRows, gridTray, keyLabel, keyField, keyButton, hint] + pickerLabels

        shortcutButton.target = self
        shortcutButton.action = #selector(shortcutButtonClicked)
        keyButton.target = self
        keyButton.action = #selector(keyButtonClicked)
        addButton.target = self
        addButton.action = #selector(addClicked)
        removeButton.target = self
        removeButton.action = #selector(removeClicked)
        for popup in [overlayColumns, overlayRows] {
            popup.target = self
            popup.action = #selector(overlayGridChanged)
        }
        for popup in [presetColumns, presetRows] {
            popup.target = self
            popup.action = #selector(presetGridChanged)
        }
        listView.onSelect = { [weak self] id in self?.select(id) }
        gridView.onSelect = { [weak self] area in self?.areaChanged(area) }
    }

    /// Brings the window to the front, centered on the screen under the mouse if it wasn't already open.
    /// `message` replaces the line under the shortcut, for example to explain that the shortcut didn't register.
    func show(message: String? = nil) {
        if !window.isVisible {
            let mouse = NSEvent.mouseLocation
            if let screen = NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) }) ?? NSScreen.main {
                let visible = screen.visibleFrame
                let size = window.frame.size
                window.setFrameOrigin(NSPoint(x: (visible.midX - size.width / 2).rounded(), y: (visible.midY - size.height / 2).rounded()))
            }
            messageLabel.stringValue = ""
        }
        if let message { messageLabel.stringValue = message }
        reload()
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    // MARK: Window

    func windowDidResignKey(_ notification: Notification) {
        cancelRecording()
    }

    func windowWillClose(_ notification: Notification) {
        cancelRecording()
    }

    // MARK: Actions

    @objc private func shortcutButtonClicked() {
        if recording == .shortcut {
            cancelRecording()
        } else {
            startRecording(.shortcut)
        }
    }

    @objc private func keyButtonClicked() {
        guard let selectedID else { return }
        if recording == .presetKey(selectedID) {
            cancelRecording()
        } else {
            startRecording(.presetKey(selectedID))
        }
    }

    @objc private func overlayGridChanged() {
        let size = GridSize(columns: overlayColumns.indexOfSelectedItem + 1, rows: overlayRows.indexOfSelectedItem + 1)
        store.update { $0.overlayGrid = size }
    }

    @objc private func presetGridChanged() {
        guard let selectedID else { return }
        let size = GridSize(columns: presetColumns.indexOfSelectedItem + 1, rows: presetRows.indexOfSelectedItem + 1)
        store.update { $0.setGrid(size, forPreset: selectedID) }
        reload()
    }

    @objc private func addClicked() {
        cancelRecording()
        var id: UUID?
        store.update { id = $0.addPreset() }
        selectedID = id
        reload()
        listView.scrollToSelection()
        if let id { startRecording(.presetKey(id)) }
    }

    @objc private func removeClicked() {
        guard let selectedID, let index = store.settings.presets.firstIndex(where: { $0.id == selectedID }) else { return }
        cancelRecording()
        store.update { $0.deletePreset(selectedID) }
        let presets = store.settings.presets
        self.selectedID = presets.isEmpty ? nil : presets[min(index, presets.count - 1)].id
        reload()
    }

    private func select(_ id: UUID) {
        if case .presetKey = recording { cancelRecording() }
        selectedID = id
        reload()
    }

    private func areaChanged(_ area: GridRect) {
        guard let selectedID else { return }
        store.update { $0.setArea(area, forPreset: selectedID) }
        reload()
    }

    // MARK: Recording

    private func startRecording(_ target: Recording) {
        cancelRecording()
        recording = target
        if target == .shortcut {
            hotKey.suspend()
            messageLabel.stringValue = "Press the new shortcut. It must include ⌘ or ⌃. Esc cancels."
        }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.record(event)
            return nil
        }
        reload()
    }

    /// Stops recording and keeps what was there before.
    private func cancelRecording() {
        guard let target = recording else { return }
        endRecording()
        if target == .shortcut {
            hotKey.registerSaved()
            messageLabel.stringValue = ""
        }
    }

    private func endRecording() {
        recording = nil
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
        reload()
    }

    private func record(_ event: NSEvent) {
        guard let target = recording, !event.isARepeat else { return }
        if event.keyCode == UInt16(kVK_Escape) {
            cancelRecording()
            return
        }
        switch target {
        case .shortcut:
            let shortcut = Shortcut(keyCode: event.keyCode, modifiers: Self.modifiers(event.modifierFlags))
            let label = KeyNames.label(for: shortcut)
            guard shortcut.isAllowed else {
                messageLabel.stringValue = "\(label) can't be used: the shortcut must include ⌘ or ⌃. Esc cancels."
                return
            }
            if hotKey.change(to: shortcut) {
                // macOS accepts a shortcut another app already holds, so a conflict can't be detected here.
                messageLabel.stringValue = "If \(label) doesn't open Abra, another app may be using it."
            } else {
                messageLabel.stringValue = "macOS wouldn't register \(label). Kept \(KeyNames.label(for: store.settings.shortcut))."
            }
            endRecording()
        case .presetKey(let id):
            store.update { $0.setKey(event.keyCode, forPreset: id) }
            endRecording()
        }
    }

    // MARK: Display

    private func reload() {
        let settings = store.settings
        let isRecordingShortcut = recording == .shortcut
        shortcutField.text = isRecordingShortcut ? "Type shortcut" : KeyNames.label(for: settings.shortcut)
        shortcutField.isRecording = isRecordingShortcut
        shortcutButton.label = isRecordingShortcut ? "Cancel" : "Record"
        overlayColumns.selectItem(at: settings.overlayGrid.columns - 1)
        overlayRows.selectItem(at: settings.overlayGrid.rows - 1)

        if !settings.presets.contains(where: { $0.id == selectedID }) {
            selectedID = settings.presets.first?.id
        }
        listView.presets = settings.presets
        listView.selectedID = selectedID
        removeButton.isEnabled = selectedID != nil

        let preset = settings.presets.first { $0.id == selectedID }
        editorViews.forEach { $0.isHidden = preset == nil }
        emptyLabel.isHidden = preset != nil
        guard let preset else { return }
        presetColumns.selectItem(at: preset.grid.columns - 1)
        presetRows.selectItem(at: preset.grid.rows - 1)
        gridView.size = preset.grid
        gridView.selection = preset.area
        let isRecordingKey = recording == .presetKey(preset.id)
        keyField.text = isRecordingKey ? "Press a key" : preset.keyCode.map { KeyNames.label(for: $0) } ?? "None"
        keyField.isRecording = isRecordingKey
        keyButton.label = isRecordingKey ? "Cancel" : "Record"
    }

    // MARK: Building

    private static func modifiers(_ flags: NSEvent.ModifierFlags) -> Shortcut.Modifiers {
        var modifiers: Shortcut.Modifiers = []
        if flags.contains(.control) { modifiers.insert(.control) }
        if flags.contains(.option) { modifiers.insert(.option) }
        if flags.contains(.shift) { modifiers.insert(.shift) }
        if flags.contains(.command) { modifiers.insert(.command) }
        return modifiers
    }

    private static func gridPopup() -> NSPopUpButton {
        let popup = NSPopUpButton(frame: .zero, pullsDown: false)
        popup.addItems(withTitles: GridSize.range.map(String.init))
        popup.focusRingType = .none
        return popup
    }

    /// Lays out `[columns] columns × [rows] rows` (or `[columns] × [rows]`) so it ends at `endX`. Returns the labels it added.
    private static func layOutGridPickers(
        columns: NSPopUpButton, rows: NSPopUpButton, endingAt endX: CGFloat, y: CGFloat, in view: NSView, showsWords: Bool
    ) -> [NSView] {
        let popupWidth: CGFloat = 60
        var x = endX
        var labels: [NSView] = []
        func addLabel(_ text: String) {
            let label = Self.label(text, size: 13, color: Theme.mutedText)
            label.sizeToFit()
            x -= label.frame.width
            place(label, in: view, x: x, centeredOn: y)
            labels.append(label)
            x -= 6
        }
        func addPopup(_ popup: NSPopUpButton) {
            x -= popupWidth
            popup.frame = NSRect(x: x, y: y, width: popupWidth, height: controlHeight)
            view.addSubview(popup)
            x -= 6
        }
        if showsWords { addLabel("rows") }
        addPopup(rows)
        addLabel(showsWords ? "columns ×" : "×")
        addPopup(columns)
        return labels
    }

    /// Adds `label` at `x`, vertically centered on a control row that starts at `y`.
    private static func place(_ label: NSTextField, in view: NSView, x: CGFloat, centeredOn y: CGFloat) {
        label.sizeToFit()
        label.frame.origin = NSPoint(x: x, y: (y + (controlHeight - label.frame.height) / 2).rounded())
        view.addSubview(label)
    }

    private static func label(_ text: String, size: CGFloat, color: NSColor, weight: NSFont.Weight = .regular) -> NSTextField {
        let label = NSTextField(labelWithString: text)
        label.font = .systemFont(ofSize: size, weight: weight)
        label.textColor = color
        label.lineBreakMode = .byTruncatingTail
        return label
    }

    private static func line(_ frame: NSRect) -> NSView {
        let view = NSView(frame: frame)
        view.wantsLayer = true
        view.layer?.backgroundColor = Theme.text.withAlphaComponent(0.09).cgColor
        return view
    }
}

/// Closes on ⌘W. Abra has no menu bar, so nothing else would handle it.
final class SettingsWindow: NSWindow {
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if event.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command, event.charactersIgnoringModifiers == "w" {
            performClose(nil)
            return true
        }
        return super.performKeyEquivalent(with: event)
    }
}
