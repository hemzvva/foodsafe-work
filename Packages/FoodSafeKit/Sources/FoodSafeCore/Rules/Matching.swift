import Foundation

/// How one line of a recipe stands against the kitchen (B-08).
public enum LineStatus: Sendable, Equatable {
    case have
    case swap(substituteId: String)
    case missing
    case missingOptional

    /// The state the screen shows.
    public var shown: ShownState {
        switch self {
        case .have: .have
        case .swap: .swap
        case .missing: .missing
        case .missingOptional: .missingOptional
        }
    }
}

/// A recipe matched against the kitchen (B-08).
public struct Match: Sendable, Equatable {
    public let recipe: Recipe
    public let servings: Int
    /// One for each line of the recipe, in the recipe's order.
    public let statuses: [LineStatus]
    public let tier: MatchTier?
    /// The use-first ingredients behind the `have` and `swap` lines, line order, each once.
    public let rescued: [String]

    public init(recipe: Recipe, servings: Int, statuses: [LineStatus], tier: MatchTier?, rescued: [String]) {
        self.recipe = recipe
        self.servings = servings
        self.statuses = statuses
        self.tier = tier
        self.rescued = rescued
    }

    /// The number of required lines that are missing.
    public var requiredMissing: Int {
        statuses.filter { $0 == .missing }.count
    }

    /// The number of optional lines that are missing.
    public var optionalMissing: Int {
        statuses.filter { $0 == .missingOptional }.count
    }
}

/// B-08 and B-09: matching a recipe against the kitchen and ordering the results.
public enum Matching {
    /// The status of every line and the tier, from the required lines only.
    public static func match(
        _ recipe: Recipe,
        servings: Int,
        rows: [Row],
        content: ContentBundle,
        today: CalendarDay
    ) -> Match {
        var statuses: [LineStatus] = []
        for line in recipe.lines {
            let amount = Amounts.scaled(line.amount, servings: servings, base: recipe.baseServings)
            if Availability.isAvailable(ingredientId: line.ingredientId, amount: amount, unit: line.unit, rows: rows, today: today) {
                statuses.append(.have)
                continue
            }
            if line.isOptional {
                statuses.append(.missingOptional)
                continue
            }
            var substitute: String?
            for member in content.clusterMembers(of: line.ingredientId) ?? [] where member != line.ingredientId {
                guard let quantity = Substitution.amount(
                    of: line,
                    servings: servings,
                    base: recipe.baseServings,
                    substituteId: member,
                    content: content
                ) else { continue }
                if Availability.isAvailable(ingredientId: member, amount: quantity.amount, unit: quantity.unit, rows: rows, today: today) {
                    substitute = member
                    break
                }
            }
            statuses.append(substitute.map { .swap(substituteId: $0) } ?? .missing)
        }
        let requiredMissing = statuses.filter { $0 == .missing }.count
        let tier: MatchTier?
        if requiredMissing == 0 {
            tier = statuses.contains { if case .swap = $0 { true } else { false } } ? .smartSwap : .readyNow
        } else if requiredMissing <= Policy.kMissing {
            tier = .almostReady
        } else {
            tier = nil
        }
        let useFirst = Expiry.useFirstIngredients(rows: rows, today: today)
        var effective: [String] = []
        for (status, line) in zip(statuses, recipe.lines) {
            switch status {
            case .have: effective.append(line.ingredientId)
            case .swap(let substituteId): effective.append(substituteId)
            case .missing, .missingOptional: break
            }
        }
        var rescued: [String] = []
        for id in effective where useFirst.contains(id) && !rescued.contains(id) {
            rescued.append(id)
        }
        return Match(recipe: recipe, servings: servings, statuses: statuses, tier: tier, rescued: rescued)
    }

    /// The second line of a suggestion card (B-08).
    public static func statusLine(_ match: Match, content: ContentBundle) -> String {
        let lines = match.recipe.lines
        if match.tier == .readyNow {
            let optionalNames = zip(match.statuses, lines).compactMap { status, line -> String? in
                guard status == .missingOptional else { return nil }
                return name(line.ingredientId, in: content) + " (optional)"
            }
            return optionalNames.isEmpty ? "All ingredients available" : "Missing: " + optionalNames.joined(separator: ", ")
        }
        if match.tier == .smartSwap {
            let pairs = zip(match.statuses, lines).compactMap { status, line -> String? in
                guard case .swap(let substituteId) = status else { return nil }
                return "\(name(line.ingredientId, in: content)) → \(name(substituteId, in: content))"
            }
            return "Swap: " + pairs.joined(separator: ", ")
        }
        let requiredNames = zip(match.statuses, lines).compactMap { status, line -> String? in
            status == .missing ? name(line.ingredientId, in: content) : nil
        }
        let optionalNames = zip(match.statuses, lines).compactMap { status, line -> String? in
            status == .missingOptional ? name(line.ingredientId, in: content) + " (optional)" : nil
        }
        if match.tier == .almostReady {
            return "Missing: " + (requiredNames + optionalNames).joined(separator: ", ")
        }
        if requiredNames.count > 3 {
            return "Missing: \(requiredNames.prefix(3).joined(separator: ", ")) and \(requiredNames.count - 3) more"
        }
        return "Missing: " + requiredNames.joined(separator: ", ")
    }

    /// B-09: tier, more rescued first, fewer missing lines, minutes, title in lower case, id.
    public static func order(_ matches: [Match]) -> [Match] {
        matches.sorted { a, b in
            let tierA = tierIndex(a.tier)
            let tierB = tierIndex(b.tier)
            if tierA != tierB { return tierA < tierB }
            if a.rescued.count != b.rescued.count { return a.rescued.count > b.rescued.count }
            let missingA = missingCount(a)
            let missingB = missingCount(b)
            if missingA != missingB { return missingA < missingB }
            if a.recipe.totalMinutes != b.recipe.totalMinutes { return a.recipe.totalMinutes < b.recipe.totalMinutes }
            let titleA = SortKey(lowercasing: a.recipe.title)
            let titleB = SortKey(lowercasing: b.recipe.title)
            if titleA != titleB { return titleA < titleB }
            return SortKey(verbatim: a.recipe.id) < SortKey(verbatim: b.recipe.id)
        }
    }

    /// Every recipe, matched at the given servings (or its base) and ordered (B-09).
    public static func suggestions(
        content: ContentBundle,
        rows: [Row],
        today: CalendarDay,
        servings: [String: Int]
    ) -> [Match] {
        let matches = content.recipes.map { recipe in
            match(recipe, servings: servings[recipe.id] ?? recipe.baseServings, rows: rows, content: content, today: today)
        }
        return order(matches)
    }

    /// The heading of one of the three tabs (B-09).
    public static func tierTitle(_ tier: MatchTier) -> String {
        switch tier {
        case .readyNow: "Ready Now"
        case .almostReady: "Almost Ready"
        case .smartSwap: "Smart Swap"
        }
    }

    /// The label of a tier tab: the heading and the count in brackets (B-09).
    public static func tierTabText(_ tier: MatchTier, count: Int) -> String {
        "\(tierTitle(tier)) (\(count))"
    }

    private static func name(_ id: String, in content: ContentBundle) -> String {
        content.ingredient(id)?.name.lowercased() ?? id
    }

    private static func tierIndex(_ tier: MatchTier?) -> Int {
        switch tier {
        case .readyNow: 0
        case .almostReady: 1
        case .smartSwap: 2
        case nil: 3
        }
    }

    private static func missingCount(_ match: Match) -> Int {
        match.tier == nil ? match.requiredMissing : match.requiredMissing + match.optionalMissing
    }
}
