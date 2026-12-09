import Foundation

/// One local notification of the daily reminder.
public struct DigestRequest: Sendable, Equatable {
    public let identifier: String
    public let title: String
    public let body: String

    public init(identifier: String, title: String, body: String) {
        self.identifier = identifier
        self.title = title
        self.body = body
    }
}

/// B-17: the daily reminder, one request for each day that has something to say.
public enum DailyReminder {
    /// The requests for the next `Policy.digestDays` days, today included.
    ///
    /// Today gets no request when the minute of the day is at or after the
    /// reminder time. The identifier carries the day; Services builds the
    /// trigger from it and the reminder minute.
    public static func requests(
        rows: [Row],
        today: CalendarDay,
        nowMinute: Int,
        reminderMinute: Int = Policy.defaultReminderMinute
    ) -> [DigestRequest] {
        var requests: [DigestRequest] = []
        for offset in 0..<Policy.digestDays {
            let day = today.adding(days: offset)
            if offset == 0, nowMinute >= reminderMinute { continue }
            var entries: [(days: Int, name: String)] = []
            for row in rows {
                let days = Expiry.daysLeft(expiry: row.expiry, today: day)
                if days >= 0, days <= Policy.alertMaxDays {
                    entries.append((days, row.name))
                }
            }
            guard !entries.isEmpty else { continue }
            entries.sort { a, b in
                if a.days != b.days { return a.days < b.days }
                let keyA = SortKey(lowercasing: a.name)
                let keyB = SortKey(lowercasing: b.name)
                if keyA != keyB { return keyA < keyB }
                return SortKey(verbatim: a.name) < SortKey(verbatim: b.name)
            }
            var names: [String] = []
            var seen = Set<String>()
            for entry in entries where seen.insert(entry.name.lowercased()).inserted {
                names.append(entry.name)
            }
            requests.append(DigestRequest(
                identifier: "digest-\(day.iso)",
                title: "Use these first",
                body: body(for: names)
            ))
        }
        return requests
    }

    private static func body(for names: [String]) -> String {
        if names.count == 1 { return "Close to its date: \(names.first ?? "")." }
        if names.count == 2 { return "Close to their date: \(listText(names))." }
        if names.count == 3 { return "Close to their date: \(listText(names))." }
        let firstThree = names.prefix(3).joined(separator: ", ")
        return "Close to their date: \(firstThree) and \(names.count - 3) more."
    }

    /// `A`, `A and B`, `A, B and C`.
    private static func listText(_ names: [String]) -> String {
        if names.count <= 1 { return names.first ?? "" }
        if names.count == 2 { return "\(names.first ?? "") and \(names.dropFirst().first ?? "")" }
        let head = names.prefix(names.count - 1).joined(separator: ", ")
        return "\(head) and \(names.last ?? "")"
    }
}
