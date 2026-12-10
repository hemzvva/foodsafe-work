/// What a removal did: the row as it was, and the outcome it wrote, if any
/// (DATA-MODEL §3).
public struct Removal: Sendable, Equatable {
    /// The row as it was removed.
    public let record: StockRecord
    /// The id of the outcome written, or nil for a delete.
    public let outcomeId: String?

    /// A removal from the row that was removed and the outcome it wrote.
    public init(record: StockRecord, outcomeId: String?) {
        self.record = record
        self.outcomeId = outcomeId
    }
}
