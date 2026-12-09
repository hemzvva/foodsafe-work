import Foundation

/// A unit of an amount. The raw value is the text that the vectors and the
/// stored data use; `L` is written with a capital.
public enum MeasureUnit: String, Sendable, CaseIterable, Equatable {
    case g
    case ml
    case l = "L"
    case pcs
    case cloves

    /// What the unit measures (B-06).
    public var kind: UnitKind {
        switch self {
        case .g: .mass
        case .ml, .l: .volume
        case .pcs: .piece
        case .cloves: .clove
        }
    }

    /// How many base units one of this unit is worth: 1 for g, ml, pcs and
    /// cloves, 1000 for L (B-06).
    public var toBase: Decimal {
        self == .l ? 1000 : 1
    }
}
