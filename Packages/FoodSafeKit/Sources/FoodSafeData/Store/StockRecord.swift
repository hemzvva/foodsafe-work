import FoodSafeCore

/// One stock row and its note, as Data returns it (DATA-MODEL §3).
public struct StockRecord: Sendable, Equatable, Identifiable {
    /// The row as Core reads it.
    public let row: Row
    /// The stored note of the row (I-11).
    public let notes: String

    /// The id of the row.
    public var id: String { row.id }

    /// A record from a Core row and its note.
    public init(row: Row, notes: String) {
        self.row = row
        self.notes = notes
    }
}
