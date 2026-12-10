import FoodSafeCore
import Foundation
import SwiftData


/// The session and timer operations of DATA-MODEL §6.
extension KitchenStore {
    /// The stored session with its timers, ordered by step, or nil.
    public func session() throws -> SessionRecord? {
        guard let session = try fetch(FetchDescriptor<StoredSession>()).first else { return nil }
        guard let swaps = SessionSwaps.decode(session.swapsText) else {
            reportOnce(.session)
            return nil
        }
        let timers = try fetch(FetchDescriptor<StoredTimer>()).sorted { $0.stepPosition < $1.stepPosition }
        return SessionRecord(
            recipeId: session.recipeId,
            servings: session.servings,
            currentStep: session.currentStep,
            swaps: swaps,
            startedAt: session.startedAt,
            touchedAt: session.touchedAt,
            timers: timers.map {
                TimerRecord(
                    stepPosition: $0.stepPosition,
                    times: TimerTimes(startedAt: $0.startedAt, duration: $0.duration, endsAt: $0.endsAt),
                    alarmId: $0.alarmId
                )
            }
        )
    }

    /// Stores a session at step 1, with no timer.
    public func startSession(recipeId: String, servings: Int, swaps: [String: String], now: Double) throws {
        guard try fetch(FetchDescriptor<StoredSession>()).isEmpty else { throw WriteError.sessionExists }
        guard content.recipe(recipeId) != nil else { throw invalid("recipe", check: .session) }
        guard (1...StoreLimits.maxServings).contains(servings) else {
            throw invalid("servings", check: .session)
        }
        for (ingredientId, memberId) in swaps {
            guard StoredChecks.isContentId(ingredientId), StoredChecks.isContentId(memberId) else {
                throw invalid("recipe", check: .session)
            }
        }
        for timer in try fetch(FetchDescriptor<StoredTimer>()) { context.delete(timer) }
        context.insert(StoredSession(
            recipeId: recipeId,
            servings: servings,
            currentStep: 1,
            swapsText: SessionSwaps.encode(swaps),
            startedAt: now,
            touchedAt: now
        ))
        try commitChanges("session")
        sink(.cookStart, recipeId)
    }

    /// Sets the current step and touches the session.
    public func setStep(_ step: Int, now: Double) throws {
        guard let session = try currentSession() else { throw WriteError.notFound }
        guard let recipe = content.recipe(session.recipeId) else { throw invalid("recipe", check: .session) }
        guard (1...recipe.steps.count).contains(step) else { throw invalid("step", check: .session) }
        session.currentStep = step
        session.touchedAt = now
        try commitChanges("session")
    }

    /// Starts the timer of a step, replacing one it already had, and touches
    /// the session.
    public func startTimer(step: Int, seconds: Int, now: Double) throws -> TimerRecord {
        guard let session = try currentSession() else { throw WriteError.notFound }
        guard let recipe = content.recipe(session.recipeId) else { throw invalid("recipe", check: .session) }
        guard (1...recipe.steps.count).contains(step) else { throw invalid("step", check: .session) }
        guard seconds >= 1 else { throw invalid("seconds", check: .timer) }
        let times = Timers.start(now: now, seconds: seconds)
        for old in try timers(step: step) { context.delete(old) }
        context.insert(StoredTimer(
            stepPosition: step,
            startedAt: times.startedAt,
            duration: times.duration,
            endsAt: times.endsAt,
            alarmId: nil
        ))
        session.touchedAt = now
        try commitChanges("timer")
        sink(.timerStart, "\(step)")
        return TimerRecord(stepPosition: step, times: times, alarmId: nil)
    }

    /// `+1 min` on the step's timer, and touches the session.
    public func extendTimer(step: Int, now: Double) throws -> TimerRecord {
        guard let session = try currentSession() else { throw WriteError.notFound }
        guard let timer = try timers(step: step).first else { throw WriteError.notFound }
        let times = Timers.plusMinute(TimerTimes(
            startedAt: timer.startedAt,
            duration: timer.duration,
            endsAt: timer.endsAt
        ))
        timer.startedAt = times.startedAt
        timer.duration = times.duration
        timer.endsAt = times.endsAt
        session.touchedAt = now
        try commitChanges("timer")
        sink(.timerExtend, "\(step)")
        return TimerRecord(stepPosition: step, times: times, alarmId: timer.alarmId)
    }

    /// Deletes the step's timer and touches the session; nothing when the
    /// step has none.
    public func removeTimer(step: Int, now: Double) throws {
        guard let session = try currentSession() else { throw WriteError.notFound }
        let timers = try timers(step: step)
        guard !timers.isEmpty else { return }
        for timer in timers { context.delete(timer) }
        session.touchedAt = now
        try commitChanges("timer")
    }

    /// Stores the system alarm id of the step's timer, in lower case, or nil
    /// after it was cancelled.
    public func setAlarmId(step: Int, _ id: String?) throws {
        guard try currentSession() != nil else { throw WriteError.notFound }
        guard let timer = try timers(step: step).first else { throw WriteError.notFound }
        timer.alarmId = id?.lowercased()
        try commitChanges("timer")
    }

    /// Sets `touchedAt` of the session.
    public func touch(now: Double) throws {
        guard let session = try currentSession() else { throw WriteError.notFound }
        session.touchedAt = now
        try commitChanges("session")
    }

    /// Deletes the session and every timer; nothing when there is no session.
    public func endSession() throws {
        let sessions = try fetch(FetchDescriptor<StoredSession>())
        guard !sessions.isEmpty else { return }
        for session in sessions { context.delete(session) }
        for timer in try fetch(FetchDescriptor<StoredTimer>()) { context.delete(timer) }
        try commitChanges("session")
    }

    /// Drops a session untouched for more than six hours with no running
    /// timer (B-22); returns whether it did.
    public func discardSessionIfIdle(now: Double) throws -> Bool {
        guard let session = try currentSession() else { return false }
        let timers = try fetch(FetchDescriptor<StoredTimer>())
        guard Timers.isSessionDiscarded(
            now: now,
            lastTouchedAt: session.touchedAt,
            timerEnds: timers.map(\.endsAt)
        ) else { return false }
        for stored in try fetch(FetchDescriptor<StoredSession>()) { context.delete(stored) }
        for timer in timers { context.delete(timer) }
        try commitChanges("session")
        sink(.cookDiscard, "")
        return true
    }

    /// The one stored session, or nil.
    func currentSession() throws -> StoredSession? {
        try fetch(FetchDescriptor<StoredSession>()).first
    }

    /// The stored timers of a step.
    func timers(step: Int) throws -> [StoredTimer] {
        try fetch(FetchDescriptor<StoredTimer>(predicate: #Predicate { $0.stepPosition == step }))
    }
}
