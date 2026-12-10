/// The cooking in progress with its timers, as Data returns it
/// (DATA-MODEL §3).
public struct SessionRecord: Sendable, Equatable {
    public let recipeId: String
    public let servings: Int
    public let currentStep: Int
    public let swaps: [String: String]
    public let startedAt: Double
    public let touchedAt: Double
    /// Ordered by step position.
    public let timers: [TimerRecord]

    public init(
        recipeId: String,
        servings: Int,
        currentStep: Int,
        swaps: [String: String],
        startedAt: Double,
        touchedAt: Double,
        timers: [TimerRecord]
    ) {
        self.recipeId = recipeId
        self.servings = servings
        self.currentStep = currentStep
        self.swaps = swaps
        self.startedAt = startedAt
        self.touchedAt = touchedAt
        self.timers = timers
    }
}
