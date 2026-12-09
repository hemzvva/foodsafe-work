/// A running timer's three numbers, in seconds of the system clock (B-22).
public struct TimerTimes: Sendable, Equatable {
    public let startedAt: Double
    public let duration: Double
    public let endsAt: Double

    public init(startedAt: Double, duration: Double, endsAt: Double) {
        self.startedAt = startedAt
        self.duration = duration
        self.endsAt = endsAt
    }
}

/// B-22: what a cooking timer reads. Seconds are the one `Double` of Core.
public enum Timers {
    /// A timer started now for the given number of seconds.
    public static func start(now: Double, seconds: Int) -> TimerTimes {
        let duration = Double(seconds)
        return TimerTimes(startedAt: now, duration: duration, endsAt: now + duration)
    }

    /// `+1 min`: the duration and the end both grow.
    public static func plusMinute(_ timer: TimerTimes) -> TimerTimes {
        let added = Double(Policy.timerExtendSeconds)
        return TimerTimes(
            startedAt: timer.startedAt,
            duration: timer.duration + added,
            endsAt: timer.endsAt + added
        )
    }

    /// Seconds left, never below 0; a value that is not finite reads as 0.
    public static func remaining(_ timer: TimerTimes, now: Double) -> Double {
        guard timer.endsAt.isFinite, now.isFinite else { return 0 }
        return max(timer.endsAt - now, 0)
    }

    /// The ring: the elapsed share of the duration, held between 0 and 1;
    /// 1 when the duration is 0 or less or a value is not finite.
    public static func fill(_ timer: TimerTimes, now: Double) -> Double {
        guard timer.startedAt.isFinite, timer.duration.isFinite, timer.endsAt.isFinite, now.isFinite,
              timer.duration > 0
        else { return 1 }
        return max(0, min(1, (now - timer.startedAt) / timer.duration))
    }

    /// `03:42 left`, `1:00:00 left`, or `Time's up`; the remaining seconds are
    /// rounded up before they are split.
    public static func label(_ timer: TimerTimes, now: Double) -> String {
        let left = remaining(timer, now: now)
        guard left > 0 else { return "Time's up" }
        let whole = Int(left.rounded(.up))
        let hours = whole / 3600
        let rest = whole % 3600
        let minutes = rest / 60
        let seconds = rest % 60
        if hours > 0 {
            return "\(hours):\(pad(minutes)):\(pad(seconds)) left"
        }
        return "\(pad(minutes)):\(pad(seconds)) left"
    }

    /// The length on a start button: `8 min`, `1 min 30 sec`, `1 h 30 min`.
    /// A value below 0 reads as 0 sec; an hour or more is a whole number of minutes.
    public static func idleText(seconds: Int) -> String {
        let value = max(seconds, 0)
        if value < 60 { return "\(value) sec" }
        if value < 3600 {
            let minutes = value / 60
            let rest = value % 60
            return rest == 0 ? "\(minutes) min" : "\(minutes) min \(rest) sec"
        }
        let hours = value / 3600
        let minutes = (value % 3600) / 60
        return minutes == 0 ? "\(hours) h" : "\(hours) h \(minutes) min"
    }

    /// A session untouched for more than six hours, with no running timer, is discarded.
    public static func isSessionDiscarded(now: Double, lastTouchedAt: Double, timerEnds: [Double]) -> Bool {
        now - lastTouchedAt > Double(Policy.sessionIdleSeconds) && !timerEnds.contains { $0 > now }
    }

    /// `Cook the pasta · Tomato Pasta`.
    public static func alarmTitle(stepTitle: String, recipeTitle: String) -> String {
        "\(stepTitle) · \(recipeTitle)"
    }

    private static func pad(_ value: Int) -> String {
        value < 10 ? "0\(value)" : "\(value)"
    }
}
