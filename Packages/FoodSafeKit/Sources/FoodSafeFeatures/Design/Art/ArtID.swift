/// An art id of the shape `group.name` (I-06 of `03-ENGINEERING/CORE-API.md`),
/// such as `ingredient.tomato`, `dish.tomato-pasta` or `scene.prep`.
public struct ArtID: RawRepresentable, Hashable, Sendable {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// The group before the first dot, such as `ingredient`.
    public var group: String {
        String(rawValue.prefix { $0 != "." })
    }

    /// Everything after the first dot, such as `tomato`.
    public var name: String {
        guard let dot = rawValue.firstIndex(of: ".") else { return "" }
        return String(rawValue[rawValue.index(after: dot)...])
    }
}
