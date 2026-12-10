/// The accessibility identifier of one element: `sNN.<element>` (R-00-11).
/// The constants live in `FSID`, one namespace per surface, so a typo is a
/// compile error rather than a test that finds nothing.
public struct FSAccessibilityID: RawRepresentable, Hashable, Sendable {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }
}

extension FSAccessibilityID: CustomStringConvertible {
    public var description: String {
        rawValue
    }
}
