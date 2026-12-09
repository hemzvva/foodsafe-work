/// What the report knows about the app and the phone (B-25).
///
/// The Services layer reads each fact from the system and fills this record;
/// the text is built from it alone.
public struct ReportRecord: Sendable, Equatable {
    public var appVersion: String?
    public var build: String?
    public var channel: ReportChannel?
    public var deviceModel: String?
    public var osVersion: String?
    public var osBuild: String?
    public var calendar: String?
    public var tzOffsetMinutes: Int?
    public var notifications: PermissionState?
    public var alarms: PermissionState?
    public var reminderMinute: Int?
    public var textSize: String?
    public var reduceMotion: Bool?
    public var lowPower: Bool?
    public var freeMB: Int?
    public var items: Int?
    public var diagnosticSizes: [Int]
    public var eventLines: [String]
    public var note: String?

    /// Every field nil or empty.
    public init() {
        diagnosticSizes = []
        eventLines = []
    }
}
