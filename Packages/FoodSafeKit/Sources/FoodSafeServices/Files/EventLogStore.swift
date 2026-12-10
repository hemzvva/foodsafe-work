import FoodSafeCore
import Foundation

/// The event log on the phone: one file of short lines under
/// `Application Support/FoodSafe/` (FIELD-QUALITY §4, B-26).
///
/// One actor is the only writer. Each `record` makes the line with Core's
/// `EventLog.line`, keeps the newest `Policy.logMaxLines` lines and writes the
/// file in one atomic write, so the file is never half a line.
///
/// A failure to read or write the file is swallowed on purpose: the log is
/// never the cause of a problem (FIELD-QUALITY §1 rule 5, CODING-STANDARDS §1
/// rule 5).
public actor EventLogStore: EventSink {
    /// The file name under the folder.
    public static let fileName = "events.log"

    /// The folder of the field files: `Application Support/FoodSafe/`
    /// (ARCHITECTURE §8).
    public static var defaultFolder: URL {
        URL.applicationSupportDirectory.appending(path: "FoodSafe", directoryHint: .isDirectory)
    }

    private let folder: URL
    private let clock: @Sendable () -> Int

    /// A log in the folder given, with the clock that stamps each line.
    ///
    /// The clock is a service (C-6): this type never reads `Date()` itself.
    public init(folder: URL = EventLogStore.defaultFolder, clock: @escaping @Sendable () -> Int) {
        self.folder = folder
        self.clock = clock
    }

    /// The file the lines are written to.
    public var fileURL: URL {
        folder.appending(path: Self.fileName, directoryHint: .notDirectory)
    }

    /// Makes the line of the event, keeps the newest lines and writes them.
    public func record(_ code: EventCode, _ detail: String = "") {
        let line = EventLog.line(epoch: clock(), code: code, detail: detail)
        write(EventLog.keep(readLines() + [line]))
    }

    /// Every line of the file, oldest first; none when it cannot be read.
    public func lines() -> [String] {
        readLines()
    }

    // The three functions below are the one place where a failure is ignored
    // on purpose: the log is never the cause of a problem (FIELD-QUALITY §1
    // rule 5). They never throw to a caller.

    private func readLines() -> [String] {
        guard let data = try? Data(contentsOf: fileURL),
              let text = String(data: data, encoding: .utf8)
        else { return [] }
        var lines = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        while lines.last == "" { lines.removeLast() }
        return lines
    }

    private func write(_ lines: [String]) {
        let text = lines.joined(separator: "\n")
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try text.write(to: fileURL, atomically: true, encoding: .utf8)
        } catch {
            // Swallowed by FIELD-QUALITY §1 rule 5: no event, no alert, no retry.
        }
    }
}
