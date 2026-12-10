import FoodSafeCore

/// The checks of the stored invariants I-11 to I-18 (DATA-MODEL §4).
///
/// Each function checks one record on its own; the check of DATA-MODEL §7
/// adds the rules that need the whole store (unique ids, one session, a timer
/// with its session).
enum StoredChecks {
    /// I-13: 0001-01-01 ... 9999-12-31 as day numbers.
    static let dayRange = CalendarDay.first.dayNumber...CalendarDay.last.dayNumber
    /// I-13: epoch seconds from 1970-01-01 to the last second of 9999-12-31.
    static let instantRange = 0...((CalendarDay.last.dayNumber + 1) * 86_400 - 1)
    /// I-15: the widest days-left value of an outcome.
    static let daysLeftRange = -3_652_058...3_652_058

    /// The shape of I-01: `^[a-z][a-z0-9-]{0,39}$`.
    static func isContentId(_ text: String) -> Bool {
        let scalars = Array(text.unicodeScalars)
        guard (1...40).contains(scalars.count), let first = scalars.first, isLowercaseLetter(first) else {
            return false
        }
        return scalars.dropFirst().allSatisfy { isLowercaseLetter($0) || isDigit($0) || $0 == "-" }
    }

    /// A UUID in lower case, `8-4-4-4-12` hexadecimal digits (CORE-API §2.5).
    static func isLowercaseUUID(_ text: String) -> Bool {
        let scalars = Array(text.unicodeScalars)
        guard scalars.count == 36 else { return false }
        for (index, scalar) in scalars.enumerated() {
            if index == 8 || index == 13 || index == 18 || index == 23 {
                guard scalar == "-" else { return false }
            } else {
                guard isDigit(scalar) || (0x61...0x66).contains(scalar.value) else { return false }
            }
        }
        return true
    }

    /// I-11, I-12 and I-13 for one row, without the uniqueness of its id.
    static func rowIsValid(_ row: FoodSafeSchemaV1.StoredRow) -> Bool {
        guard isLowercaseUUID(row.id) else { return false }
        guard !FieldText.hasControl(row.name), FieldText.scalarCount(row.name) <= StoreLimits.maxNameScalars,
              !FieldText.clean(row.name, max: StoreLimits.maxNameScalars).isEmpty
        else { return false }
        guard !FieldText.hasControl(row.notes), FieldText.scalarCount(row.notes) <= StoreLimits.maxNoteScalars
        else { return false }
        if let ingredientId = row.ingredientId, !isContentId(ingredientId) { return false }
        guard (1...StoreLimits.maxQuantityHundredths).contains(row.quantityHundredths),
              row.quantityHundredths <= row.startingHundredths,
              row.startingHundredths <= StoreLimits.maxQuantityHundredths
        else { return false }
        guard MeasureUnit(rawValue: row.unitRaw) != nil, StorageZone(rawValue: row.zoneRaw) != nil,
              dayRange.contains(row.expiryDay), instantRange.contains(row.addedAt)
        else { return false }
        return true
    }

    /// I-15 for one outcome.
    static func outcomeIsValid(_ outcome: FoodSafeSchemaV1.StoredOutcome) -> Bool {
        guard isLowercaseUUID(outcome.id),
              Outcome(rawValue: outcome.outcomeRaw) != nil,
              OutcomeSource(rawValue: outcome.sourceRaw) != nil
        else { return false }
        if let ingredientId = outcome.ingredientId, !isContentId(ingredientId) { return false }
        guard (1...StoreLimits.maxNameScalars).contains(FieldText.scalarCount(outcome.name)),
              (1...StoreLimits.maxQuantityHundredths).contains(outcome.quantityHundredths),
              MeasureUnit(rawValue: outcome.unitRaw) != nil,
              StorageZone(rawValue: outcome.zoneRaw) != nil,
              daysLeftRange.contains(outcome.daysLeftAtEvent),
              instantRange.contains(outcome.instant),
              dayRange.contains(outcome.dayNumber)
        else { return false }
        return true
    }

    /// I-16 for one session, given the content for its recipe.
    static func sessionIsValid(_ session: FoodSafeSchemaV1.StoredSession, content: ContentBundle) -> Bool {
        guard let recipe = content.recipe(session.recipeId) else { return false }
        guard (1...StoreLimits.maxServings).contains(session.servings),
              (1...recipe.steps.count).contains(session.currentStep),
              SessionSwaps.decode(session.swapsText) != nil,
              session.startedAt.isFinite,
              session.touchedAt.isFinite
        else { return false }
        return true
    }

    /// I-17 for one timer, given the number of steps of its session's recipe:
    /// the times only, not the alarm id (which the check repairs, not deletes).
    static func timerTimesAreValid(_ timer: FoodSafeSchemaV1.StoredTimer, stepCount: Int) -> Bool {
        guard (1...stepCount).contains(timer.stepPosition) else { return false }
        guard timer.startedAt.isFinite, timer.duration.isFinite, timer.endsAt.isFinite else { return false }
        guard timer.duration >= 1, timer.duration == timer.duration.rounded() else { return false }
        return abs(timer.endsAt - (timer.startedAt + timer.duration)) <= StoreLimits.timerSumTolerance
    }

    /// I-17: an alarm id is nil or a lower-case UUID.
    static func isAlarmIdValid(_ id: String?) -> Bool {
        guard let id else { return true }
        return isLowercaseUUID(id)
    }

    /// I-18 for one settings record.
    static func settingsIsValid(_ settings: FoodSafeSchemaV1.StoredSettings) -> Bool {
        (0...1439).contains(settings.reminderMinute) && settings.revision >= 0
    }

    /// I-18 for one saved-recipe record.
    static func savedIsValid(_ saved: FoodSafeSchemaV1.StoredSaved) -> Bool {
        isContentId(saved.recipeId)
    }

    private static func isLowercaseLetter(_ scalar: Unicode.Scalar) -> Bool {
        (0x61...0x7A).contains(scalar.value)
    }

    private static func isDigit(_ scalar: Unicode.Scalar) -> Bool {
        (0x30...0x39).contains(scalar.value)
    }
}
