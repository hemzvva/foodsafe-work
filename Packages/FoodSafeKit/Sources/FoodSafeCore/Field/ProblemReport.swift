/// B-25: the plain text of the problem report, built from a record.
public enum ProblemReport {
    /// The first line and the format number.
    public static let firstLine = "FOODSAFE-REPORT 1"

    /// One fact: control scalars become spaces, spaces are trimmed from both
    /// ends, at most `Policy.reportFactMax` scalars; empty reads `unknown`.
    public static func factText(_ raw: String?) -> String {
        var cleaned = String.UnicodeScalarView()
        for scalar in (raw ?? "").unicodeScalars {
            cleaned.append(scalar.value < 0x20 || scalar.value == 0x7F ? " " : scalar)
        }
        let trimmed = TextSupport.trimmed(String(cleaned), scalars: [" "])
        let cut = TextSupport.cut(trimmed, scalars: Policy.reportFactMax)
        return cut.isEmpty ? "unknown" : cut
    }

    /// The person's note: CRLF and CR become LF, space, tab, LF and CR are
    /// trimmed from both ends, at most `Policy.reportNoteMax` scalars; empty
    /// reads `none`.
    public static func noteText(_ raw: String?) -> String {
        let normalized = (raw ?? "").replacing("\r\n", with: "\n").replacing("\r", with: "\n")
        let trimmed = TextSupport.trimmed(normalized, scalars: Policy.queryTrim)
        let cut = TextSupport.cut(trimmed, scalars: Policy.reportNoteMax)
        return cut.isEmpty ? "none" : cut
    }

    /// Which saved diagnostic files the report attaches: the newest first while
    /// the total stays within the limit; the first file that does not fit ends
    /// the selection.
    public static func attachmentPlan(
        sizes: [Int],
        limit: Int = Policy.reportAttachmentMaxBytes
    ) -> AttachmentPlan {
        guard !sizes.isEmpty else { return AttachmentPlan(state: .none, files: 0, bytes: 0) }
        var total = 0
        var count = 0
        for size in sizes {
            guard total <= limit, size <= limit - total else { break }
            total += size
            count += 1
        }
        guard count > 0 else { return AttachmentPlan(state: .tooLarge, files: 0, bytes: 0) }
        return AttachmentPlan(state: .included, files: count, bytes: total)
    }

    /// The whole report: one fact per line in a fixed order, the newest event
    /// lines, then the note.
    public static func build(_ record: ReportRecord) -> String {
        let plan = attachmentPlan(sizes: record.diagnosticSizes)
        let diagnostics: String
        switch plan.state {
        case .none:
            diagnostics = "none"
        case .included:
            let files = plan.files == 1 ? "file" : "files"
            diagnostics = "included (\(plan.files) \(files), \(plan.bytes) bytes)"
        case .tooLarge:
            diagnostics = "too large (\(record.diagnosticSizes.first ?? 0) bytes)"
        }
        let shown = EventLog.keep(record.eventLines, newest: Policy.reportEventLines)
        let eventHead = shown.count == record.eventLines.count
            ? "Events: \(shown.count)"
            : "Events: \(shown.count) of \(record.eventLines.count)"
        var lines: [String] = [
            firstLine,
            "App: \(factText(record.appVersion)) (\(factText(record.build)))",
            "Channel: \(record.channel?.rawValue ?? "unknown")",
            "Device: \(factText(record.deviceModel))",
            "System: iOS \(factText(record.osVersion)) (\(factText(record.osBuild)))",
            "Calendar: \(factText(record.calendar))",
            "Time zone: \(timeZoneText(record.tzOffsetMinutes))",
            "Notifications: \(record.notifications?.rawValue ?? "unknown")",
            "Alarms: \(record.alarms?.rawValue ?? "unknown")",
            "Reminder: \(reminderText(record.reminderMinute))",
            "Text size: \(factText(record.textSize))",
            "Reduce Motion: \(onOffText(record.reduceMotion))",
            "Low Power Mode: \(onOffText(record.lowPower))",
            "Storage free: \(countText(record.freeMB).map { "\($0) MB" } ?? "unknown")",
            "Items: \(countText(record.items).map { "\($0)" } ?? "unknown")",
            "Diagnostics: \(diagnostics)",
            eventHead,
        ]
        lines += shown
        lines.append("Note: \(noteText(record.note))")
        return lines.joined(separator: "\n")
    }

    private static func reminderText(_ minute: Int?) -> String {
        guard let minute else { return "off" }
        guard (0...1439).contains(minute) else { return "unknown" }
        return "on \(two(minute / 60)):\(two(minute % 60))"
    }

    private static func timeZoneText(_ offset: Int?) -> String {
        guard let offset, (-720...840).contains(offset) else { return "unknown" }
        let sign = offset < 0 ? "-" : "+"
        let magnitude = abs(offset)
        return "UTC\(sign)\(two(magnitude / 60)):\(two(magnitude % 60))"
    }

    private static func onOffText(_ value: Bool?) -> String {
        guard let value else { return "unknown" }
        return value ? "on" : "off"
    }

    /// A whole number of 0 or more, or nil.
    private static func countText(_ value: Int?) -> Int? {
        guard let value, value >= 0 else { return nil }
        return value
    }

    private static func two(_ value: Int) -> String {
        value < 10 ? "0\(value)" : "\(value)"
    }
}
