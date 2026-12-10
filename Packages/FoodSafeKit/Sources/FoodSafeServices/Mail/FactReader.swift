import FoodSafeCore

/// Reads each fact of the problem report from the system (FIELD-QUALITY §3.3).
///
/// One small function per fact, each returning an optional and none throwing: a
/// read that fails gives nil, which the report prints as `unknown` (B-25). The
/// real type is `SystemFactReader`; a test uses a fake.
public protocol FactReader: Sendable {
    /// Collects every fact into one record.
    ///
    /// The note and the two values that only the screen knows (its text size
    /// and whether Reduce Motion is on) come from S-19.
    func collect(note: String?, textSize: String?, reduceMotion: Bool?) async -> ReportRecord
}
