/// The Home screen's counts (B-21).
public struct HomeCounts: Sendable, Equatable {
    public let alertCount: Int
    public let alertRows: [String]
    public let expiringSoon: Int
    public let lowStock: Int
    public let almostEmpty: Int

    public init(alertCount: Int, alertRows: [String], expiringSoon: Int, lowStock: Int, almostEmpty: Int) {
        self.alertCount = alertCount
        self.alertRows = alertRows
        self.expiringSoon = expiringSoon
        self.lowStock = lowStock
        self.almostEmpty = almostEmpty
    }
}

/// B-21: the Home counts and the cook-next card.
public enum HomeRules {
    /// The banner count and its first three names, and the three cards' counts.
    public static func counts(rows: [Row], today: CalendarDay) -> HomeCounts {
        let sorted = StockRules.sorted(rows, today: today)
        let alert = sorted.filter { row in
            Expiry.isInAlert(daysLeft: Expiry.daysLeft(expiry: row.expiry, today: today))
        }
        var expiring = 0
        var low = 0
        var almost = 0
        for row in rows {
            let days = Expiry.daysLeft(expiry: row.expiry, today: today)
            if Expiry.isInExpiringCard(daysLeft: days) { expiring += 1 }
            switch StockRules.state(quantity: row.quantity, startingQuantity: row.startingQuantity) {
            case .lowStock: low += 1
            case .almostEmpty: almost += 1
            case nil: break
            }
        }
        return HomeCounts(
            alertCount: alert.count,
            alertRows: alert.prefix(3).map(\.name),
            expiringSoon: expiring,
            lowStock: low,
            almostEmpty: almost
        )
    }

    /// The first recipe of the order that can be cooked now (Ready Now or Smart Swap).
    public static func cookNext(_ ordered: [Match]) -> Match? {
        ordered.first { $0.tier == .readyNow || $0.tier == .smartSwap }
    }

    /// The card's second line: what it uses up, or the status line.
    public static func cookNextLine(_ match: Match, content: ContentBundle) -> String {
        if match.rescued.isEmpty {
            return Matching.statusLine(match, content: content)
        }
        let names = match.rescued.map { content.ingredient($0)?.name.lowercased() ?? $0 }
        if names.count == 1 { return "Uses your \(names[0])" }
        if names.count == 2 { return "Uses your \(names[0]) and \(names[1])" }
        return "Uses your \(names[0]), \(names[1]) and \(names.count - 2) more"
    }
}
