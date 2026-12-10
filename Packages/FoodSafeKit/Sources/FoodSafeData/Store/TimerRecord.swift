import FoodSafeCore

/// One step timer of the session, as Data returns it (DATA-MODEL §3).
public struct TimerRecord: Sendable, Equatable {
    /// The step, from 1.
    public let stepPosition: Int
    /// The three numbers of the timer (B-22).
    public let times: TimerTimes
    /// The system alarm that rings at the end, or nil until it is scheduled.
    public let alarmId: String?

    /// A timer from its step, its times and its alarm.
    public init(stepPosition: Int, times: TimerTimes, alarmId: String?) {
        self.stepPosition = stepPosition
        self.times = times
        self.alarmId = alarmId
    }
}
