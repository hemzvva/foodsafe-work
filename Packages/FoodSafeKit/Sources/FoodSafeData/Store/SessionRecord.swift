/// The cooking in progress with its timers, as Data returns it
/// (DATA-MODEL §3).
public struct SessionRecord: Sendable, Equatable {
    /// The recipe being cooked.
    public let recipeId: String
    /// The servings chosen.
    public let servings: Int
    /// The step shown, from 1.
    public let currentStep: Int
    /// The chosen swaps, ingredient id to member id.
    public let swaps: [String: String]
    /// When the session started, in epoch seconds.
    public let startedAt: Double
    /// When it was last touched, in epoch seconds (B-22).
    public let touchedAt: Double
    /// The step timers, ordered by step position.
    public let timers: [TimerRecord]

    /// A session from its fields and its timers.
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
