/// The settings that a screen shows (DATA-MODEL §3).
public struct SettingsRecord: Sendable, Equatable {
    /// The reminder switch (S-13).
    public let reminderEnabled: Bool
    /// The minute of the day, 0 to 1439; kept when the switch goes off.
    public let reminderMinute: Int
    /// Whether S-01 was passed.
    public let welcomeDone: Bool
    /// Whether S-14 was answered.
    public let starterDone: Bool

    /// A settings value from its four fields.
    public init(reminderEnabled: Bool, reminderMinute: Int, welcomeDone: Bool, starterDone: Bool) {
        self.reminderEnabled = reminderEnabled
        self.reminderMinute = reminderMinute
        self.welcomeDone = welcomeDone
        self.starterDone = starterDone
    }
}
