import FoodSafeCore

/// One step timer of the session, as Data returns it (DATA-MODEL §3).
public struct TimerRecord: Sendable, Equatable {
    public let stepPosition: Int
    public let times: TimerTimes
    public let alarmId: String?

    public init(stepPosition: Int, times: TimerTimes, alarmId: String?) {
        self.stepPosition = stepPosition
        self.times = times
        self.alarmId = alarmId
    }
}
