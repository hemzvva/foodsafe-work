import Foundation

/// What a cook proposes to take from one line (B-16).
public struct Proposal: Sendable, Equatable {
    public let lineIndex: Int
    /// The ingredient that is taken: the line's own or the chosen member.
    public let ingredientId: String
    public let kind: ProposalKind
    /// In `unit`; 0 for a presence proposal.
    public let amount: Decimal
    public let unit: MeasureUnit
    /// In `unit`; 0 for a presence proposal.
    public let stock: Decimal
    /// Presence proposals only: the row that expires first.
    public let rowId: String?

    public init(
        lineIndex: Int,
        ingredientId: String,
        kind: ProposalKind,
        amount: Decimal,
        unit: MeasureUnit,
        stock: Decimal,
        rowId: String?
    ) {
        self.lineIndex = lineIndex
        self.ingredientId = ingredientId
        self.kind = kind
        self.amount = amount
        self.unit = unit
        self.stock = stock
        self.rowId = rowId
    }
}

/// One outcome written by a cook (B-18).
public struct OutcomeEvent: Sendable, Equatable {
    public let outcome: Outcome
    public let source: OutcomeSource
    public let ingredientId: String?
    public let name: String
    public let quantity: Decimal
    public let unit: MeasureUnit
    public let zone: StorageZone
    public let daysLeftAtEvent: Int

    public init(
        outcome: Outcome,
        source: OutcomeSource,
        ingredientId: String?,
        name: String,
        quantity: Decimal,
        unit: MeasureUnit,
        zone: StorageZone,
        daysLeftAtEvent: Int
    ) {
        self.outcome = outcome
        self.source = source
        self.ingredientId = ingredientId
        self.name = name
        self.quantity = quantity
        self.unit = unit
        self.zone = zone
        self.daysLeftAtEvent = daysLeftAtEvent
    }
}

/// The rows after a cook, and the events of the rows it removed.
public struct CookResult: Sendable, Equatable {
    public let rows: [Row]
    public let events: [OutcomeEvent]

    public init(rows: [Row], events: [OutcomeEvent]) {
        self.rows = rows
        self.events = events
    }
}

/// B-16: what a cook takes, and how.
public enum Cooking {
    /// One proposal per line, in the recipe's order, for the ingredients the kitchen holds.
    public static func propose(
        recipe: Recipe,
        servings: Int,
        swaps: [String: String],
        rows: [Row],
        content: ContentBundle,
        today: CalendarDay
    ) -> [Proposal] {
        var proposals: [Proposal] = []
        for (index, line) in recipe.lines.enumerated() {
            let ingredientId: String
            let amount: Decimal
            let unit: MeasureUnit
            if let substitute = swaps[line.ingredientId] {
                guard let quantity = Substitution.amount(
                    of: line,
                    servings: servings,
                    base: recipe.baseServings,
                    substituteId: substitute,
                    content: content
                ) else { continue }
                ingredientId = substitute
                amount = quantity.amount
                unit = quantity.unit
            } else {
                ingredientId = line.ingredientId
                amount = Amounts.scaled(line.amount, servings: servings, base: recipe.baseServings)
                unit = line.unit
            }
            let lineAmount = Amounts.displayed(amount, unit: unit)
            let own = Availability.rows(of: ingredientId, in: rows, today: today).sorted(by: rowOrder)
            guard let first = own.first else { continue }
            if own.contains(where: { $0.unit.kind != unit.kind }) {
                proposals.append(Proposal(
                    lineIndex: index,
                    ingredientId: ingredientId,
                    kind: .presence,
                    amount: 0,
                    unit: unit,
                    stock: 0,
                    rowId: first.id
                ))
                continue
            }
            var stock = Decimal(0)
            for row in own {
                if let converted = Amounts.convert(row.quantity, from: row.unit, to: unit) {
                    stock += converted
                }
            }
            proposals.append(Proposal(
                lineIndex: index,
                ingredientId: ingredientId,
                kind: .amount,
                amount: min(lineAmount, stock),
                unit: unit,
                stock: stock,
                rowId: nil
            ))
        }
        return proposals
    }

    /// Takes the proposals from the rows, in order; an emptied row is removed and writes an event,
    /// a shrunk row keeps its starting quantity and writes nothing.
    public static func apply(
        _ proposals: [Proposal],
        presenceOn: Set<String>,
        to rows: [Row],
        today: CalendarDay
    ) -> CookResult {
        var working = rows
        var events: [OutcomeEvent] = []

        func event(for row: Row) -> OutcomeEvent {
            OutcomeEvent(
                outcome: .used,
                source: .cook,
                ingredientId: row.ingredientId,
                name: row.name,
                quantity: row.quantity,
                unit: row.unit,
                zone: row.zone,
                daysLeftAtEvent: Expiry.daysLeft(expiry: row.expiry, today: today)
            )
        }

        for proposal in proposals {
            if proposal.kind == .presence {
                if let rowId = proposal.rowId, presenceOn.contains(rowId),
                   let index = working.firstIndex(where: { $0.id == rowId }) {
                    events.append(event(for: working[index]))
                    working.remove(at: index)
                }
                continue
            }
            var remaining = proposal.amount
            let order = Availability.rows(of: proposal.ingredientId, in: working, today: today).sorted(by: rowOrder)
            for row in order {
                if remaining <= 0 { break }
                guard let inRowUnit = Amounts.convert(remaining, from: proposal.unit, to: row.unit) else { continue }
                let take = min(inRowUnit, row.quantity)
                let newQuantity = DecimalSupport.roundHalfUp(row.quantity - take, scale: 2)
                if let taken = Amounts.convert(take, from: row.unit, to: proposal.unit) {
                    remaining -= taken
                }
                guard let index = working.firstIndex(where: { $0.id == row.id }) else { continue }
                if newQuantity == 0 {
                    events.append(event(for: working[index]))
                    working.remove(at: index)
                } else {
                    let old = working[index]
                    working[index] = Row(
                        id: old.id,
                        ingredientId: old.ingredientId,
                        name: old.name,
                        quantity: newQuantity,
                        startingQuantity: old.startingQuantity,
                        unit: old.unit,
                        zone: old.zone,
                        expiry: old.expiry,
                        addedAt: old.addedAt,
                        isEstimate: old.isEstimate
                    )
                }
            }
        }
        return CookResult(rows: working, events: events)
    }

    /// `You have 450 g` under a proposal (S-16).
    public static func stockLine(for proposal: Proposal, rows: [Row], today: CalendarDay) -> String {
        if proposal.kind == .amount {
            return "You have " + Amounts.amountText(proposal.stock, unit: proposal.unit)
        }
        let fresh = rows.filter { Expiry.daysLeft(expiry: $0.expiry, today: today) >= 0 }
        return AddPicker.youHave(rows: fresh, ingredientId: proposal.ingredientId) ?? ""
    }

    /// Expiry day, then added-at, then id (B-16 step 3).
    static func rowOrder(_ a: Row, _ b: Row) -> Bool {
        if a.expiry != b.expiry { return a.expiry < b.expiry }
        if a.addedAt != b.addedAt { return a.addedAt < b.addedAt }
        return SortKey(verbatim: a.id) < SortKey(verbatim: b.id)
    }
}
