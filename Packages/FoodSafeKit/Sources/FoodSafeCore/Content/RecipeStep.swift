/// One step of a recipe.
public struct RecipeStep: Sendable, Equatable {
    public let title: String
    public let instruction: String
    public let pictureId: String
    public let ingredientIds: [String]
    /// nil when the step has no timer.
    public let timerSeconds: Int?

    public init(title: String, instruction: String, pictureId: String, ingredientIds: [String], timerSeconds: Int?) {
        self.title = title
        self.instruction = instruction
        self.pictureId = pictureId
        self.ingredientIds = ingredientIds
        self.timerSeconds = timerSeconds
    }
}
