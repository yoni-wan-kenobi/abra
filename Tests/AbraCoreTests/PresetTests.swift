import Testing
@testable import AbraCore

struct PresetTests {
    @Test func keyCodesMapToPresets() {
        #expect(Preset(keyCode: 1) == .full)
        #expect(Preset(keyCode: 12) == .leftHalf)
        #expect(Preset(keyCode: 13) == .rightHalf)
        #expect(Preset(keyCode: 18) == .leftThird)
        #expect(Preset(keyCode: 19) == .rightTwoThirds)
        #expect(Preset(keyCode: 20) == .middleThird)
        #expect(Preset(keyCode: 21) == .rightThird)
    }

    @Test func otherKeysMapToNothing() {
        for keyCode: UInt16 in [0, 2, 53, 83] {
            #expect(Preset(keyCode: keyCode) == nil)
        }
    }

    @Test func presetColumns() {
        #expect(Preset.full.gridRect.columns == 0...5)
        #expect(Preset.leftHalf.gridRect.columns == 0...2)
        #expect(Preset.rightHalf.gridRect.columns == 3...5)
        #expect(Preset.leftThird.gridRect.columns == 0...1)
        #expect(Preset.rightTwoThirds.gridRect.columns == 2...5)
        #expect(Preset.middleThird.gridRect.columns == 2...3)
        #expect(Preset.rightThird.gridRect.columns == 4...5)
    }

    @Test func presetsAreFullHeight() {
        for preset in Preset.allCases {
            #expect(preset.gridRect.rows == 0...5)
        }
    }
}
