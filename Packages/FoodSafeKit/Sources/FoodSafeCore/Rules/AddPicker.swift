import Foundation

/// B-27: the add picker's search and categories, the own-item row, the shelf
/// text and the owned text.
public enum AddPicker {
    /// The matching ingredient ids: name starts with, then name contains,
    /// then an alias contains; each group by name in lower case, then id.
    public static func search(_ query: String, in content: ContentBundle) -> [String] {
        let text = TextSupport.trimmed(query, scalars: Policy.queryTrim).lowercased()
        guard !text.isEmpty else { return [] }
        var startsWith: [Ingredient] = []
        var contains: [Ingredient] = []
        var alias: [Ingredient] = []
        for ingredient in content.ingredients {
            let name = ingredient.name.lowercased()
            if name.hasPrefix(text) {
                startsWith.append(ingredient)
            } else if name.contains(text) {
                contains.append(ingredient)
            } else if ingredient.aliases.contains(where: { $0.lowercased().contains(text) }) {
                alias.append(ingredient)
            }
        }
        return (startsWith.sorted(by: nameOrder) + contains.sorted(by: nameOrder) + alias.sorted(by: nameOrder)).map(\.id)
    }

    /// The ingredient ids of one category, by name in lower case, then id.
    public static func category(_ category: IngredientCategory, in content: ContentBundle) -> [String] {
        content.ingredients
            .filter { $0.category == category }
            .sorted(by: nameOrder)
            .map(\.id)
    }

    /// The text of the own-item row, or nil when it is not offered: the text is empty,
    /// or it names a catalog ingredient or one of its aliases.
    public static func customName(for query: String, in content: ContentBundle) -> String? {
        let text = TextSupport.trimmed(query, scalars: Policy.queryTrim)
        let lower = text.lowercased()
        guard !lower.isEmpty else { return nil }
        for ingredient in content.ingredients {
            if ingredient.name.lowercased() == lower { return nil }
            if ingredient.aliases.contains(where: { $0.lowercased() == lower }) { return nil }
        }
        return text
    }

    /// `You have 450 g` over every row of the ingredient, expired ones too, grouped by unit kind.
    public static func youHave(rows: [Row], ingredientId: String) -> String? {
        let own = rows
            .filter { $0.ingredientId == ingredientId }
            .sorted { a, b in
                if a.expiry != b.expiry { return a.expiry < b.expiry }
                if a.addedAt != b.addedAt { return a.addedAt < b.addedAt }
                return SortKey(lowercasing: a.id) < SortKey(lowercasing: b.id)
            }
        var groups: [(unit: MeasureUnit, total: Decimal)] = []
        for row in own {
            if let index = groups.firstIndex(where: { Amounts.isComparable($0.unit, row.unit) }) {
                if let converted = Amounts.convert(row.quantity, from: row.unit, to: groups[index].unit) {
                    groups[index].total += converted
                }
            } else {
                groups.append((row.unit, row.quantity))
            }
        }
        guard !groups.isEmpty else { return nil }
        let parts = groups.map { Amounts.amountText($0.total, unit: $0.unit) }
        if parts.count == 1 { return "You have \(parts[0])" }
        return "You have " + parts.dropLast().joined(separator: ", ") + " and " + (parts.last ?? "")
    }

    /// `about 5 days`, `about 2 months`, `about 1 year`: the thresholds of B-03,
    /// with a value below 1 read as 1.
    public static func aboutText(shelfDays: Int) -> String {
        let days = max(1, shelfDays)
        if days < 60 { return "about \(days) \(days == 1 ? "day" : "days")" }
        if days < 365 { return "about \(days / 30) months" }
        let years = days / 365
        return "about \(years) \(years == 1 ? "year" : "years")"
    }

    /// Name in lower case, then id in lower case (C-7).
    private static func nameOrder(_ a: Ingredient, _ b: Ingredient) -> Bool {
        let nameA = SortKey(lowercasing: a.name)
        let nameB = SortKey(lowercasing: b.name)
        if nameA != nameB { return nameA < nameB }
        return SortKey(lowercasing: a.id) < SortKey(lowercasing: b.id)
    }
}
