import Testing
@testable import AbraCore

struct PresetTests {
    @Test func defaultsMatchTheV1Shortcuts() {
        let presets = Preset.defaults()
        #expect(presets.map(\.keyCode) == [1, 12, 13, 18, 19, 20, 21])
        #expect(presets.map(\.area.columns) == [0...5, 0...2, 3...5, 0...1, 2...5, 2...3, 4...5])
        for preset in presets {
            #expect(preset.grid == .standard)
            #expect(preset.area.rows == 0...5)
        }
    }

    @Test func areaIsClampedToTheGrid() {
        let preset = Preset(grid: GridSize(columns: 2, rows: 2), area: GridRect(columns: 0...5, rows: 0...5), keyCode: nil)
        #expect(preset.area == GridRect(columns: 0...1, rows: 0...1))
    }
}
