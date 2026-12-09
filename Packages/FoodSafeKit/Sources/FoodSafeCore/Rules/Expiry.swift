/// B-01, B-02 and B-03: days left, the alert thresholds and the expiry texts.
public enum Expiry {
    /// B-01: the calendar days from today to the expiry day.
    public static func daysLeft(expiry: CalendarDay, today: CalendarDay) -> Int {
        expiry.days(since: today)
    }

    /// B-02: the row counts on the Home card `Expiring Soon` (expired rows too).
    public static func isInExpiringCard(daysLeft: Int) -> Bool {
        daysLeft <= Policy.expiringSoonCardMaxDays
    }

    /// B-02: the row is in the alert set and in the daily reminder (expired rows too).
    public static func isInAlert(daysLeft: Int) -> Bool {
        daysLeft <= Policy.alertMaxDays
    }

    /// B-02: the ingredients of the rows that expire today or within two days,
    /// expired rows excluded.
    public static func useFirstIngredients(rows: [Row], today: CalendarDay) -> Set<String> {
        var result = Set<String>()
        for row in rows {
            guard let ingredientId = row.ingredientId else { continue }
            let days = daysLeft(expiry: row.expiry, today: today)
            if days >= 0, days <= Policy.alertMaxDays {
                result.insert(ingredientId)
            }
        }
        return result
    }

    /// B-03: `Expired` below 0, `Soon` from 0 to 3, none above.
    public static func badge(daysLeft: Int) -> Badge? {
        if daysLeft < 0 { return .expired }
        if daysLeft <= Policy.soonBadgeMaxDays { return .soon }
        return nil
    }

    /// B-03: the one line under an inventory row.
    public static func expiryText(daysLeft: Int, isEstimate: Bool) -> String {
        let mark = isEstimate ? "~" : ""
        if daysLeft < 0 {
            let days = -daysLeft
            return "Expired \(days) \(days == 1 ? "day" : "days") ago"
        }
        if daysLeft == 0 { return "Exp: today" }
        if daysLeft == 1 { return "Exp: \(mark)1 day" }
        if daysLeft < 60 { return "Exp: \(mark)\(daysLeft) days" }
        if daysLeft < 365 { return "Exp: \(mark)\(daysLeft / 30) months" }
        let years = daysLeft / 365
        return "Exp: \(mark)\(years) \(years == 1 ? "year" : "years")"
    }

    /// B-03: the detail text of the Use First list.
    public static func expiresInText(daysLeft: Int, isEstimate: Bool) -> String {
        let mark = isEstimate ? "~" : ""
        if daysLeft < 0 {
            let days = -daysLeft
            return "Expired \(days) \(days == 1 ? "day" : "days") ago"
        }
        if daysLeft == 0 { return "Expires today" }
        return "Expires in \(mark)\(daysLeft) \(daysLeft == 1 ? "day" : "days")"
    }
}
