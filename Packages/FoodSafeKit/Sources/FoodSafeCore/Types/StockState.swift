/// The state of a row whose quantity is low against its starting quantity
/// (B-11). The raw value is the word shown.
public enum StockState: String, Sendable, CaseIterable, Equatable {
    case almostEmpty = "Almost Empty"
    case lowStock = "Low Stock"
}
