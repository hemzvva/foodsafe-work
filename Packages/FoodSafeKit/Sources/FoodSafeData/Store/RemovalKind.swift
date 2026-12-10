/// What a removal means (DATA-MODEL §6, B-18).
public enum RemovalKind: Sendable, Equatable {
    /// The row was used up: writes an outcome `used`.
    case usedUp
    /// The row was thrown away: writes an outcome `thrownAway`.
    case thrownAway
    /// The row is deleted: writes no outcome.
    case delete
}
