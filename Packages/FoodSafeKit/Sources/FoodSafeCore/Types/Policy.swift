/// Every threshold and limit that the rules use, one constant per row of the
/// policy table of `01-PRODUCT/BUSINESS-RULES.md`.
///
/// A rule uses a threshold only through this type, never as a literal.
public enum Policy {
    /// B-02: days left at or below this count on the Home card `Expiring Soon`.
    public static let expiringSoonCardMaxDays = 1
    /// B-02: days left from 0 to this are in the alert set and the use-first set.
    public static let alertMaxDays = 2
    /// B-03: days left from 0 to this carry the badge `Soon`.
    public static let soonBadgeMaxDays = 3
    /// B-08: the most required lines that may be missing in an `Almost Ready` recipe.
    public static let kMissing = 1
    /// B-12, B-27: the four characters trimmed from both ends of a typed query.
    public static let queryTrim: [Unicode.Scalar] = [" ", "\t", "\n", "\r"]
    /// B-17: the days, today included, that the daily reminder covers.
    public static let digestDays = 14
    /// B-17: the minute of the day (18:00) of the reminder of a new install.
    public static let defaultReminderMinute = 1080
    /// B-22: what `+1 min` adds to a timer.
    public static let timerExtendSeconds = 60
    /// B-22: a cooking session untouched for longer than this, with no running timer, is discarded.
    public static let sessionIdleSeconds = 21600
    /// B-22: a system alarm this far from its timer's end is stale.
    public static let alarmSyncToleranceSeconds = 1
    /// B-25: the most the report attaches.
    public static let reportAttachmentMaxBytes = 262144
    /// B-25: the newest event lines a report carries.
    public static let reportEventLines = 40
    /// B-25: the most scalars of the note.
    public static let reportNoteMax = 500
    /// B-25: the most scalars of a fact.
    public static let reportFactMax = 60
    /// B-26: the newest lines that the log on the phone keeps.
    public static let logMaxLines = 200
    /// B-26: the most scalars of the detail of an event.
    public static let eventDetailMax = 64
}
