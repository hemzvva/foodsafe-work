import FoodSafeCore
import Foundation
import SwiftData

/// The one door to the stored data (DATA-MODEL §6).
///
/// Every operation runs on the main actor, checks its arguments, changes the
/// records, and ends with one commit: on success it may send its event code,
/// on failure it rolls back and throws `WriteError.saveFailed`. The store
/// never reads the clock and never makes a time zone; the caller passes
/// `at`, `today` or `now`.
@MainActor
public final class KitchenStore {
    /// The one way an event leaves Data (DATA-MODEL §6); Services writes it.
    public typealias EventSink = @Sendable (EventCode, String) -> Void

    let context: ModelContext
    /// The store keeps its container alive: the context alone does not.
    let container: ModelContainer
    let content: ContentBundle
    let sink: EventSink
    let makeId: () -> String
    let commit: (ModelContext) throws -> Void
    /// The fetch behind `rowCount()`; a test replaces it to make the count
    /// fail (DATA-MODEL §10 test 13).
    var countRows: (ModelContext, FetchDescriptor<FoodSafeSchemaV1.StoredRow>) throws -> Int = {
        try $0.fetchCount($1)
    }
    private var reportedChecks: Set<StateCheck> = []

    init(
        context: ModelContext,
        container: ModelContainer,
        content: ContentBundle,
        sink: @escaping EventSink,
        makeId: @escaping () -> String,
        commit: @escaping (ModelContext) throws -> Void
    ) {
        self.context = context
        self.container = container
        self.content = content
        self.sink = sink
        self.makeId = makeId
        self.commit = commit
    }

    /// Opens the store, switches autosave off, runs the check of DATA-MODEL §7
    /// and makes the settings record if there is none.
    ///
    /// The container is made by `makeContainer` (default: the V1 schema, the
    /// plan and a store on disk); a test passes an in-memory configuration, a
    /// failing closure, or a counting `makeId` and a failing `commit`.
    public static func open(
        content: ContentBundle,
        sink: @escaping EventSink,
        makeId: @escaping () -> String = { UUID().uuidString.lowercased() },
        commit: @escaping (ModelContext) throws -> Void = { try $0.save() },
        makeContainer: () throws -> ModelContainer = {
            try ModelContainer(
                for: Schema(versionedSchema: FoodSafeSchemaV1.self),
                migrationPlan: FoodSafeMigrationPlan.self
            )
        }
    ) throws -> KitchenStore {
        let container: ModelContainer
        do {
            container = try makeContainer()
        } catch {
            let nsError = error as NSError
            sink(.storeOpenFail, "\(nsError.domain):\(nsError.code)")
            throw StoreError.cannotOpen(domain: nsError.domain, code: nsError.code)
        }
        let context = container.mainContext
        context.autosaveEnabled = false
        let store = KitchenStore(
            context: context,
            container: container,
            content: content,
            sink: sink,
            makeId: makeId,
            commit: commit
        )
        try store.runCheck()
        return store
    }

    /// The back door of DATA-MODEL §10 test 11: the test target inserts a
    /// broken record through it, with `@testable import`.
    var testContext: ModelContext { context }

    /// The number of stored rows, valid or not, counted without fetching them
    /// (DATA-MODEL §8); nil when the count fails.
    public func rowCount() -> Int? {
        do {
            return try countRows(context, FetchDescriptor<FoodSafeSchemaV1.StoredRow>())
        } catch {
            return nil
        }
    }

    /// Sends `state.invalid` with the check's word once per launch, however
    /// many records fail (DATA-MODEL §7).
    func reportOnce(_ check: StateCheck) {
        guard reportedChecks.insert(check).inserted else { return }
        sink(.stateInvalid, check.rawValue)
    }

    /// Sends `store.open.fail` and returns the typed error of a failed read or
    /// open (DATA-MODEL §6, §7).
    func openFailure(_ error: Error) -> StoreError {
        let nsError = error as NSError
        sink(.storeOpenFail, "\(nsError.domain):\(nsError.code)")
        return .cannotOpen(domain: nsError.domain, code: nsError.code)
    }

    /// Fetches, turning a store failure into `StoreError.cannotOpen`.
    func fetch<T: PersistentModel>(_ descriptor: FetchDescriptor<T>) throws -> [T] {
        do {
            return try context.fetch(descriptor)
        } catch {
            throw openFailure(error)
        }
    }

    /// Sends `state.invalid` with the check's word and returns the typed error
    /// of an argument that the screens never produce (DATA-MODEL §6).
    func invalid(_ word: String, check: StateCheck) -> WriteError {
        sink(.stateInvalid, check.rawValue)
        return .invalid(word)
    }

    /// One commit of a write: on failure it rolls back, sends
    /// `store.save.fail` with `operation:domain:code`, and throws
    /// `WriteError.saveFailed` (DATA-MODEL §6).
    func commitChanges(_ operation: String) throws {
        do {
            try commit(context)
        } catch {
            context.rollback()
            let nsError = error as NSError
            sink(.storeSaveFail, "\(operation):\(nsError.domain):\(nsError.code)")
            throw WriteError.saveFailed
        }
    }
}
