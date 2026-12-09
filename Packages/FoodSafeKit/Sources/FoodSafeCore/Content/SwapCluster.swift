/// Ingredients that may stand in for each other, in authored order.
public struct SwapCluster: Sendable, Equatable {
    public let id: String
    public let memberIds: [String]
    /// The two lines under «Why?» of S-09.
    public let reasons: [String]

    public init(id: String, memberIds: [String], reasons: [String]) {
        self.id = id
        self.memberIds = memberIds
        self.reasons = reasons
    }
}
