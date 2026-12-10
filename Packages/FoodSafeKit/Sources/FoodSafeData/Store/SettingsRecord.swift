/// The settings that a screen shows (DATA-MODEL §3).
public struct SettingsRecord: Sendable, Equatable {
    public let reminderEnabled: Bool
    public let reminderMinute: Int
    public let welcomeDone: Bool
    public let starterDone: Bool

    public init(reminderEnabled: Bool, reminderMinute: Int, welcomeDone: Bool, starterDone: Bool) {
        self.reminderEnabled = reminderEnabled
        self.reminderMinute = reminderMinute
        self.welcomeDone = welcomeDone
        self.starterDone = starterDone
    }
}
