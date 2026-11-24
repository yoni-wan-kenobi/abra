import Foundation

/// The global shortcut that opens the overlay.
public struct Shortcut: Equatable, Codable, Sendable {
    public struct Modifiers: OptionSet, Equatable, Codable, Sendable {
        public let rawValue: UInt8
        public init(rawValue: UInt8) { self.rawValue = rawValue }

        public static let control = Modifiers(rawValue: 1 << 0)
        public static let option = Modifiers(rawValue: 1 << 1)
        public static let shift = Modifiers(rawValue: 1 << 2)
        public static let command = Modifiers(rawValue: 1 << 3)
    }

    /// ⌘D.
    public static let standard = Shortcut(keyCode: 2, modifiers: .command)

    /// Physical key code (US layout).
    public let keyCode: UInt16
    public let modifiers: Modifiers

    public init(keyCode: UInt16, modifiers: Modifiers) {
        self.keyCode = keyCode
        self.modifiers = modifiers
    }

    /// Since macOS 15 a global shortcut must include ⌘ or ⌃.
    public var isAllowed: Bool { !modifiers.isDisjoint(with: [.command, .control]) }
}

/// Everything the user can change in Settings.
public struct AbraSettings: Equatable, Codable, Sendable {
    public var shortcut: Shortcut
    public var overlayGrid: GridSize
    public var presets: [Preset]

    public init(shortcut: Shortcut, overlayGrid: GridSize, presets: [Preset]) {
        self.shortcut = shortcut
        self.overlayGrid = overlayGrid
        self.presets = presets
    }

    public static func defaults() -> AbraSettings {
        AbraSettings(shortcut: .standard, overlayGrid: .standard, presets: Preset.defaults())
    }

    public func preset(forKeyCode keyCode: UInt16) -> Preset? {
        presets.first { $0.keyCode == keyCode }
    }

    /// Gives `keyCode` to the preset with `id`, taking it from any other preset that had it.
    public mutating func setKey(_ keyCode: UInt16, forPreset id: UUID) {
        guard let index = presets.firstIndex(where: { $0.id == id }) else { return }
        for other in presets.indices where presets[other].keyCode == keyCode {
            presets[other].keyCode = nil
        }
        presets[index].keyCode = keyCode
    }

    /// Changes a preset's grid, moving its area to the nearest cells of the new grid.
    public mutating func setGrid(_ grid: GridSize, forPreset id: UUID) {
        guard let index = presets.firstIndex(where: { $0.id == id }) else { return }
        let preset = presets[index]
        presets[index].area = preset.area.rescaled(from: preset.grid, to: grid)
        presets[index].grid = grid
    }

    public mutating func setArea(_ area: GridRect, forPreset id: UUID) {
        guard let index = presets.firstIndex(where: { $0.id == id }) else { return }
        presets[index].area = area.clamped(to: presets[index].grid)
    }

    /// Appends a preset on the overlay's grid, covering all of it, with no key. Returns its id.
    @discardableResult
    public mutating func addPreset() -> UUID {
        let preset = Preset(grid: overlayGrid, area: .full(overlayGrid), keyCode: nil)
        presets.append(preset)
        return preset.id
    }

    public mutating func deletePreset(_ id: UUID) {
        presets.removeAll { $0.id == id }
    }
}

/// Loads and saves `AbraSettings` in UserDefaults.
public final class SettingsStore {
    private static let key = "settings"

    public private(set) var settings: AbraSettings
    private let defaults: UserDefaults

    /// Never-saved settings start from `AbraSettings.defaults()`. Saved settings, even an empty preset list, are kept.
    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.key) {
            do {
                settings = try JSONDecoder().decode(AbraSettings.self, from: data)
                return
            } catch {
                NSLog("Abra: saved settings are unreadable, using defaults: \(error)")
            }
        }
        settings = .defaults()
    }

    /// Applies `change` and saves the result.
    public func update(_ change: (inout AbraSettings) -> Void) {
        change(&settings)
        do {
            defaults.set(try JSONEncoder().encode(settings), forKey: Self.key)
        } catch {
            NSLog("Abra: saving settings failed: \(error)")
        }
    }
}
