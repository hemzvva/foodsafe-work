import Foundation

/// B-11 and B-12: the state of a row, the inventory order and the search.
public enum StockRules {
    /// B-11: Almost Empty at a fifth or less of the starting quantity, Low
    /// Stock at a half or less.
    public static func state(quantity: Decimal, startingQuantity: Decimal) -> StockState? {
        if quantity * 5 <= startingQuantity { return .almostEmpty }
        if quantity * 2 <= startingQuantity { return .lowStock }
        return nil
    }

    /// B-12: days left (fewest first), then name in lower case, then added-at, then id.
    public static func sorted(_ rows: [Row], today: CalendarDay) -> [Row] {
        rows.sorted { a, b in
            let daysA = Expiry.daysLeft(expiry: a.expiry, today: today)
            let daysB = Expiry.daysLeft(expiry: b.expiry, today: today)
            if daysA != daysB { return daysA < daysB }
            let nameA = SortKey(lowercasing: a.name)
            let nameB = SortKey(lowercasing: b.name)
            if nameA != nameB { return nameA < nameB }
            if a.addedAt != b.addedAt { return a.addedAt < b.addedAt }
            return SortKey(verbatim: a.id) < SortKey(verbatim: b.id)
        }
    }

    /// B-12: the trimmed, lower-cased text matches the name, with an optional zone filter;
    /// it keeps the order of the list it is given.
    public static func search(_ rows: [Row], text: String, zone: StorageZone?) -> [Row] {
        let query = TextSupport.trimmed(text, scalars: Policy.queryTrim).lowercased()
        return rows.filter { row in
            (query.isEmpty || row.name.lowercased().contains(query))
                && (zone == nil || row.zone == zone)
        }
    }
}
