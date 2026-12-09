/// B-23: the plain text that the Share action hands to the system.
public enum ShareText {
    /// The recipe's title and servings, then the lines the screen shows as missing;
    /// nil when nothing is missing.
    public static func text(
        recipe: Recipe,
        servings: Int,
        shown: [ShownState],
        content: ContentBundle
    ) -> String? {
        var body: [String] = []
        for (line, state) in zip(recipe.lines, shown) {
            guard state == .missing || state == .missingOptional else { continue }
            let amount = Amounts.amountText(
                Amounts.scaled(line.amount, servings: servings, base: recipe.baseServings),
                unit: line.unit
            )
            let name = content.ingredient(line.ingredientId)?.name ?? line.ingredientId
            let optional = state == .missingOptional ? " (optional)" : ""
            body.append("• \(name) — \(amount)\(optional)")
        }
        guard !body.isEmpty else { return nil }
        let head = "For \(recipe.title) (\(servings) \(servings == 1 ? "serving" : "servings")):"
        return ([head] + body).joined(separator: "\n")
    }
}
