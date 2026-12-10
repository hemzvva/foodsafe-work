import FoodSafeCore

/// What a picture is for, with the context that the fallbacks need. The art
/// folder has no picture for every id (`ART-README.md` §3 rule 1, §4).
public enum ArtSubject: Sendable, Equatable {
    /// A catalog ingredient: `ing-<id>`, then the category's picture.
    case ingredient(id: String, category: IngredientCategory)
    /// An own item, which has no catalog art: `ing-jar`.
    case customIngredient
    /// A category tile: `cat-<category>`.
    case category(IngredientCategory)
    /// A dish: `dish-<recipe>`, then the category of its main ingredient.
    case dish(recipeId: String, mainCategory: IngredientCategory)
    /// A cooking scene: `scene-<id>`, then the recipe's own art, then the category.
    case scene(sceneId: String, recipeArtId: ArtID?, category: IngredientCategory?)
    /// An empty-state or welcome picture: `spot-<name>`.
    case spot(String)
    /// The paper texture, off by default.
    case paperTexture
    /// An id with no context: looked up as it is.
    case raw(ArtID)

    /// The id that the caller asked for first.
    public var requestedID: ArtID {
        switch self {
        case let .ingredient(id, _): ArtID("ingredient.\(id)")
        case .customIngredient: ArtID("ingredient.jar")
        case let .category(category): ArtID("category.\(category.rawValue)")
        case let .dish(recipeId, _): ArtID("dish.\(recipeId)")
        case let .scene(sceneId, _, _): ArtID("scene.\(sceneId)")
        case let .spot(name): ArtID("spot.\(name)")
        case .paperTexture: ArtID("texture.paper")
        case let .raw(id): id
        }
    }
}

/// What the loader found for a subject: the file it will show and whether the
/// first choice was missing. A resolution with no path is the case that the
/// caller reports as `state.invalid` (`FIELD-QUALITY.md` §4).
public struct ArtResolution: Sendable, Equatable {
    /// The art id that the caller wanted.
    public let requested: ArtID
    /// The art id whose file is shown, nil when nothing was found.
    public let used: ArtID?
    /// The file of `used`, relative to the `art/` folder of the bundle.
    public let path: String?
    /// True when the requested id had no file and another one is shown.
    public let isFallback: Bool

    /// True when no file at all was found: the caller takes its safe branch.
    public var isMissing: Bool {
        path == nil
    }
}
