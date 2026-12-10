/// What a removal did: the row as it was, and the outcome it wrote, if any
/// (DATA-MODEL §3).
public struct Removal: Sendable, Equatable {
    public let record: StockRecord
    /// nil for a delete, which writes no outcome.
    public let outcomeId: String?

    public init(record: StockRecord, outcomeId: String?) {
        self.record = record
        self.outcomeId = outcomeId
    }
}
