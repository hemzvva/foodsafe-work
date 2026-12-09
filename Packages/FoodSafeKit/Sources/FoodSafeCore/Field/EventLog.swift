/// B-26: one line of the event log, as text from its arguments.
public enum EventLog {
    /// The instant in UTC as `2026-04-18T09:21:07Z`; `unknown` outside the
    /// years 1970 to 9999.
    public static func utcText(epoch: Int) -> String {
        guard epoch >= 0, epoch <= 253_402_300_799 else { return "unknown" }
        let day = CalendarDay(dayNumber: epoch / 86_400)
        let rest = epoch % 86_400
        return "\(day.iso)T\(two(rest / 3600)):\(two((rest % 3600) / 60)):\(two(rest % 60))Z"
    }

    /// The detail: ASCII letters, digits and `. _ : = -` are kept, every other
    /// scalar becomes `-`, at most `Policy.eventDetailMax` scalars.
    public static func detailText(_ raw: String) -> String {
        var scalars: [Unicode.Scalar] = []
        for scalar in raw.unicodeScalars where scalars.count < Policy.eventDetailMax {
            scalars.append(isKept(scalar) ? scalar : "-")
        }
        return String(String.UnicodeScalarView(scalars))
    }

    /// One log line: the instant, the code and, when it is not empty, the detail.
    public static func line(epoch: Int, code: EventCode, detail: String) -> String {
        let cleaned = detailText(detail)
        return "\(utcText(epoch: epoch)) \(code.rawValue)" + (cleaned.isEmpty ? "" : " \(cleaned)")
    }

    /// The newest `newest` lines (200 on the phone).
    public static func keep(_ lines: [String], newest: Int = Policy.logMaxLines) -> [String] {
        guard newest > 0 else { return [] }
        return lines.count > newest ? Array(lines.suffix(newest)) : lines
    }

    private static func isKept(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar {
        case "A"..."Z", "a"..."z", "0"..."9", ".", "_", ":", "=", "-": true
        default: false
        }
    }

    private static func two(_ value: Int) -> String {
        value < 10 ? "0\(value)" : "\(value)"
    }
}
