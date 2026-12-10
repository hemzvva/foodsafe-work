import FoodSafeCore
import SwiftData

/// The check of DATA-MODEL §7, run by `open` and by the tests through the
/// back door.
extension KitchenStore {
    /// Reads the rows, the session, the timers, the settings and the saved
    /// recipes, repairs what the table says, and reports each failing word
    /// once per launch. The outcomes are checked when they are read.
    func runCheck() throws {
        try checkRows()
        try checkSessionAndTimers()
        try checkSettings()
        try checkSaved()
    }

    private func checkRows() throws {
        let rows = try fetch(FetchDescriptor<FoodSafeSchemaV1.StoredRow>())
        var perId: [String: Int] = [:]
        for row in rows { perId[row.id, default: 0] += 1 }
        let hasInvalid = rows.contains { row in
            !StoredChecks.rowIsValid(row) || perId[row.id, default: 0] > 1
        }
        if hasInvalid { reportOnce(.row) }
    }

    private func checkSessionAndTimers() throws {
        let sessions = try fetch(FetchDescriptor<FoodSafeSchemaV1.StoredSession>())
        let timers = try fetch(FetchDescriptor<FoodSafeSchemaV1.StoredTimer>())

        let sessionIsInvalid: Bool
        if sessions.count > 1 {
            sessionIsInvalid = true
        } else if let session = sessions.first {
            sessionIsInvalid = !StoredChecks.sessionIsValid(session, content: content)
        } else {
            sessionIsInvalid = false
        }

        if sessionIsInvalid {
            reportOnce(.session)
            for session in sessions { context.delete(session) }
            for timer in timers { context.delete(timer) }
            try commitChanges("session")
            return
        }

        guard let session = sessions.first else {
            guard !timers.isEmpty else { return }
            reportOnce(.timer)
            for timer in timers { context.delete(timer) }
            try commitChanges("timer")
            return
        }

        guard let recipe = content.recipe(session.recipeId) else { return }
        var stepCounts: [Int: Int] = [:]
        for timer in timers { stepCounts[timer.stepPosition, default: 0] += 1 }
        var badTimers = Set<ObjectIdentifier>()
        var repairedAlarm = false
        for timer in timers {
            let isDuplicate = stepCounts[timer.stepPosition, default: 0] > 1
            if isDuplicate || !StoredChecks.timerTimesAreValid(timer, stepCount: recipe.steps.count) {
                badTimers.insert(ObjectIdentifier(timer))
            } else if !StoredChecks.isAlarmIdValid(timer.alarmId) {
                // The least destructive repair: the timer is good, only its
                // alarm id is not (I-17, D-X-73).
                timer.alarmId = nil
                repairedAlarm = true
            }
        }
        guard !badTimers.isEmpty || repairedAlarm else { return }
        reportOnce(.timer)
        for timer in timers where badTimers.contains(ObjectIdentifier(timer)) {
            context.delete(timer)
        }
        try commitChanges("timer")
    }

    private func checkSettings() throws {
        let all = try fetch(FetchDescriptor<FoodSafeSchemaV1.StoredSettings>())
        guard let kept = all.max(by: { $0.revision < $1.revision }) else {
            context.insert(KitchenStore.freshSettings())
            try commitChanges("settings")
            return
        }
        var changed = false
        if all.count > 1 {
            reportOnce(.settings)
            for extra in all where extra !== kept {
                context.delete(extra)
                changed = true
            }
        }
        if !StoredChecks.settingsIsValid(kept) {
            reportOnce(.settings)
            kept.reminderMinute = Policy.defaultReminderMinute
            kept.revision = 0
            changed = true
        }
        if changed { try commitChanges("settings") }
    }

    private func checkSaved() throws {
        let all = try fetch(FetchDescriptor<FoodSafeSchemaV1.StoredSaved>())
        var seen = Set<String>()
        var bad: [FoodSafeSchemaV1.StoredSaved] = []
        for record in all {
            if !StoredChecks.savedIsValid(record) || !seen.insert(record.recipeId).inserted {
                bad.append(record)
            }
        }
        guard !bad.isEmpty else { return }
        reportOnce(.saved)
        for record in bad { context.delete(record) }
        try commitChanges("saved")
    }
}
