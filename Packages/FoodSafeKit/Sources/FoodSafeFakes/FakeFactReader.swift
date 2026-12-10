#if DEBUG
import FoodSafeCore
import FoodSafeServices

/// The fact reader for tests: returns a settable record and keeps what
/// `collect` was given.
public actor FakeFactReader: FactReader {
    /// What S-19 passed to `collect`.
    public struct Inputs: Sendable, Equatable {
        public let note: String?
        public let textSize: String?
        public let reduceMotion: Bool?
    }

    public private(set) var record: ReportRecord
    public private(set) var inputs: [Inputs] = []

    public init(record: ReportRecord = ReportRecord()) {
        self.record = record
    }

    public func setRecord(_ value: ReportRecord) {
        record = value
    }

    public func collect(note: String?, textSize: String?, reduceMotion: Bool?) async -> ReportRecord {
        inputs.append(Inputs(note: note, textSize: textSize, reduceMotion: reduceMotion))
        return record
    }
}
#endif
