/// Whole seconds of an instant, for the epoch-second parameters of Data
/// (`addedAt`, `at`, `now`). A clock that is not finite or is out of the Int
/// range reads as 0 or as the largest half, never a trap (C-8).
enum EpochSeconds {
    static func whole(_ now: Double) -> Int {
        guard now.isFinite else { return 0 }
        return Int(min(max(now, 0), Double(Int.max / 2)))
    }
}
