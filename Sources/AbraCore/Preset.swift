import Foundation

/// A saved layout: an area on its own grid, and the key that snaps to it while the overlay is open.
public struct Preset: Equatable, Codable, Sendable, Identifiable {
    public let id: UUID
    public var grid: GridSize
    public var area: GridRect
    /// Physical key code (US layout). Nil until a key is recorded; a preset without one never fires.
    public var keyCode: UInt16?

    public init(id: UUID = UUID(), grid: GridSize, area: GridRect, keyCode: UInt16?) {
        self.id = id
        self.grid = grid
        self.area = area.clamped(to: grid)
        self.keyCode = keyCode
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            id: try container.decode(UUID.self, forKey: .id),
            grid: try container.decode(GridSize.self, forKey: .grid),
            area: try container.decode(GridRect.self, forKey: .area),
            keyCode: try container.decodeIfPresent(UInt16.self, forKey: .keyCode)
        )
    }

    /// The seven v1 shortcuts on a 6×6 grid: s full, q/w halves, 1–4 thirds.
    public static func defaults() -> [Preset] {
        let spans: [(keyCode: UInt16, columns: ClosedRange<Int>)] = [
            (1, 0...5),  // s
            (12, 0...2), // q
            (13, 3...5), // w
            (18, 0...1), // 1
            (19, 2...5), // 2
            (20, 2...3), // 3
            (21, 4...5), // 4
        ]
        return spans.map { Preset(grid: .standard, area: GridRect(columns: $0.columns, rows: 0...5), keyCode: $0.keyCode) }
    }
}
