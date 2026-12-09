import Foundation

/// The invariants of CORE-API §3.1 that the shipped content must obey, checked
/// in the table's order by `ContentBundle.decode`.
extension ContentBundle {
    func checkInvariants() throws(ContentError) {
        try checkIds()
        try checkIngredients()
        try checkLines()
        try checkRecipes()
        try checkSteps()
        try checkArtIds()
        try checkClusters()
        try checkClusterMembership()
        try checkFactors()
        try checkMissingFactors()
        try checkTimers()
    }

    /// I-01: every id has the shape and is unique within its list.
    private func checkIds() throws(ContentError) {
        var seen = Set<String>()
        for ingredient in ingredients {
            guard Self.isId(ingredient.id), seen.insert(ingredient.id).inserted else {
                throw .badId(ingredient.id)
            }
        }
        seen = []
        for recipe in recipes {
            guard Self.isId(recipe.id), seen.insert(recipe.id).inserted else {
                throw .badId(recipe.id)
            }
        }
        seen = []
        for cluster in clusters {
            guard Self.isId(cluster.id), seen.insert(cluster.id).inserted else {
                throw .badId(cluster.id)
            }
        }
    }

    /// I-02.
    private func checkIngredients() throws(ContentError) {
        for ingredient in ingredients {
            let name = TextSupport.trimmed(ingredient.name, scalars: Policy.queryTrim)
            guard !name.isEmpty,
                  ingredient.typicalShelfDays >= 1,
                  ingredient.defaultQuantity > 0,
                  Self.hasAtMostTwoDecimals(ingredient.defaultQuantity),
                  ingredient.aliases.allSatisfy({ !$0.isEmpty })
            else { throw .badIngredient(ingredient.id) }
            if let clusterId = ingredient.clusterId, !clusters.contains(where: { $0.id == clusterId }) {
                throw .badIngredient(ingredient.id)
            }
        }
    }

    /// I-03.
    private func checkLines() throws(ContentError) {
        for recipe in recipes {
            var seen = Set<String>()
            for line in recipe.lines {
                guard ingredient(line.ingredientId) != nil,
                      line.amount > 0,
                      Self.hasAtMostTwoDecimals(line.amount),
                      seen.insert(line.ingredientId).inserted
                else { throw .badLine("\(recipe.id)/\(line.ingredientId)") }
            }
        }
    }

    /// I-04.
    private func checkRecipes() throws(ContentError) {
        for recipe in recipes {
            let title = TextSupport.trimmed(recipe.title, scalars: Policy.queryTrim)
            guard !title.isEmpty,
                  recipe.baseServings >= 1,
                  recipe.totalMinutes >= 1,
                  recipe.lines.contains(where: { !$0.isOptional }),
                  !recipe.steps.isEmpty
            else { throw .badRecipe(recipe.id) }
        }
    }

    /// I-05.
    private func checkSteps() throws(ContentError) {
        for recipe in recipes {
            let lineIngredients = Set(recipe.lines.map(\.ingredientId))
            for (index, step) in recipe.steps.enumerated() {
                let place = "\(recipe.id)/\(index + 1)"
                let title = TextSupport.trimmed(step.title, scalars: Policy.queryTrim)
                let instruction = TextSupport.trimmed(step.instruction, scalars: Policy.queryTrim)
                guard !title.isEmpty, !instruction.isEmpty else { throw .badStep(place) }
                var seen = Set<String>()
                for ingredientId in step.ingredientIds {
                    guard lineIngredients.contains(ingredientId), seen.insert(ingredientId).inserted else {
                        throw .badStep(place)
                    }
                }
                if let timer = step.timerSeconds, timer < 1 { throw .badStep(place) }
            }
        }
    }

    /// I-06.
    private func checkArtIds() throws(ContentError) {
        for ingredient in ingredients {
            guard Self.isArtId(ingredient.artId) else { throw .badArtId(ingredient.artId) }
        }
        for recipe in recipes {
            guard Self.isArtId(recipe.heroArtId) else { throw .badArtId(recipe.heroArtId) }
            for step in recipe.steps {
                guard Self.isArtId(step.pictureId) else { throw .badArtId(step.pictureId) }
            }
        }
    }

    /// I-07.
    private func checkClusters() throws(ContentError) {
        for cluster in clusters {
            guard cluster.memberIds.count >= 2,
                  cluster.memberIds.allSatisfy({ ingredient($0) != nil }),
                  Set(cluster.memberIds).count == cluster.memberIds.count,
                  cluster.reasons.count == 2,
                  cluster.reasons.allSatisfy({ !TextSupport.trimmed($0, scalars: Policy.queryTrim).isEmpty })
            else { throw .badCluster(cluster.id) }
        }
    }

    /// I-08.
    private func checkClusterMembership() throws(ContentError) {
        var membership: [String: String] = [:]
        for cluster in clusters {
            for member in cluster.memberIds {
                guard membership[member] == nil else { throw .badCluster(cluster.id) }
                membership[member] = cluster.id
            }
        }
        for ingredient in ingredients {
            if let clusterId = ingredient.clusterId {
                guard membership[ingredient.id] == clusterId else { throw .badCluster(clusterId) }
            } else if let clusterId = membership[ingredient.id] {
                throw .badCluster(clusterId)
            }
        }
        for (member, clusterId) in membership {
            guard ingredient(member)?.clusterId == clusterId else { throw .badCluster(clusterId) }
        }
    }

    /// I-09.
    private func checkFactors() throws(ContentError) {
        var triples = Set<FactorTriple>()
        for factor in factors {
            let place = "\(factor.fromId)/\(factor.fromUnit.rawValue)/\(factor.toId)"
            guard let from = ingredient(factor.fromId),
                  let to = ingredient(factor.toId),
                  let clusterId = from.clusterId,
                  let cluster = clusters.first(where: { $0.id == clusterId }),
                  cluster.memberIds.contains(factor.fromId),
                  cluster.memberIds.contains(factor.toId),
                  factor.fromId != factor.toId,
                  factor.amountPerFromUnit > 0,
                  Self.hasAtMostSixDecimals(factor.amountPerFromUnit),
                  factor.toUnit.kind == to.defaultUnit.kind,
                  triples.insert(FactorTriple(from: factor.fromId, unit: factor.fromUnit, to: factor.toId)).inserted
            else { throw .badFactor(place) }
        }
    }

    /// I-10.
    private func checkMissingFactors() throws(ContentError) {
        for cluster in clusters {
            for member in cluster.memberIds {
                let units = Set(recipes.flatMap { recipe in
                    recipe.lines.filter { $0.ingredientId == member }.map(\.unit)
                })
                for unit in units {
                    for other in cluster.memberIds where other != member {
                        guard let otherCatalog = ingredient(other) else { continue }
                        if unit.kind != otherCatalog.defaultUnit.kind,
                           factor(from: member, unit: unit, to: other) == nil {
                            throw .missingFactor("\(member)/\(unit.rawValue)/\(other)")
                        }
                    }
                }
            }
        }
    }

    /// I-19.
    private func checkTimers() throws(ContentError) {
        for recipe in recipes {
            for (index, step) in recipe.steps.enumerated() {
                if let timer = step.timerSeconds, timer >= 3600, timer % 60 != 0 {
                    throw .badTimer("\(recipe.id)/\(index + 1)")
                }
            }
        }
    }

    // MARK: - Shapes

    private struct FactorTriple: Hashable {
        let from: String
        let unit: MeasureUnit
        let to: String
    }

    private static func isId(_ text: String) -> Bool {
        let scalars = Array(text.unicodeScalars)
        guard let first = scalars.first, ("a"..."z").contains(first), scalars.count <= 40 else { return false }
        return scalars.allSatisfy { isIdScalar($0) }
    }

    private static func isIdScalar(_ scalar: Unicode.Scalar) -> Bool {
        ("a"..."z").contains(scalar) || ("0"..."9").contains(scalar) || scalar == "-"
    }

    private static func isArtId(_ text: String) -> Bool {
        let parts = text.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 2 else { return false }
        return parts.allSatisfy { part in
            !part.isEmpty && part.unicodeScalars.allSatisfy { isIdScalar($0) }
        }
    }

    private static func hasAtMostTwoDecimals(_ value: Decimal) -> Bool {
        DecimalSupport.roundHalfUp(value, scale: 2) == value
    }

    private static func hasAtMostSixDecimals(_ value: Decimal) -> Bool {
        DecimalSupport.roundHalfUp(value, scale: 6) == value
    }
}
