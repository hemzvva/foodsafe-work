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
}
