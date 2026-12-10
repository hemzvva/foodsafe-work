# Data model

What FoodSafe keeps on the phone: six records, how each field is stored, the invariants of stored data (I-11 to I-18), the operations of the Data layer and what each Data test checks. The values that the rules see (`Row`, `CalendarDay`, `TimerTimes`) are defined in `03-ENGINEERING/CORE-API.md`; what the numbers mean is in `01-PRODUCT/BUSINESS-RULES.md`. This document answers two things that those documents hand to it: the limits of a field (B-13 to B-15 note) and where the reminder minute lives and how rows are counted without loading them (`03-ENGINEERING/FIELD-QUALITY.md` §12).

The persistence framework is SwiftData. Apple's pages were read on `2026-12-04` and `2026-12-05`; what they do not say is `confirm` (§11). Decisions that this document records are in `01-PRODUCT/DECISIONS.md` (D-X-70 to D-X-76).

## 1. What is stored and what is not

| Record | Holds | How many | Core value |
|---|---|---|---|
| `StoredRow` | one stock row and its note | 0 to 500 (I-14) | `Row`, plus `notes` in `StockRecord` |
| `StoredOutcome` | one finished or thrown-away row (B-18) | no end (D-X-70) | `TallyEvent` |
| `StoredSession` | the cooking in progress (B-22) | 0 or 1 (I-16) | `SessionRecord` |
| `StoredTimer` | one step timer of that session | at most one per step (I-17) | `TimerRecord`, with `TimerTimes` |
| `StoredSettings` | the daily reminder, and whether the welcome and starter screens were done | exactly 1 (I-18) | `SettingsRecord` |
| `StoredSaved` | one recipe the person saved with the heart | at most one per recipe (I-18) | a recipe id in a set |

Not stored, on purpose:

- **The catalog, the recipes, the swaps and the art.** They are bundled with the app and decoded by `ContentBundle.decode` (CORE-API §3). A recipe is never copied into the store, so an update that fixes a recipe fixes it for everyone.
- **The servings and the swaps chosen on a recipe that is not being cooked.** They are screen state and are forgotten when the app ends. Starting to cook copies them into the session.
- **The event log and the diagnostic files.** They are files under `Application Support/FoodSafe/` and belong to `03-ENGINEERING/FIELD-QUALITY.md` §4 and §5.
- **Anything in `UserDefaults`.** The app does not use it: the settings it needs are in the store (`03-ENGINEERING/FIELD-QUALITY.md` §7).
- **Photos, prices, barcodes, places, names of people, an account, a shopping list, an analytics identifier.** The app has none of them.

## 2. How a value is stored

One table for every record. A field follows its line; no record invents another encoding.

| Concept | Stored as | Why |
|---|---|---|
| A quantity | `Int`, in hundredths: `0.97` is `97`, `450` is `45000` | Content and every rule result have at most two decimals (I-02, I-03, B-16), so a hundredth is exact. An integer needs no decimal storage, and a test cannot lose a digit (TESTING §4). Written with `DecimalSupport.scaledInt(_, scale: 2)`, read with `DecimalSupport.ratio(_, 100)`. |
| A day | `Int`: `CalendarDay.dayNumber`, the days since `1970-01-01` | The rules compare days as numbers and a day has no time zone. Read with `CalendarDay(dayNumber:)`, which clamps; I-13 keeps a stored number inside the range. |
| An instant of stock or of an outcome | `Int`, epoch seconds UTC | It matches `Row.addedAt` and orders two records; no rule reads more. |
| An instant of cooking | `Double`, epoch seconds | It matches `TimerTimes` (CORE-API §4.11); the clock gives a `Double`. |
| A unit, a zone, an outcome, a source | `String`, the raw value of CORE-API §2.3 (`g`, `ml`, `L`, `pcs`, `cloves`; `pantry`, `fridge`, `freezer`; `used`, `thrownAway`; `cook`, `manual`) | A raw value that a later version no longer knows gives `nil` from `init(rawValue:)` and fails I-13; it never traps. The property of the class is a `String`, and a computed property converts. |
| The id of a row, an outcome or an alarm | `String`, a UUID in lower case (`8-4-4-4-12` hexadecimal digits) | CORE-API §2.5: ids are lower-case text. |
| The id of an ingredient or a recipe | `String`, as the content writes it (shape of I-01) | It is the key into the bundled content. |
| The swaps of a session (D-X-76) | one `String`: pairs `ingredientId=memberId` joined by `;`, sorted by ingredient id (scalar order), empty when there are none | An id has no `=` or `;` (I-01), so the text is unambiguous. A dictionary attribute needs a storage behaviour that no page of Apple that this work read describes (§11). A pure encoder and decoder carry a test. |
| A note and a name | `String`, cleaned by `FieldText.clean` (§5) before it is written | One place decides what a stored text is. |
| A flag | `Bool` | |

The name of a catalog row is a snapshot. It is written when the row is saved and refreshed on every update. When the row is read, the name is the catalog's current name if the ingredient is in the bundled content, and the stored name otherwise, so a corrected catalog name shows at once and a removed ingredient leaves a readable row. An outcome keeps the name it had on the day: history does not change.

## 3. The records

The field names, types and meanings are the contract. How the macros expand and how a nested model is declared is for the compiler (§11). Properties have no default value in the class; the initializer sets all of them.

```swift
enum FoodSafeSchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)
    static var models: [any PersistentModel.Type] {
        [StoredRow.self, StoredOutcome.self, StoredSession.self, StoredTimer.self, StoredSettings.self, StoredSaved.self]
    }

    @Model final class StoredRow {
        var id: String                  // I-11
        var ingredientId: String?       // nil for a custom item
        var name: String                // snapshot (§2)
        var quantityHundredths: Int     // I-12
        var startingHundredths: Int     // I-12
        var unitRaw: String             // I-13
        var zoneRaw: String             // I-13
        var expiryDay: Int              // CalendarDay.dayNumber, I-13
        var addedAt: Int                // epoch seconds, I-13
        var isEstimate: Bool            // B-19
        var notes: String               // I-11
    }

    @Model final class StoredOutcome {
        var id: String                  // I-15; names the event for Undo (§6)
        var outcomeRaw: String          // used | thrownAway
        var sourceRaw: String           // cook | manual
        var ingredientId: String?
        var name: String                // the name on the day
        var quantityHundredths: Int     // the quantity the row held
        var unitRaw: String
        var zoneRaw: String
        var daysLeftAtEvent: Int        // B-01, on the day of the event
        var instant: Int                // epoch seconds
        var dayNumber: Int              // the person's calendar day, fixed when written (D-X-71)
    }

    @Model final class StoredSession {
        var recipeId: String
        var servings: Int
        var currentStep: Int            // from 1, as stepPosition (B-22)
        var swapsText: String           // §2
        var startedAt: Double
        var touchedAt: Double           // B-22: the six-hour rule reads it
    }

    @Model final class StoredTimer {
        var stepPosition: Int           // from 1
        var startedAt: Double
        var duration: Double            // whole seconds
        var endsAt: Double
        var alarmId: String?            // the system alarm that rings at endsAt; nil until scheduled
    }

    @Model final class StoredSettings {
        var reminderEnabled: Bool       // the switch of S-13; false on a new install
        var reminderMinute: Int         // minute of the day, 0...1439; Policy.defaultReminderMinute on a new install
        var welcomeDone: Bool           // S-01 was passed
        var starterDone: Bool           // S-14 was answered, with items or skipped
        var revision: Int               // +1 on every write; tells which of two records is newer (I-18)
    }

    @Model final class StoredSaved {
        var recipeId: String
        var savedAt: Int                // epoch seconds
    }
}

enum FoodSafeMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [FoodSafeSchemaV1.self] }
    static var stages: [MigrationStage] { [] }
}
```

The classes have no relationship to each other. A timer belongs to the one session by position, and every operation that deletes the session deletes the timers in the same save. The `Stored` prefix keeps these classes apart from the Core values of the same meaning (`OutcomeEvent`, `Row`). They never leave the Data layer: every public function of Data takes and returns `Sendable` value types.

**The values that Data returns and takes.**

```swift
public struct StockRecord: Sendable, Equatable, Identifiable { public let row: Row; public let notes: String; public var id: String { row.id } }
public struct RowDraft: Sendable, Equatable {
    public var ingredientId: String?; public var name: String; public var quantity: Decimal
    public var unit: MeasureUnit; public var zone: StorageZone; public var expiry: CalendarDay
    public var isEstimate: Bool; public var notes: String
}
public struct Removal: Sendable, Equatable { public let record: StockRecord; public let outcomeId: String? }
public struct TimerRecord: Sendable, Equatable { public let stepPosition: Int; public let times: TimerTimes; public let alarmId: String? }
public struct SessionRecord: Sendable, Equatable {
    public let recipeId: String; public let servings: Int; public let currentStep: Int
    public let swaps: [String: String]; public let startedAt: Double; public let touchedAt: Double
    public let timers: [TimerRecord]       // ordered by stepPosition
}
public struct SettingsRecord: Sendable, Equatable {
    public let reminderEnabled: Bool; public let reminderMinute: Int; public let welcomeDone: Bool; public let starterDone: Bool
}
```

`RowDraft.catalogDefaults(_:today:)` builds the draft of a picker row from an `Ingredient` by calling `StarterList.row(for:today:id:addedAt:)`, so that the defaults of B-19 have one source. A draft of a custom item has `ingredientId` `nil`, and S-03 asks for its date (B-19).

## 4. Invariants of stored data

The third column is the word that `state.invalid` carries (`StateCheck` in the code, §7). Invariants I-01 to I-10 and I-19 are about content and live in CORE-API §3.1.

| Id | Invariant | Check word |
|---|---|---|
| I-11 | A row's `id` is a lower-case UUID and no two rows have it. Its `name` is not empty after cleaning and has at most 60 scalars; its `notes` has at most 200. Neither holds a control scalar. Its `ingredientId` is `nil` or has the shape of I-01. | `row` |
| I-12 | A row's amounts are whole hundredths with `1 ≤ quantity ≤ startingQuantity ≤ 9,999,999`. A row that reaches 0 is removed (B-16), so a stored row is never empty. | `row` |
| I-13 | A row's `unit` and `zone` are raw values of the closed lists. Its `expiryDay` is from −719,162 (`0001-01-01`) to 2,932,896 (`9999-12-31`). Its `addedAt` is from 0 to 253,402,300,799. | `row` |
| I-14 | At most 500 rows are stored. A store that holds more is read in full, and no row is added until it holds 500 or fewer. This is not a failure and writes nothing. | none |
| I-15 | An outcome has an `id` as in I-11, no other outcome has it, and an `outcome` and a `source` of the closed lists. Its `name` has 1 to 60 scalars, its quantity is from 1 to 9,999,999 hundredths, and its `unit` and `zone` are of the closed lists. `daysLeftAtEvent` is from −3,652,058 to 3,652,058. `instant` and `dayNumber` are in the ranges of I-13. | `event` |
| I-16 | At most one session is stored. Its `recipeId` names a recipe of the bundled content. `servings` is a whole number from 1 to 12. `currentStep` is from 1 to the number of steps of the recipe. `swapsText` has the shape of §2 with no ingredient twice. `startedAt` and `touchedAt` are finite numbers. | `session` |
| I-17 | A timer exists only with a session. Its `stepPosition` is from 1 to the number of steps of the session's recipe and no other timer of the session has it. `startedAt`, `duration` and `endsAt` are finite, `duration` is a whole number of seconds and at least 1, and `endsAt` equals `startedAt` plus `duration` within 0.001 seconds. `alarmId` is `nil` or a lower-case UUID. | `timer` |
| I-18 | Exactly one settings record is stored, with `reminderMinute` from 0 to 1439 and `revision` of 0 or more. A saved-recipe record has a `recipeId` of the shape of I-01, and no recipe has two records. | `settings`, `saved` |

The range of `servings` is a guard, not a design choice: S-08 offers fewer. The limits are named constants in the Data layer (§5).

## 5. Limits and text cleaning

`enum StoreLimits` in the Data layer holds the numbers. A test lists the same numbers as literals and compares them, so that a change in one place alone fails.

| Constant | Value | Where it is used |
|---|---|---|
| `maxRows` | 500 | I-14 (D-X-75) |
| `maxNameScalars` | 60 | I-11, I-15 |
| `maxNoteScalars` | 200 | I-11 |
| `maxQuantityHundredths` | 9,999,999 (99,999.99) | I-12, I-15 |
| `maxServings` | 12 | I-16 |
| `timerSumTolerance` | 0.001 | I-17 |

`FieldText.clean(_ text: String, max: Int) -> String` is a pure function of the Data layer. It does five things in this order: it replaces every scalar of the general category control (U+0000 to U+001F and U+007F to U+009F, so a tab and a line break become spaces) with a space; it removes spaces from both ends; it keeps whole characters (grapheme clusters) while their scalars stay within `max`, so an emoji is never cut in two; it removes spaces from the end again; and it returns the result. It is idempotent: `clean(clean(x, m), m) == clean(x, m)`. It does not collapse spaces inside a text. Core's `TextSupport` is internal to Core and is not used here.

S-03 and S-15 limit what the person can type to the same numbers; Data is the authority and cleans again.

## 6. Operations

The Data layer has one type for everything above: `@MainActor public final class KitchenStore`. All its work runs on the main actor: the data is at most a few hundred small records, and one actor means no `ModelContext` crosses a thread. A function never reads the clock and never makes a time zone: the caller passes `at` (epoch seconds), `today` (`CalendarDay`) or `now` (`Double` seconds). The layer needs three more things, and a test replaces each: the event sink `typealias EventSink = @Sendable (EventCode, String) -> Void` (Services supplies the one that writes the log; Data never writes the log itself), `makeId: () -> String` (default: a new UUID in lower case) and `commit: (ModelContext) throws -> Void` (default: `context.save()`).

**Every write is one operation with one ending.** The function checks its arguments first; a bad argument throws `WriteError.invalid(word)` and changes nothing. It then changes the records and calls `commit`. If `commit` throws, the function calls `rollback()` on the context, sends `store.save.fail` to the sink with the detail `operation word:error domain:error code`, and throws `WriteError.saveFailed`. Only after a successful commit does it send its success code. Autosave of the main context is switched off, so a change reaches the disk only through an operation's own `commit`.

```swift
public enum WriteError: Error, Equatable, Sendable {
    case invalid(String)    // name, quantity, ingredient, recipe, servings, step, seconds, minute
    case full               // I-14
    case notFound           // the id names no record
    case sessionExists      // startSession while a session is stored
    case saveFailed         // commit threw; the context was rolled back
}
public enum StoreError: Error, Equatable, Sendable { case cannotOpen(domain: String, code: Int) }
```

The operation words of `store.save.fail` are `add`, `update`, `remove`, `restore`, `cook`, `starter`, `session`, `timer`, `settings` and `saved`.

| Operation | What it does | Throws | Code after success |
|---|---|---|---|
| `static open(content:sink:makeContainer:)` | Builds the container (default: the schema of §3, the plan of §3, a store on disk), switches autosave off, runs the check of §7 and makes the settings record if there is none. | `StoreError.cannotOpen` | none; `store.open.fail` on failure |
| `stock() -> [StockRecord]` | Every row that passes I-11 to I-13, with the name of §2. No order is promised: Core sorts (B-12). | `StoreError.cannotOpen` | `state.invalid` `row`, once per launch |
| `rowCount() -> Int?` | The number of stored rows, valid or not, by `ModelContext.fetchCount`, which counts without fetching the models (Apple, `2026-12-04`). `nil` when the count fails. | none | none |
| `add(_ draft:, at:) -> StockRecord` | Cleans the draft, checks the quantity (`1...maxQuantityHundredths` after rounding to two decimals, half up) and the ingredient (a catalog id that is in the content, or `nil`), checks I-14, makes an id, sets the starting quantity to the quantity and `addedAt` to `at`. | `invalid`, `full`, `saveFailed` | none |
| `update(id:, _ draft:) -> StockRecord` | Replaces quantity, unit, zone, expiry, notes and the estimate flag. A catalog row keeps its catalog name; a custom row takes the cleaned name. The starting quantity becomes the new quantity when the new quantity is higher (D-X-72). Id, ingredient and `addedAt` never change. | `notFound`, `invalid`, `saveFailed` | none |
| `remove(id:, kind:, at:, today:) -> Removal` | `kind` is `usedUp`, `thrownAway` or `delete` (B-18). Deletes the row. For the first two it writes in the same save one outcome: source `manual`, the row's name, ingredient, quantity as it stands, unit and zone, `daysLeftAtEvent` = `Expiry.daysLeft(row.expiry, today)`, `instant` = `at`, `dayNumber` = `today.dayNumber`. `delete` writes no outcome. | `notFound`, `saveFailed` | none |
| `restore(_ removal:) ` | The Undo of `remove`: puts back the row with the same id and every field, and deletes the outcome whose id the removal holds, in one save. It refuses when 500 rows are stored or a row has that id. | `full`, `invalid`, `saveFailed` | none |
| `applyCook(_ result:, from before:, at:, today:)` | Stores a confirmed cook (B-16). `before` is the list of rows given to `Cooking.apply`. A row of `before` whose id is not in `result.rows` is deleted; one whose quantity differs gets the new quantity; every other record, including a row that failed I-11 to I-13 and so is not in `before`, is untouched. Each event of `result.events` becomes an outcome with `instant` = `at` and `dayNumber` = `today.dayNumber`. The session and its timers are deleted. All in one save. | `saveFailed` | `cook.finish` with `used=` and the number of rows reduced or removed |
| `applyStarter(_ ingredients:, today:, at:)` | Builds each row with `StarterList.row(for:today:id:addedAt:)` and an id of `makeId`, adds them all or none (I-14, so `full` when the total would pass 500), and sets `starterDone`. An empty list only sets `starterDone` (the person skipped). | `full`, `saveFailed` | `starter.apply` with `n=` and the number added, when at least one row was added |
| `outcomes(inMonthOf day:) -> [TallyEvent]` | The outcomes whose `dayNumber` lies between the first and the last day of the month of `day`, found by a predicate on that range so that the older history is never loaded. An outcome that fails I-15 is left out. | `StoreError.cannotOpen` | `state.invalid` `event`, once per launch |
| `session() -> SessionRecord?` | The stored session with its timers, or `nil`. | `StoreError.cannotOpen` | none |
| `startSession(recipeId:, servings:, swaps:, now:)` | Stores a session at step 1 with `startedAt` and `touchedAt` = `now`, and no timer. | `sessionExists`, `invalid`, `saveFailed` | `cook.start` with the recipe id |
| `setStep(_ step:, now:)` | Sets `currentStep` (1 to the step count) and `touchedAt`. | `notFound`, `invalid`, `saveFailed` | none |
| `startTimer(step:, seconds:, now:) -> TimerRecord` | Stores `Timers.start(now:seconds:)` for the step and replaces a timer that the step already had; sets `touchedAt`. The old alarm is not Data's concern: the next alarm plan cancels an alarm that no timer owns (`03-ENGINEERING/COOKING-TIMERS-AND-ALARMS.md` §5). | `notFound`, `invalid`, `saveFailed` | `timer.start` with the step number |
| `extendTimer(step:, now:) -> TimerRecord` | Stores `Timers.plusMinute` of the step's timer; sets `touchedAt`. | `notFound`, `saveFailed` | `timer.extend` with the step number |
| `removeTimer(step:, now:)` | Deletes the step's timer; sets `touchedAt`. Nothing when the step has none. | `notFound`, `saveFailed` | none |
| `setAlarmId(step:, _ id:)` | Stores the id of the system alarm that Services scheduled for the step's timer, or `nil` after it was cancelled. | `notFound`, `saveFailed` | none |
| `touch(now:)` | Sets `touchedAt` of the session. | `notFound`, `saveFailed` | none |
| `endSession()` | Deletes the session and every timer. Used when the person stops cooking. Nothing when there is no session. | `saveFailed` | none |
| `discardSessionIfIdle(now:) -> Bool` | Applies `Timers.isSessionDiscarded(now:lastTouchedAt:timerEnds:)` (B-22, D-07-6) and, if it says so, deletes the session and the timers. Returns whether it did. | `saveFailed` | `cook.discard` |
| `settings() -> SettingsRecord` | The one settings record. | `StoreError.cannotOpen` | none |
| `setReminder(enabled:, minute:)` | Stores both (`invalid("minute")` outside 0 to 1439) and raises `revision`. | `invalid`, `saveFailed` | none |
| `setWelcomeDone()` | Sets `welcomeDone`. | `saveFailed` | none |
| `saved() -> Set<String>` | The ids of the saved recipes. | `StoreError.cannotOpen` | none |
| `setSaved(_ recipeId:, _ isSaved:, at:)` | Adds or removes the record; the shape of the id is checked (`invalid("recipe")`). | `invalid`, `saveFailed` | none |

A read that fails after the store opened is reported the same way as an open that fails: the sink gets `store.open.fail` with the error's domain and code, and the call throws `StoreError.cannotOpen`, so that S-18 is the one place where the person meets a broken store.

An operation that is called with a state that the screens never produce (a step number the recipe does not have, a recipe that is not in the content) throws `invalid` and also sends `state.invalid` with the word of the argument's check; the screens do not catch it, the tests do.

## 7. Opening the store and the check

**Order at launch.** (1) `open` builds the container. If that throws, the sink gets `store.open.fail` and the app shows S-18; nothing else of Data runs. (2) `open` runs the check below. (3) The app calls `discardSessionIfIdle`, then Services run the alarm plan, so that the alarm of a timer that the check deleted is cancelled. The same two calls run again whenever the app becomes active, because the app can stay in memory for days.

**The check** reads the rows, the session, the timers, the settings and the saved recipes: at most a few hundred small records. It does not read the outcomes, which are checked when `outcomes(inMonthOf:)` reads them. Each failure is reported once per launch with `state.invalid` and the word of its check, however many records fail.

| Word | What fails | What the reader does |
|---|---|---|
| `row` | a row breaks I-11, I-12 or I-13; or two rows share an id | Leaves the row out of `stock()` (both rows, for a shared id). The record stays in the store: the person's data is never deleted for a reason that an update could fix (D-X-73). `rowCount()` still counts it. |
| `event` | an outcome breaks I-15 | Leaves it out of the tally and keeps it. |
| `session` | the session breaks I-16, or more than one session is stored | Deletes every session and every timer. The stock is untouched. |
| `timer` | a timer breaks I-17 | Clears a bad `alarmId` and keeps the timer: the alarm is cancelled by the next plan, and the person's timer is not thrown away for a value that an update can fix (D-X-73). Bad times, a step outside the recipe or a duplicate step delete that timer. |
| `settings` | more than one settings record | Keeps the one with the highest `revision`, deletes the others. A store with none is the first launch: the record is made with its defaults and nothing is reported. A record that breaks I-18 is replaced by its defaults, keeping the flags. |
| `saved` | a saved record breaks I-18, or a recipe has two | Deletes the broken record and the extra ones. |

**The store failed to open.** S-18 explains that the data on the phone is untouched, offers `Try again` (which opens again) and `Report a problem` (S-19), and offers no erase (D-X-74). The report then reads `Items: unknown`, because no count is possible, and `Reminder: unknown` (§8).

## 8. Counting and the report

- **Rows are counted without being loaded** with `rowCount()`, which calls `fetchCount` with a `FetchDescriptor<StoredRow>()` that has no predicate. `ModelContext.fetchCount(_:)` is available from iOS 17.0 and, in Apple's words, "returns the number of models that match the criteria of the specified fetch descriptor". The report's `Items:` line (B-25) takes this number; `nil` reads `unknown`.
- **The reminder minute lives in `StoredSettings.reminderMinute`**, with the switch in `reminderEnabled`. Turning the switch off keeps the minute, so that turning it on again restores the time. The report's `reminderMinute` is the minute when the switch is on and `nil` when it is off, and `nil` prints `off` (B-25).
- **A store that did not open has no reminder to read.** The report reader passes `-1`, not `nil`, because `nil` prints `off` and would say something false. B-25 prints a value outside 0 to 1439 as `unknown`: the oracle's self-test pins `reminderMinute` of `nil` to `Reminder: off` and of `-1` to `Reminder: unknown`. `03-ENGINEERING/FIELD-QUALITY.md` §3.3 says the same.

## 9. Changing the schema later

The first release ships `FoodSafeSchemaV1` with an empty list of stages. A later release that changes a stored field follows these rules, because a store on a phone cannot be replaced:

1. It adds `FoodSafeSchemaV2` next to V1 and keeps V1's classes in the code. The plan lists both, with a stage from V1 to V2. Apple's `ModelContainer` page says the container migrates by itself as the schema evolves and that a plan is for changes beyond what automatic migration can do (`confirm` which kind a given change is).
2. A Data test builds a store at a temporary file with the V1 schema, inserts a record of every kind, releases the container, opens the same file with the plan and the V2 schema, and checks every field. The old definition stays in the code for this test; no binary fixture is committed.
3. A field is added with a value that the old records can take. A field is never reused for another meaning.
4. The invariants of §4 change in this document first, and the check of §7 follows.

## 10. What each Data test checks

Data tests use a store that lives in memory (TESTING §4) and a recording sink; a test that checks a code finds its line in the sink. The ids come from a `makeId` that counts.

1. **A row round trip.** Every field comes back equal for a catalog row, a custom row, an estimate and a row with a note of emoji and combining marks. The quantities `0.01`, `0.97`, `1234.56` and `99999.99` come back with the digits they went in with. A quantity of `0.005` is stored as `0.01` (half up) and `0.004` is `invalid("quantity")`.
2. **The name snapshot.** A catalog row shows the catalog's current name after the content's name changed, and the stored name when the ingredient left the content. An outcome keeps its name.
3. **Limits.** The 500th row is added and the 501st throws `full`; after a removal an add works; `applyStarter` with a list that would pass 500 adds none. Names and notes of 60 and 200 scalars pass and are cut beyond; `FieldText.clean` is idempotent and never cuts an emoji; the constants equal the table of §5.
4. **Update.** A custom row can be renamed, a catalog row cannot; a higher quantity raises the starting quantity and a lower one leaves it (D-X-72); id, ingredient and `addedAt` are unchanged.
5. **Remove and restore.** `usedUp` and `thrownAway` write one outcome with the row's fields, the right `daysLeftAtEvent` and the day of `today`, in the same save; `delete` writes none; `restore` brings the row back with the same id and removes that outcome; it refuses at 500 rows.
6. **A confirmed cook.** A row that the result removes is deleted, a shrunk row has the new quantity, every other row is as it was, a row that failed I-11 is untouched, the events become outcomes, the session and its timers are gone, and `cook.finish` carries the right count.
7. **The tally.** Outcomes of three months come back only for the month asked, including at the first and last day of a month and of a year; the older ones are not fetched (a test counts fetched models through a seam, or compares the fetch descriptor's predicate to the month's day range).
8. **Sessions and timers.** `startSession` while one exists throws `sessionExists`; the steps and timers follow §6, including a second `startTimer` on the same step; `extendTimer` adds 60 seconds to `duration` and `endsAt`; `discardSessionIfIdle` keeps a session at exactly six hours and with a timer that ends later (B-22) and drops it otherwise, with `cook.discard`.
9. **Settings.** A new store holds the defaults of §3; `setReminder` keeps the minute when the switch goes off; a minute of 1440 throws; the first launch reports nothing.
10. **Saved recipes.** Saving twice leaves one record; removing removes it.
11. **The check.** For each word of §7 a record that breaks the invariant is put into the store through a back door that only the test target sees, and the reader does what the table says and sends one `state.invalid` with the word; a healthy store sends none.
12. **Failures.** A `commit` that throws leaves the store as it was (a fetch finds the old records), sends `store.save.fail` with the operation word and the error, and throws `saveFailed`. A `makeContainer` that throws sends `store.open.fail` and throws `cannotOpen`. These two are provoked through the seams, because no page of Apple that this work read says how to make a real save or open fail.
13. **Counting.** `rowCount()` returns the number of stored rows, including one that fails I-11; it is `nil` when the fetch fails (through the seam).
14. **Doubles and swaps.** A session with `startedAt` 1,700,000,000.123456 and a timer with 1000.5 seconds comes back with the same bits (`==`); the swaps text round trips, is sorted on write, and a text with a repeated ingredient or a bad pair fails I-16.
15. **The schema.** The model list of `FoodSafeSchemaV1` has exactly the six classes of §3, and the plan has one schema and no stage.

## 11. Facts and doubts

Read on `2026-12-04`: Apple's page of `ModelContext.fetchCount(_:)` (iOS 17.0 and later, `throws -> Int`). Read on `2026-12-05`, from the pages of the SwiftData documentation:

- `VersionedSchema` (iOS 17.0): `static var versionIdentifier: Schema.Version` and `static var models: [any PersistentModel.Type]`.
- `SchemaMigrationPlan` (iOS 17.0): `static var schemas: [any VersionedSchema.Type]` and `static var stages: [MigrationStage]`.
- `MigrationStage` (iOS 17.0) is an enumeration with the cases `lightweight(fromVersion:toVersion:)` and `custom(fromVersion:toVersion:willMigrate:didMigrate:)`.
- `ModelContainer` (iOS 17.0) is `Sendable`, has `init(for:migrationPlan:configurations:)`, and has `mainContext`, described as "a model context that's bound to app's main actor". Its page says that sync across devices happens if the app's entitlements include CloudKit. The app has none.
- `ModelContext` has `save() throws`, `rollback()` ("discards pending inserts and deletes, restores changed models to their most recent committed state, and empties the undo stack"), `hasChanges`, `autosaveEnabled`, `fetch`, `fetchCount`, `insert`, `delete` and `transaction(block:)`. The context that the SwiftUI environment provides is "bound to the main actor" and saves implicitly.
- `ModelConfiguration` has an initializer with `url` and one with `isStoredInMemoryOnly`, and the properties `url`, `allowsSave`, `isStoredInMemoryOnly` and `cloudKitDatabase`.

`confirm`, with who settles each:

| Doubt | How it is settled |
|---|---|
| Whether `@Model` classes nested in a `VersionedSchema` enum compile without a warning in Swift 6 language mode on Xcode 26.6. | The first CI build of T-11. If a warning appears, the agent writes the exact text in `05-PLAN/QUESTIONS.md` and stops; it does not silence it. |
| Whether `save()` writes all records of an operation as one atomic step. No page that this work read says so. | The design does not depend on it: an operation ends in one save, and the check of §7 repairs what an interrupted save could leave. No test can interrupt a save. |
| The isolation of `mainContext`: the page says it is bound to the main actor and shows no annotation. | `KitchenStore` is `@MainActor`, so it holds either way. The compiler decides how the property is declared. |
| Whether switching autosave off stops every implicit write. The page says only that autosave happens "when certain events occur". | No operation leaves a change pending when it returns (it commits or rolls back), so an implicit write has nothing to write. |
| The exact spelling of `Schema.Version(1, 0, 0)`, of building a `Schema` from a versioned one and of declaring nested models. | The compiler. The contract is the field list of §3. |
| The default of `ModelConfiguration`'s `cloudKitDatabase`: the page does not state it. | The project declares no iCloud capability and no entitlements file (`03-ENGINEERING/BUILD-ENVIRONMENT.md` owes the check), and the container page says sync needs a CloudKit entitlement. |
| Whether a dictionary attribute would store without surprises. | Not needed: the swaps are text (§2). |
| That a `Double` and an `Int` come back bit for bit. | Test 14, in the first CI run. |
| That `fetchCount` with no predicate and a predicate on an `Int` range behave as the page says in an in-memory store. | Tests 7 and 13. |
