import Foundation
import Testing
@testable import AbraCore

struct SettingsTests {
    private func freshDefaults() -> UserDefaults {
        let name = "AbraTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test func shortcutNeedsCommandOrControl() {
        #expect(Shortcut(keyCode: 2, modifiers: .command).isAllowed)
        #expect(Shortcut(keyCode: 2, modifiers: [.control, .option]).isAllowed)
        #expect(!Shortcut(keyCode: 2, modifiers: .option).isAllowed)
        #expect(!Shortcut(keyCode: 2, modifiers: [.shift, .option]).isAllowed)
        #expect(!Shortcut(keyCode: 2, modifiers: []).isAllowed)
    }

    @Test func defaultsAreCommandDAndSixBySix() {
        let settings = AbraSettings.defaults()
        #expect(settings.shortcut == Shortcut(keyCode: 2, modifiers: .command))
        #expect(settings.overlayGrid == .standard)
        #expect(settings.presets.count == 7)
    }

    @Test func recordingATakenKeyMovesIt() {
        var settings = AbraSettings.defaults()
        let full = settings.presets[0]
        let leftHalf = settings.presets[1]
        settings.setKey(leftHalf.keyCode!, forPreset: full.id)
        #expect(settings.presets[0].keyCode == 12)
        #expect(settings.presets[1].keyCode == nil)
        #expect(settings.preset(forKeyCode: 12)?.id == full.id)
    }

    @Test func keylessPresetsNeverMatch() {
        var settings = AbraSettings.defaults()
        settings.addPreset()
        #expect(settings.presets.last?.keyCode == nil)
        #expect(settings.preset(forKeyCode: 0) == nil)
    }

    @Test func addedPresetsUseTheOverlayGrid() {
        var settings = AbraSettings.defaults()
        settings.overlayGrid = GridSize(columns: 4, rows: 3)
        let id = settings.addPreset()
        let preset = settings.presets.first { $0.id == id }
        #expect(preset?.grid == GridSize(columns: 4, rows: 3))
        #expect(preset?.area == GridRect(columns: 0...3, rows: 0...2))
    }

    @Test func changingAPresetGridMovesItsArea() {
        var settings = AbraSettings.defaults()
        let leftHalf = settings.presets[1]
        settings.setGrid(GridSize(columns: 4, rows: 2), forPreset: leftHalf.id)
        #expect(settings.presets[1].grid == GridSize(columns: 4, rows: 2))
        #expect(settings.presets[1].area == GridRect(columns: 0...1, rows: 0...1))
    }

    @Test func changingTheOverlayGridLeavesPresetsAlone() {
        var settings = AbraSettings.defaults()
        let before = settings.presets
        settings.overlayGrid = GridSize(columns: 12, rows: 3)
        #expect(settings.presets == before)
    }

    @Test func deletePreset() {
        var settings = AbraSettings.defaults()
        let id = settings.presets[2].id
        settings.deletePreset(id)
        #expect(settings.presets.count == 6)
        #expect(!settings.presets.contains { $0.id == id })
    }

    @Test func storeStartsWithDefaults() {
        let store = SettingsStore(defaults: freshDefaults())
        #expect(store.settings.presets.map(\.keyCode) == AbraSettings.defaults().presets.map(\.keyCode))
    }

    @Test func storeSavesAndReloads() {
        let defaults = freshDefaults()
        let store = SettingsStore(defaults: defaults)
        store.update {
            $0.shortcut = Shortcut(keyCode: 49, modifiers: [.control, .option])
            $0.overlayGrid = GridSize(columns: 4, rows: 6)
            $0.addPreset()
        }
        #expect(SettingsStore(defaults: defaults).settings == store.settings)
    }

    @Test func storeKeepsAnEmptyPresetList() {
        let defaults = freshDefaults()
        let store = SettingsStore(defaults: defaults)
        store.update { $0.presets = [] }
        #expect(SettingsStore(defaults: defaults).settings.presets.isEmpty)
    }

    @Test func unreadableSettingsFallBackToDefaults() {
        let defaults = freshDefaults()
        defaults.set(Data("not json".utf8), forKey: "settings")
        #expect(SettingsStore(defaults: defaults).settings.presets.count == 7)
    }
}
