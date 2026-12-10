import FoodSafeCore
import Foundation
import SwiftData


/// The stock operations of DATA-MODEL §6.
extension KitchenStore {
    /// Every row that passes I-11 to I-13, with its resolved name. No order is
    /// promised: Core sorts (B-12).
    public func stock() throws -> [StockRecord] {
        let rows = try fetch(FetchDescriptor<StoredRow>())
        var perId: [String: Int] = [:]
        for row in rows { perId[row.id, default: 0] += 1 }
        var result: [StockRecord] = []
        var hasInvalid = false
        for row in rows {
            guard StoredChecks.rowIsValid(row), perId[row.id, default: 0] == 1,
                  let record = stockRecord(row)
            else {
                hasInvalid = true
                continue
            }
            result.append(record)
        }
        if hasInvalid { reportOnce(.row) }
        return result
    }

    /// Cleans and checks the draft, checks I-14, and adds one row.
    public func add(_ draft: RowDraft, at: Int) throws -> StockRecord {
        let name = StoredText.name(draft.name)
        let notes = StoredText.note(draft.notes)
        guard !name.isEmpty else { throw invalid("name", check: .row) }
        if let ingredientId = draft.ingredientId {
            guard content.ingredient(ingredientId) != nil else { throw invalid("ingredient", check: .row) }
        }
        guard let hundredths = DecimalSupport.scaledInt(draft.quantity, scale: 2),
              (1...StoreLimits.maxQuantityHundredths).contains(hundredths)
        else { throw invalid("quantity", check: .row) }
        guard try storedRowCount() < StoreLimits.maxRows else { throw WriteError.full }

        let id = makeId()
        let stored = StoredRow(
            id: id,
            ingredientId: draft.ingredientId,
            name: name,
            quantityHundredths: hundredths,
            startingHundredths: hundredths,
            unitRaw: draft.unit.rawValue,
            zoneRaw: draft.zone.rawValue,
            expiryDay: draft.expiry.dayNumber,
            addedAt: at,
            isEstimate: draft.isEstimate,
            notes: notes
        )
        context.insert(stored)
        try commitChanges("add")
        let quantity = DecimalSupport.ratio(hundredths, 100)
        return StockRecord(
            row: Row(
                id: id,
                ingredientId: draft.ingredientId,
                name: resolvedName(ingredientId: draft.ingredientId, storedName: name),
                quantity: quantity,
                startingQuantity: quantity,
                unit: draft.unit,
                zone: draft.zone,
                expiry: draft.expiry,
                addedAt: at,
                isEstimate: draft.isEstimate
            ),
            notes: notes
        )
    }

    /// Replaces quantity, unit, zone, expiry, notes and the estimate flag;
    /// the id, the ingredient and `addedAt` stay.
    public func update(id: String, _ draft: RowDraft) throws -> StockRecord {
        guard let stored = try storedRow(id: id) else { throw WriteError.notFound }
        let notes = StoredText.note(draft.notes)
        guard let hundredths = DecimalSupport.scaledInt(draft.quantity, scale: 2),
              (1...StoreLimits.maxQuantityHundredths).contains(hundredths)
        else { throw invalid("quantity", check: .row) }
        let cleanedName = StoredText.name(draft.name)
        if stored.ingredientId == nil {
            guard !cleanedName.isEmpty else { throw invalid("name", check: .row) }
            stored.name = cleanedName
        } else {
            stored.name = StoredText.name(resolvedName(ingredientId: stored.ingredientId, storedName: stored.name))
        }
        stored.quantityHundredths = hundredths
        stored.startingHundredths = max(stored.startingHundredths, hundredths)
        stored.unitRaw = draft.unit.rawValue
        stored.zoneRaw = draft.zone.rawValue
        stored.expiryDay = draft.expiry.dayNumber
        stored.notes = notes
        stored.isEstimate = draft.isEstimate
        guard let record = stockRecord(stored) else {
            context.rollback()
            throw invalid("row", check: .row)
        }
        try commitChanges("update")
        return record
    }

    /// Removes one row, and for `usedUp` and `thrownAway` writes one outcome in
    /// the same save (B-18).
    public func remove(id: String, kind: RemovalKind, at: Int, today: CalendarDay) throws -> Removal {
        guard let stored = try storedRow(id: id) else { throw WriteError.notFound }
        guard StoredChecks.rowIsValid(stored), let record = stockRecord(stored) else {
            throw invalid("row", check: .row)
        }
        var outcomeId: String?
        switch kind {
        case .delete:
            break
        case .usedUp, .thrownAway:
            let outcome = StoredOutcome(
                id: makeId(),
                outcomeRaw: (kind == .usedUp ? Outcome.used : Outcome.thrownAway).rawValue,
                sourceRaw: OutcomeSource.manual.rawValue,
                ingredientId: stored.ingredientId,
                name: StoredText.name(record.row.name),
                quantityHundredths: stored.quantityHundredths,
                unitRaw: stored.unitRaw,
                zoneRaw: stored.zoneRaw,
                daysLeftAtEvent: Expiry.daysLeft(expiry: record.row.expiry, today: today),
                instant: at,
                dayNumber: today.dayNumber
            )
            context.insert(outcome)
            outcomeId = outcome.id
        }
        context.delete(stored)
        try commitChanges("remove")
        return Removal(record: record, outcomeId: outcomeId)
    }

    /// The Undo of `remove`: puts the row back with the same id and every
    /// field, and deletes the outcome that the removal holds, in one save.
    public func restore(_ removal: Removal) throws {
        guard try storedRowCount() < StoreLimits.maxRows else { throw WriteError.full }
        guard try storedRow(id: removal.record.id) == nil else { throw invalid("row", check: .row) }
        let row = removal.record.row
        guard let quantity = DecimalSupport.scaledInt(row.quantity, scale: 2),
              let starting = DecimalSupport.scaledInt(row.startingQuantity, scale: 2),
              (1...StoreLimits.maxQuantityHundredths).contains(quantity)
        else { throw invalid("quantity", check: .row) }
        let stored = StoredRow(
            id: row.id,
            ingredientId: row.ingredientId,
            name: StoredText.name(row.name),
            quantityHundredths: quantity,
            startingHundredths: max(starting, quantity),
            unitRaw: row.unit.rawValue,
            zoneRaw: row.zone.rawValue,
            expiryDay: row.expiry.dayNumber,
            addedAt: row.addedAt,
            isEstimate: row.isEstimate,
            notes: StoredText.note(removal.record.notes)
        )
        guard StoredChecks.rowIsValid(stored) else { throw invalid("row", check: .row) }
        context.insert(stored)
        if let outcomeId = removal.outcomeId {
            let descriptor = FetchDescriptor<StoredOutcome>(predicate: #Predicate { $0.id == outcomeId })
            for outcome in try fetch(descriptor) { context.delete(outcome) }
        }
        try commitChanges("restore")
    }

    /// Stores a confirmed cook (B-16): the removed rows, the shrunk rows, the
    /// outcomes, and the end of the session, in one save.
    public func applyCook(_ result: CookResult, from before: [Row], at: Int, today: CalendarDay) throws {
        var toDelete: [StoredRow] = []
        var toUpdate: [(StoredRow, Int)] = []
        for row in before {
            if let after = result.rows.first(where: { $0.id == row.id }) {
                guard after.quantity != row.quantity else { continue }
                guard let stored = try storedRow(id: row.id) else { continue }
                guard let hundredths = DecimalSupport.scaledInt(after.quantity, scale: 2),
                      (0...StoreLimits.maxQuantityHundredths).contains(hundredths)
                else { throw invalid("quantity", check: .row) }
                toUpdate.append((stored, hundredths))
            } else if let stored = try storedRow(id: row.id) {
                toDelete.append(stored)
            }
        }
        var events: [(OutcomeEvent, Int)] = []
        for event in result.events {
            guard let hundredths = DecimalSupport.scaledInt(event.quantity, scale: 2),
                  (1...StoreLimits.maxQuantityHundredths).contains(hundredths)
            else { throw invalid("quantity", check: .event) }
            events.append((event, hundredths))
        }

        for stored in toDelete { context.delete(stored) }
        for (stored, hundredths) in toUpdate { stored.quantityHundredths = hundredths }
        for (event, hundredths) in events {
            context.insert(StoredOutcome(
                id: makeId(),
                outcomeRaw: event.outcome.rawValue,
                sourceRaw: event.source.rawValue,
                ingredientId: event.ingredientId,
                name: StoredText.name(event.name),
                quantityHundredths: hundredths,
                unitRaw: event.unit.rawValue,
                zoneRaw: event.zone.rawValue,
                daysLeftAtEvent: event.daysLeftAtEvent,
                instant: at,
                dayNumber: today.dayNumber
            ))
        }
        for session in try fetch(FetchDescriptor<StoredSession>()) { context.delete(session) }
        for timer in try fetch(FetchDescriptor<StoredTimer>()) { context.delete(timer) }
        try commitChanges("cook")
        sink(.cookFinish, "used=\(toDelete.count + toUpdate.count)")
    }

    /// Adds the starter rows, all or none, and sets `starterDone`; an empty
    /// list only sets it (the person skipped).
    public func applyStarter(_ ingredients: [Ingredient], today: CalendarDay, at: Int) throws {
        if !ingredients.isEmpty {
            guard try storedRowCount() + ingredients.count <= StoreLimits.maxRows else {
                throw WriteError.full
            }
        }
        var starterRows: [(row: Row, quantity: Int, starting: Int)] = []
        for ingredient in ingredients {
            let row = StarterList.row(for: ingredient, today: today, id: makeId(), addedAt: at)
            guard let quantity = DecimalSupport.scaledInt(row.quantity, scale: 2),
                  let starting = DecimalSupport.scaledInt(row.startingQuantity, scale: 2),
                  (1...StoreLimits.maxQuantityHundredths).contains(quantity),
                  starting >= quantity
            else { throw invalid("quantity", check: .row) }
            starterRows.append((row, quantity, starting))
        }
        for starter in starterRows {
            context.insert(StoredRow(
                id: starter.row.id,
                ingredientId: starter.row.ingredientId,
                name: StoredText.name(starter.row.name),
                quantityHundredths: starter.quantity,
                startingHundredths: starter.starting,
                unitRaw: starter.row.unit.rawValue,
                zoneRaw: starter.row.zone.rawValue,
                expiryDay: starter.row.expiry.dayNumber,
                addedAt: starter.row.addedAt,
                isEstimate: starter.row.isEstimate,
                notes: ""
            ))
        }
        let settings = try currentSettings()
        settings.starterDone = true
        settings.revision += 1
        try commitChanges("starter")
        if !ingredients.isEmpty { sink(.starterApply, "n=\(ingredients.count)") }
    }

    /// The stored row of an id, or nil.
    func storedRow(id: String) throws -> StoredRow? {
        let descriptor = FetchDescriptor<StoredRow>(predicate: #Predicate { $0.id == id })
        return try fetch(descriptor).first
    }

    /// The number of stored rows, valid or not.
    func storedRowCount() throws -> Int {
        do {
            return try context.fetchCount(FetchDescriptor<StoredRow>())
        } catch {
            throw openFailure(error)
        }
    }

    /// The catalog's current name when the ingredient is in the content, the
    /// stored name otherwise (DATA-MODEL §2).
    func resolvedName(ingredientId: String?, storedName: String) -> String {
        guard let ingredientId, let ingredient = content.ingredient(ingredientId) else {
            return storedName
        }
        return ingredient.name
    }

    /// The Core row of a stored row, or nil when a raw value is outside its list.
    func stockRecord(_ stored: StoredRow) -> StockRecord? {
        guard let unit = MeasureUnit(rawValue: stored.unitRaw),
              let zone = StorageZone(rawValue: stored.zoneRaw)
        else { return nil }
        return StockRecord(
            row: Row(
                id: stored.id,
                ingredientId: stored.ingredientId,
                name: resolvedName(ingredientId: stored.ingredientId, storedName: stored.name),
                quantity: DecimalSupport.ratio(stored.quantityHundredths, 100),
                startingQuantity: DecimalSupport.ratio(stored.startingHundredths, 100),
                unit: unit,
                zone: zone,
                expiry: CalendarDay(dayNumber: stored.expiryDay),
                addedAt: stored.addedAt,
                isEstimate: stored.isEstimate
            ),
            notes: stored.notes
        )
    }
}
