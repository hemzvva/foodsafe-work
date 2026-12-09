/// One recipe of the content bundle.
public struct Recipe: Sendable, Equatable {
    public let id: String
    public let title: String
    public let heroArtId: String
    public let totalMinutes: Int
    public let baseServings: Int
    public let lines: [RecipeLine]
    public let steps: [RecipeStep]

    public init(
        id: String,
        title: String,
        heroArtId: String,
        totalMinutes: Int,
        baseServings: Int,
        lines: [RecipeLine],
        steps: [RecipeStep]
    ) {
        self.id = id
        self.title = title
        self.heroArtId = heroArtId
        self.totalMinutes = totalMinutes
        self.baseServings = baseServings
        self.lines = lines
        self.steps = steps
    }
}
