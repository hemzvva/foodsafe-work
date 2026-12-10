import FoodSafeCore
import Foundation

/// The saved MetricKit payloads: one JSON file per arrival under
/// `Application Support/FoodSafe/Diagnostics/` (FIELD-QUALITY §3.5, §5).
///
/// An arrival with a count above zero becomes `diag-<epoch>-<n>.json`, the
/// folder is pruned to what a report could attach, and one event is written for
/// each nonzero count. A failure to write is swallowed on purpose: the log and
/// the diagnostic files are never the cause of a problem (FIELD-QUALITY §1
/// rule 5).
public actor DiagnosticsStore {
    /// The folder under the field folder (ARCHITECTURE §8).
    public static var defaultFolder: URL {
        EventLogStore.defaultFolder.appending(path: "Diagnostics", directoryHint: .isDirectory)
    }

    private let folder: URL
    private let clock: @Sendable () -> Int
    private let sink: any EventSink
    private var lastEpoch: Int?
    private var countInEpoch = 0

    public init(
        folder: URL = DiagnosticsStore.defaultFolder,
        clock: @escaping @Sendable () -> Int,
        sink: any EventSink
    ) {
        self.folder = folder
        self.clock = clock
        self.sink = sink
    }

    /// Saves one arrival, prunes the folder and writes its events.
    public func save(_ arrival: DiagnosticArrival) async {
        guard arrival.hasContent else { return }
        let epoch = clock()
        if lastEpoch == epoch {
            countInEpoch += 1
        } else {
            lastEpoch = epoch
            countInEpoch = 1
        }
        let url = folder.appending(path: "diag-\(epoch)-\(countInEpoch).json", directoryHint: .notDirectory)
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try arrival.json.write(to: url, options: .atomic)
        } catch {
            // FIELD-QUALITY §1 rule 5: no event, no alert, no retry.
            return
        }
        prune()
        let counts = [("crash=", arrival.crash), ("hang=", arrival.hang), ("cpu=", arrival.cpu), ("disk=", arrival.disk)]
        for (prefix, count) in counts where count > 0 {
            await sink.record(.diagReceived, "\(prefix)\(count)")
        }
    }

    /// The sizes of the saved files in bytes, newest first.
    public func sizes() -> [Int] {
        Self.files(in: folder).map(\.size)
    }

    /// Keeps the newest files that the attachment plan would take, and at
    /// least the newest one (FIELD-QUALITY §3.5).
    private func prune() {
        let files = Self.files(in: folder)
        let plan = ProblemReport.attachmentPlan(sizes: files.map(\.size))
        let keep = max(plan.files, 1)
        for file in files.dropFirst(keep) {
            do {
                try FileManager.default.removeItem(at: file.url)
            } catch {
                // FIELD-QUALITY §1 rule 5: the next save tries again.
            }
        }
    }

    /// The files whose name is `diag-<epoch>-<n>.json`, newest first; another
    /// name is ignored and a folder that cannot be read is empty.
    private static func files(in folder: URL) -> [(url: URL, size: Int)] {
        guard let names = try? FileManager.default.contentsOfDirectory(atPath: folder.path) else { return [] }
        var found: [(epoch: Int, number: Int, url: URL, size: Int)] = []
        for name in names {
            guard let order = order(of: name) else { continue }
            let url = folder.appending(path: name, directoryHint: .notDirectory)
            let size = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
            found.append((order.epoch, order.number, url, size))
        }
        found.sort { a, b in
            if a.epoch != b.epoch { return a.epoch > b.epoch }
            return a.number > b.number
        }
        return found.map { (url: $0.url, size: $0.size) }
    }

    /// The epoch and the counter of a diagnostic file name.
    private static func order(of name: String) -> (epoch: Int, number: Int)? {
        guard name.hasPrefix("diag-"), name.hasSuffix(".json") else { return nil }
        let middle = name.dropFirst("diag-".count).dropLast(".json".count)
        let parts = middle.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 2, let epoch = Int(parts[0]), let number = Int(parts[1]) else { return nil }
        return (epoch, number)
    }
}
