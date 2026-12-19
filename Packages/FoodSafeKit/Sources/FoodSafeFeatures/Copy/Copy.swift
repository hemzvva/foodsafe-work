/// Every fixed text of the app, in one place (`03-ENGINEERING/ARCHITECTURE.md` §6).
/// A text that a rule writes (an amount, a badge, a status) is not here: it
/// comes from Core. The strings shared by every surface are in §2 of
/// `01-PRODUCT/SURFACE-SPECS.md`.
public enum Copy {
    /// The Undo button of the Undo bar (R-00-5).
    public static let undo = "Undo"
    /// The toast after a cook updated the kitchen (R-00-6).
    public static let kitchenUpdated = "Kitchen updated"
    /// The toast after a report was copied (R-00-6).
    public static let copied = "Copied"
    /// E-06: a save failed, on the surface of the failed action.
    public static let saveFailed = "Couldn't save. Please try again."
    /// E-09: notifications are off in the system (S-13, S-14).
    public static let notificationsOff = "Notifications are off for FoodSafe. Turn them on in Settings to get the daily reminder."
    /// The button of E-09, which opens the app's page in the Settings app.
    public static let openSettings = "Open Settings"

    // MARK: - Shared texts of §2

    /// R-00-1: a count of things, `1 item` for one and `0 items` for none.
    public static func itemCount(_ count: Int) -> String {
        "\(count) \(count == 1 ? "item" : "items")"
    }

    /// R-00-1: the banner of S-02 and the header of S-12.
    public static func attentionCount(_ count: Int) -> String {
        count == 1 ? "1 item needs attention" : "\(count) items need attention"
    }

    /// R-02-2: the first three names of the alert set, and how many more it
    /// holds, as `A, B, C and N more`.
    public static func alertNames(_ names: [String], more: Int) -> String {
        let list = names.joined(separator: ", ")
        return more > 0 ? "\(list) and \(more) more" : list
    }

    /// R-00-15: the time and the servings of a recipe.
    public static func recipeMeta(minutes: Int, servings: Int) -> String {
        "\(minutes) min · \(servings) \(servings == 1 ? "serving" : "servings")"
    }

    /// R-02-5: the step of a cooking session.
    public static func stepOf(_ step: Int, _ count: Int) -> String {
        "Step \(step) of \(count)"
    }

    /// B-18: the manual outcome that removes a row as used.
    public static let usedUp = "Used up"
    /// B-18: the manual outcome that removes a row as thrown away.
    public static let thrownAway = "Thrown away"

    /// R-00-5: the Undo bar after a row was used up.
    public static func undoUsedUp(_ name: String) -> String {
        "Used up: \(name)"
    }

    /// R-00-5: the Undo bar after a row was thrown away.
    public static func undoThrownAway(_ name: String) -> String {
        "Thrown away: \(name)"
    }

    /// R-00-5: the Undo bar after a row was deleted.
    public static func undoDeleted(_ name: String) -> String {
        "Deleted: \(name)"
    }
}
