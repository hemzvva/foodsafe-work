/// What a unit measures; two units are comparable when their kinds are equal (B-06).
public enum UnitKind: String, Sendable, CaseIterable, Equatable {
    case mass, volume, piece, clove
}
