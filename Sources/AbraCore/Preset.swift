/// Shortcut layouts, selected by physical key code (US layout).
public enum Preset: CaseIterable, Sendable {
    case full, leftHalf, rightHalf, leftThird, rightTwoThirds, middleThird, rightThird

    public init?(keyCode: UInt16) {
        switch keyCode {
        case 1: self = .full
        case 12: self = .leftHalf
        case 13: self = .rightHalf
        case 18: self = .leftThird
        case 19: self = .rightTwoThirds
        case 20: self = .middleThird
        case 21: self = .rightThird
        default: return nil
        }
    }

    public var gridRect: GridRect {
        let columns: ClosedRange<Int>
        switch self {
        case .full: columns = 0...5
        case .leftHalf: columns = 0...2
        case .rightHalf: columns = 3...5
        case .leftThird: columns = 0...1
        case .rightTwoThirds: columns = 2...5
        case .middleThird: columns = 2...3
        case .rightThird: columns = 4...5
        }
        return GridRect(columns: columns, rows: 0...(Grid.size - 1))
    }
}
