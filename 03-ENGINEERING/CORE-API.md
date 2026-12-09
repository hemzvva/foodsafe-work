# Core API

`FoodSafeCore` holds every rule of `01-PRODUCT/BUSINESS-RULES.md` as Swift code and nothing else: no screen, no storage, no clock, no system service. It imports Foundation for `Decimal`, `Data`, `JSONDecoder` and `NSDecimalRound` only. This document fixes its names, types and signatures, so that the code, the tests and the task cards describe one thing.

**Authority.** What a rule says is in `01-PRODUCT/BUSINESS-RULES.md`, in `tools/rules_reference.py` (the oracle) and in `03-ENGINEERING/fixtures/rules-vectors.json`. This document gives the Swift shape of each rule and never restates one. Every Swift rule symbol has an oracle twin of the same name in lower camel case (§4 lists them). When the Swift and a vector disagree, the Swift is wrong.

**Names.** A type is never named `Unit`, `Timer`, `Stepper` or `Content`: Foundation and SwiftUI declare the first three, and SwiftUI code uses `Content` as the name of a generic parameter. That is why the types below are `MeasureUnit`, `TimerTimes`, `StepperRules` and `ContentBundle`.

## 0. Map

The place of the target in the repository and its dependencies are in `03-ENGINEERING/ARCHITECTURE.md`. Inside the target:

| Folder | Holds | Task |
|---|---|---|
| `Types/` | `Policy`, `CalendarDay`, the enums, `Row` (§2) | T-09 |
| `Support/` | `DecimalSupport`, `SortKey`, `TextSupport` (§2.4) | T-09 |
| `Content/` | the content types, `ContentBundle.decode`, `ContentError` (§3) | T-09 |
| `Rules/` | one file for each rule family (§4) | T-09, T-10, T-10b |
| `Field/` | `EventCode`, `EventLog`, `ProblemReport` (§4.13) | T-10c |

Tests are in the test target of the same package. They read the files of `03-ENGINEERING/fixtures` (§5).

## 1. Conventions

| Id | Convention |
|---|---|
| C-1 | Every type is a `struct` or an `enum`, `Sendable` and `Equatable`, with an explicit `public init` (the memberwise init of a struct is internal). No class, no global mutable state. |
| C-2 | Amounts, quantities and factors are `Decimal`. A decimal literal with a point (`0.5`) is forbidden: Swift builds it through `Double`, and a `Double` cannot hold most decimal fractions exactly. Write `Decimal(1) / Decimal(2)`, `DecimalSupport.ratio(1, 2)` or parse a string (C-4). Timer seconds are the one `Double` (B-22). |
| C-3 | `DecimalSupport.roundHalfUp(_:scale:)` is the only rounding in Core. It calls `NSDecimalRound` with the mode `.plain`, which Apple describes as: when caught halfway between two positive numbers, round up. Every rounding of the rules is half up on a value of 0 or more. |
| C-4 | A text becomes a decimal in one place, `DecimalSupport.parseDecimal(_:)`. It accepts digits, or digits, a point and one to six digits, checks that shape first, and only then calls `Decimal(string:locale:)` with the locale `en_US_POSIX`. No other call of `Decimal(string:)` exists in Core. |
| C-5 | Text is built from integers. A number is written from an integer part and an integer fraction (`DecimalSupport.scaledInt`), never with `description`, `String(format:)`, `NumberFormatter` or an interpolated `Decimal` or `Double`. A limit of B-25 or B-26 counts Unicode scalars (`unicodeScalars.count`), never `String.count`, which counts grapheme clusters. |
| C-6 | Time, locale and ids are parameters. Core never reads `Date()`, `Calendar.current`, `TimeZone.current`, `Locale.current`, `ProcessInfo` or `UUID()`. A rule receives `today: CalendarDay`, `now: Double` or the id as an argument. The conversion from a `Date` to a `CalendarDay` is in Services, in a type named `DayCalendar`. |
| C-7 | Every order is total and ends with the id. Names and titles compare through `SortKey(lowercasing:)`, the scalar order of `lowercased()`. No `localizedCompare`, no `<` on a `String`. |
| C-8 | No trap. Core has no `!`, `try!`, `fatalError`, `precondition`, `assert`, unchecked index, unchecked `Int(_:)` of a `Double` and no arithmetic that can overflow on a value from outside. A rule is a total function: for input outside its domain it returns an optional or the fallback that §4 names. |
| C-9 | The doc comment of the function that implements a rule starts with `/// B-nn`, so that a search for a rule id finds its code and its tests. |
| C-10 | Rules are `static` functions of a caseless `enum` and keep no state: the same arguments give the same result. |
| C-11 | `ContentError` is the only error type of Core, and only `ContentBundle.decode` throws. Every other function is total (C-8). |
| C-12 | `internal` by default. Only the symbols of §2 to §4 are `public`. Tests use `@testable import FoodSafeCore`. |
| C-13 | The words of the rules (`Ready Now`, `Expires today`, `Time's up`) are Swift string literals in Core, not `String(localized:)`: the app is English only and the vectors pin the exact text. |

## 2. Types (T-09)

### 2.1 Policy

`public enum Policy` has one `static let` for each row of the table `Policy numbers` in `01-PRODUCT/BUSINESS-RULES.md`, named as the oracle's constant in lower camel case: `ALERT_MAX_DAYS` is `Policy.alertMaxDays`, `REPORT_ATTACHMENT_MAX_BYTES` is `Policy.reportAttachmentMaxBytes`. Numbers are `Int`; `Policy.queryTrim` is the `[Unicode.Scalar]` space, tab, line feed, carriage return. A rule uses a threshold only through `Policy`, never as a literal. A test compares every constant with the table by literal.

### 2.2 CalendarDay

```swift
public struct CalendarDay: Sendable, Hashable, Comparable {
    public let year: Int            // 1...9999
    public let month: Int           // 1...12
    public let day: Int             // 1...(days of that month)
    public init?(year: Int, month: Int, day: Int)    // nil for a date that does not exist
    public init?(iso: String)                        // exactly YYYY-MM-DD, ASCII digits only
    public init(dayNumber: Int)                      // days since 1970-01-01; clamped to the first and last day below
    public var dayNumber: Int { get }
    public var iso: String { get }                   // zero padded
    public func adding(days: Int) -> CalendarDay     // `days` clamped to -4_000_000...4_000_000, then as init(dayNumber:)
    public func days(since other: CalendarDay) -> Int
    public static let first: CalendarDay             // 0001-01-01
    public static let last: CalendarDay              // 9999-12-31
}
```

The calendar is the proleptic Gregorian calendar, computed with integer arithmetic only. A `CalendarDay` has no time zone: Services builds `today` from the phone's clock with a Gregorian `Calendar` and the phone's time zone, and builds an event's day the same way (B-18). `Expiry.daysLeft` is `expiry.days(since: today)`. The anchors in §6 decide whether the arithmetic is right.

### 2.3 Enumerations

All are `String` raw-valued, `CaseIterable` and `Sendable`. A raw value is the text that the vectors and the stored data use.

| Type | Cases (raw value) |
|---|---|
| `MeasureUnit` | `g`, `ml`, `l` (`L`), `pcs`, `cloves`; `kind: UnitKind` and `toBase: Decimal` (B-06) |
| `UnitKind` | `mass`, `volume`, `piece`, `clove` |
| `StorageZone` | `pantry`, `fridge`, `freezer` |
| `IngredientCategory` | `vegetables`, `fruits`, `dairy`, `grains`, `proteins`, `others` |
| `Badge` | `expired` (`Expired`), `soon` (`Soon`) |
| `StockState` | `almostEmpty` (`Almost Empty`), `lowStock` (`Low Stock`) |
| `MatchTier` | `readyNow`, `almostReady`, `smartSwap`; a recipe in no tier has `nil` |
| `ShownState` | `have`, `swap`, `missing`, `missingOptional` |
| `Outcome` | `used`, `thrownAway` |
| `OutcomeSource` | `cook`, `manual` |
| `PermissionState` | `authorized`, `denied`, `notDetermined` |
| `ProposalKind` | `amount`, `presence` |

### 2.4 Support

```swift
public enum DecimalSupport {
    public static func parseDecimal(_ text: String) -> Decimal?                 // C-4
    public static func roundHalfUp(_ value: Decimal, scale: Int) -> Decimal      // C-3; scale 0...6, a scale outside is clamped
    public static func scaledInt(_ value: Decimal, scale: Int) -> Int?           // roundHalfUp, times 10^scale, as an Int; nil beyond ±10^15
    public static func ratio(_ numerator: Int, _ denominator: Int) -> Decimal    // Decimal(numerator) / Decimal(denominator); 0 when denominator is 0
}

public struct SortKey: Sendable, Hashable, Comparable {
    public init(lowercasing text: String)    // the scalars of text.lowercased()
    public init(verbatim text: String)       // the scalars of text, for ids
    // `<` compares the scalar values lexicographically; a prefix sorts first
}
```

`TextSupport` is `internal`: `trimmed(_:scalars:)` removes the scalars of a list from both ends, `cut(_:scalars:)` keeps the first n scalars, `scalarCount(_:)`. Foundation's `trimmingCharacters(in:)` trims more characters than the four of `Policy.queryTrim` and is banned in rules.

### 2.5 Row

```swift
public struct Row: Sendable, Equatable, Identifiable {
    public let id: String                 // lower case text; Data writes UUID strings in lower case
    public let ingredientId: String?      // nil for a custom item
    public let name: String               // the catalog name of ingredientId, or the custom name; Data resolves it
    public let quantity: Decimal
    public let startingQuantity: Decimal
    public let unit: MeasureUnit
    public let zone: StorageZone
    public let expiry: CalendarDay
    public let addedAt: Int               // epoch seconds, UTC; only the order of two rows uses it
    public let isEstimate: Bool
    public init(id: String, ingredientId: String?, name: String, quantity: Decimal, startingQuantity: Decimal,
                unit: MeasureUnit, zone: StorageZone, expiry: CalendarDay, addedAt: Int, isEstimate: Bool)
}
```

`Row` is what the rules see. The stored record has more fields (notes, for one) that no rule reads; `01-PRODUCT/DATA-MODEL.md` defines it and its limits. A row whose `ingredientId` is no longer in the catalog stays a normal row: no rule looks an ingredient up through a row.

## 3. Content (T-09)

The bundled data is one JSON object with four arrays. Decimals are strings (C-4), every other number is a JSON integer, `timerSeconds` is absent when a step has no timer and `clusterId` is `null` when an ingredient is in no cluster.

| JSON | Swift |
|---|---|
| `catalog[]`: `id`, `name`, `category`, `defaultUnit`, `defaultZone`, `typicalShelfDays`, `artId`, `clusterId`, `defaultQuantity`, `starter`, `aliases` | `Ingredient`: `id`, `name`, `category`, `defaultUnit`, `defaultZone`, `typicalShelfDays`, `artId`, `clusterId`, `defaultQuantity`, `isStarter`, `aliases` |
| `recipes[]`: `id`, `title`, `heroArtId`, `totalMinutes`, `baseServings`, `ingredients[]`, `steps[]` | `Recipe`: `id`, `title`, `heroArtId`, `totalMinutes`, `baseServings`, `lines: [RecipeLine]`, `steps: [RecipeStep]` |
| `ingredients[]`: `ingredientId`, `amount`, `unit`, `isOptional` | `RecipeLine`: `ingredientId`, `amount`, `unit`, `isOptional` |
| `steps[]`: `title`, `instruction`, `pictureId`, `ingredientIds`, `timerSeconds` | `RecipeStep`: `title`, `instruction`, `pictureId`, `ingredientIds`, `timerSeconds: Int?` |
| `swapClusters[]`: `id`, `memberIds`, `reasons` | `SwapCluster`: `id`, `memberIds`, `reasons` |
| `swapFactors[]`: `fromId`, `fromUnit`, `toId`, `toUnit`, `toAmountPerFromUnit` | `SwapFactor`: `fromId`, `fromUnit`, `toId`, `toUnit`, `amountPerFromUnit` |

```swift
public struct ContentBundle: Sendable, Equatable {
    public let ingredients: [Ingredient]       // authored order
    public let recipes: [Recipe]               // authored order
    public let clusters: [SwapCluster]         // authored order
    public let factors: [SwapFactor]
    public init(ingredients: [Ingredient], recipes: [Recipe], clusters: [SwapCluster], factors: [SwapFactor])
    public func ingredient(_ id: String) -> Ingredient?
    public func recipe(_ id: String) -> Recipe?
    public func clusterMembers(of ingredientId: String) -> [String]?                      // the members of the ingredient's cluster, authored order, itself included
    public func factor(from: String, unit: MeasureUnit, to: String) -> SwapFactor?        // B-10
    public static func decode(_ data: Data) throws(ContentError) -> ContentBundle         // parse, then check I-01 to I-10 and I-19
    static func parse(_ data: Data) throws(ContentError) -> ContentBundle                 // parse only: `unreadable` is the one error
}
```

`ContentBundle.init` builds its lookups once. The lookups are by id; an unknown id returns `nil` and no rule traps on it (C-8). The decoder ignores keys that it does not know; `tools/validate_content.py` rejects them, so a typo in a key is caught before the bundle ships.

### 3.1 Invariants and errors

`decode` checks these, in this order, and throws the first that fails. The invariants between I-10 and I-19 belong to stored data and are in `01-PRODUCT/DATA-MODEL.md`. The closed lists of units, zones and categories are those of the Conventions in `01-PRODUCT/BUSINESS-RULES.md`.

| Id | Invariant | Error |
|---|---|---|
| I-01 | The `id` of an ingredient, a recipe and a cluster matches `^[a-z][a-z0-9-]{0,39}$` and is unique within its list. | `badId` |
| I-02 | An ingredient has a name that is not empty after trimming, a category, a unit and a zone of the closed lists, `typicalShelfDays` of 1 or more, a `defaultQuantity` above 0 with at most two decimals, no empty alias, and a `clusterId` that is `nil` or names a cluster. | `badIngredient` |
| I-03 | A recipe line names a catalog ingredient, has an amount above 0 with at most two decimals and a unit of the closed list. A recipe has at most one line for an ingredient, so a line is identified by its ingredient. | `badLine` |
| I-04 | A recipe has a title that is not empty, `baseServings` and `totalMinutes` of 1 or more, at least one required line and at least one step. | `badRecipe` |
| I-05 | A step has a title and an instruction that are not empty. Each of its `ingredientIds` is the ingredient of a line of its recipe, none twice. A `timerSeconds`, when present, is 1 or more. | `badStep` |
| I-06 | An art id (`artId`, `heroArtId`, `pictureId`) has the shape `group.name`: lower-case letters, digits and hyphens on both sides of one dot. That the picture exists is checked by `tools/validate_content.py` against the art folder, not by the app. | `badArtId` |
| I-07 | A cluster has at least two members, all catalog ingredients, none twice, and exactly two reasons that are not empty (the two lines under «Why?» of S-09). | `badCluster` |
| I-08 | An ingredient is a member of at most one cluster. Its `clusterId` names the cluster that lists it, and a cluster lists exactly the ingredients whose `clusterId` names it. | `badCluster` |
| I-09 | A factor joins two different members of one cluster. Its amount per unit is above 0 with at most six decimals, its `toUnit` has the kind of the catalog unit of its `toId` (B-06), and the triple `fromId`, `fromUnit`, `toId` occurs once. | `badFactor` |
| I-10 | A factor exists wherever the kinds differ: for each member a of a cluster, each unit u of a line of a recipe for a, and each other member m of that cluster, when the kind of u differs from the kind of the catalog unit of m, the triple a, u, m has a factor (B-10). | `missingFactor` |
| I-19 | A step timer of 3600 seconds or more is a whole number of minutes (B-22). | `badTimer` |

`ContentError` is `enum ContentError: Error, Equatable, Sendable` with the cases `unreadable`, `badId`, `badIngredient`, `badLine`, `badRecipe`, `badStep`, `badArtId`, `badCluster`, `badFactor`, `missingFactor`, `badTimer`, each carrying one `String` that names where (`"tomato-pasta/pasta"`). `unreadable` stands for text that is not JSON, a wrong shape, a missing or mistyped field, a decimal that `parseDecimal` refuses and a unit, zone or category outside its list. `var code: String` returns the case name as a literal from an explicit `switch`. The field log writes that code, and nothing else, as the detail of `content.load.fail` (B-26); the place is for a developer's test message and is never logged.

The fixtures obey the invariants, with one exception on purpose: two inline contents of the vectors have swap clusters without factors, to test that a member without a factor is not offered (B-08). They break I-10, so the vector harness loads an inline content with `parse` (`03-ENGINEERING/TESTING.md` §3.2); of the five inline contents, the three with factors or without a cluster also pass `decode`.

## 4. Rules

Each table lists the symbol, its signature, its rule and its oracle twin. A function that the oracle states for a value outside its domain (a negative amount, an unknown tier) is total here (C-8); the note under the table gives the fallback. A rule that has no note gives one answer for every input of its types.

### 4.1 Expiry and badges (T-09)

File `Rules/Expiry.swift`, `public enum Expiry`.

| Symbol | Signature | Rule | Oracle |
|---|---|---|---|
| `daysLeft(expiry:today:)` | `(CalendarDay, CalendarDay) -> Int` | B-01 | `days_left` |
| `isInExpiringCard(daysLeft:)` | `(Int) -> Bool` | B-02 | `in_expiring_card` |
| `isInAlert(daysLeft:)` | `(Int) -> Bool` | B-02 | `in_alert` |
| `useFirstIngredients(rows:today:)` | `([Row], CalendarDay) -> Set<String>` | B-02 | `use_first_ingredients` |
| `badge(daysLeft:)` | `(Int) -> Badge?` | B-03 | `badge` |
| `expiryText(daysLeft:isEstimate:)` | `(Int, Bool) -> String` | B-03 | `expiry_text` |
| `expiresInText(daysLeft:isEstimate:)` | `(Int, Bool) -> String` | B-03 | `expires_in_text` |

### 4.2 Amounts and units (T-09)

File `Rules/Amounts.swift`, `public enum Amounts`.

| Symbol | Signature | Rule | Oracle |
|---|---|---|---|
| `scaled(_:servings:base:)` | `(Decimal, Int, Int) -> Decimal` | B-04 | `scaled` |
| `numberText(_:unit:)` | `(Decimal, MeasureUnit) -> String` | B-05 | `number_text` |
| `amountText(_:unit:)` | `(Decimal, MeasureUnit) -> String` | B-05 | `amount_text` |
| `displayed(_:unit:)` | `(Decimal, MeasureUnit) -> Decimal` | B-05 | `displayed` |
| `isComparable(_:_:)` | `(MeasureUnit, MeasureUnit) -> Bool` | B-06 | `comparable` |
| `convert(_:from:to:)` | `(Decimal, MeasureUnit, MeasureUnit) -> Decimal?` | B-06 | `convert` |

`scaled` multiplies first and divides last (B-04); a `base` below 1 is read as 1. A value below 0 is written as `0` by the three text and value functions. `convert` returns `nil` for two units of unlike kinds, where the oracle refuses.

### 4.3 Availability (T-09)

File `Rules/Availability.swift`, `public enum Availability`. `isAvailable` takes the exact amount for the servings (`Amounts.scaled`), not the written one: it applies B-05 itself.

| Symbol | Signature | Rule | Oracle |
|---|---|---|---|
| `rows(of:in:today:)` | `(String, [Row], CalendarDay) -> [Row]` | B-07 | `rows_of` |
| `isAvailable(ingredientId:amount:unit:rows:today:)` | `(String, Decimal, MeasureUnit, [Row], CalendarDay) -> Bool` | B-07 | `available` |

### 4.4 Stock state, order and search (T-09)

File `Rules/StockRules.swift`, `public enum StockRules`.

| Symbol | Signature | Rule | Oracle |
|---|---|---|---|
| `state(quantity:startingQuantity:)` | `(Decimal, Decimal) -> StockState?` | B-11 | `stock_state` |
| `sorted(_:today:)` | `([Row], CalendarDay) -> [Row]` | B-12 | `sort_items` |
| `search(_:text:zone:)` | `([Row], String, StorageZone?) -> [Row]` | B-12 | `search_items` |

### 4.5 Add picker and owned text (T-09)

File `Rules/AddPicker.swift`, `public enum AddPicker`.

| Symbol | Signature | Rule | Oracle |
|---|---|---|---|
| `search(_:in:)` | `(String, ContentBundle) -> [String]` | B-27 | `catalog_search` |
| `category(_:in:)` | `(IngredientCategory, ContentBundle) -> [String]` | B-27 | `catalog_category` |
| `customName(for:in:)` | `(String, ContentBundle) -> String?` | B-27 | `custom_item_name` |
| `youHave(rows:ingredientId:)` | `([Row], String) -> String?` | B-27 | `you_have_text` |
| `aboutText(shelfDays:)` | `(Int) -> String` | B-27 | `about_text` |

The functions that return `[String]` return ingredient ids in the order of the list.

### 4.6 Starter list (T-09)

File `Rules/StarterList.swift`, `public enum StarterList`.

| Symbol | Signature | Rule | Oracle |
|---|---|---|---|
| `row(for:today:id:addedAt:)` | `(Ingredient, CalendarDay, String, Int) -> Row` | B-19, B-20 | `starter_item` |

The caller supplies the id and the instant (C-6). Which ingredients S-14 offers, and in which order, is the screen's concern: Core exposes `Ingredient.isStarter` only.

### 4.7 Reminder, outcomes and stepper (T-09)

| Symbol | Signature | Rule | Oracle |
|---|---|---|---|
| `DailyReminder.requests(rows:today:nowMinute:reminderMinute:)` | `([Row], CalendarDay, Int, Int) -> [DigestRequest]` | B-17 | `digest_schedule` |
| `Outcomes.tally(_:today:)` | `([TallyEvent], CalendarDay) -> MonthTally` | B-18 | `tally` |
| `StepperRules.up(_:unit:)` | `(Decimal, MeasureUnit) -> Decimal` | B-24 | `stepper_up` |
| `StepperRules.down(_:unit:)` | `(Decimal, MeasureUnit) -> Decimal?` | B-24 | `stepper_down` |

```swift
public struct DigestRequest: Sendable, Equatable { public let identifier: String; public let title: String; public let body: String }
public struct TallyEvent: Sendable, Equatable { public let outcome: Outcome; public let daysLeftAtEvent: Int; public let day: CalendarDay }
public struct MonthTally: Sendable, Equatable { public let usedInTime: Int; public let thrownAway: Int }
```

`reminderMinute` has the default `Policy.defaultReminderMinute`. Neither minute is validated: they are compared as integers. The request carries the day only in its identifier (`digest-2026-04-18`); Services builds the trigger from the day and the minute with the phone's calendar. `Outcomes.tally` counts the events whose `day` has the year and month of `today`; Services builds each event's `day` from its instant (C-6, B-18). Every type of this table has the explicit `public init` of C-1.

### 4.8 Substitution and matching (T-10)

Files `Rules/Substitution.swift` and `Rules/Matching.swift`.

```swift
public struct Quantity: Sendable, Equatable { public let amount: Decimal; public let unit: MeasureUnit }

public enum LineStatus: Sendable, Equatable {
    case have, swap(substituteId: String), missing, missingOptional
    public var shown: ShownState { get }
}

public struct Match: Sendable, Equatable {
    public let recipe: Recipe
    public let servings: Int
    public let statuses: [LineStatus]     // one for each line of the recipe, in the recipe's order
    public let tier: MatchTier?
    public let rescued: [String]          // use-first ingredient ids behind `have` and `swap` lines, line order, each once (B-08)
    public var requiredMissing: Int { get }
    public var optionalMissing: Int { get }
}
```

| Symbol | Signature | Rule | Oracle |
|---|---|---|---|
| `Substitution.amount(of:servings:base:substituteId:content:)` | `(RecipeLine, Int, Int, String, ContentBundle) -> Quantity?` | B-10 | `substitute_amount` |
| `Matching.match(_:servings:rows:content:today:)` | `(Recipe, Int, [Row], ContentBundle, CalendarDay) -> Match` | B-08 | `match_recipe` |
| `Matching.statusLine(_:content:)` | `(Match, ContentBundle) -> String` | B-08 | `status_line` |
| `Matching.order(_:)` | `([Match]) -> [Match]` | B-09 | `order_matches` |
| `Matching.suggestions(content:rows:today:servings:)` | `(ContentBundle, [Row], CalendarDay, [String: Int]) -> [Match]` | B-09 | `suggestions` |
| `Matching.tierTitle(_:)` | `(MatchTier) -> String` | B-09 | `tier_title` |
| `Matching.tierTabText(_:count:)` | `(MatchTier, Int) -> String` | B-09 | `tier_tab_text` |

`Substitution.amount` is one expression, `line.amount × servings × factor ÷ base`, multiplied first and divided last (B-10); it returns `nil` when the kinds differ and the content has no factor. The B-10 vectors give an amount that is already written for the servings, so the harness passes `servings: 1` and `base: 1`. `Matching.suggestions` matches every recipe of the content, also those in no tier, at `servings[recipe.id]` or at the recipe's `baseServings` when the dictionary has no entry, and then orders. `tierTitle` and `tierTabText` take a `MatchTier`: the oracle's error for a recipe in no tier cannot be written.

### 4.9 Cook and deduct (T-10)

File `Rules/Cooking.swift`, `public enum Cooking`.

```swift
public struct Proposal: Sendable, Equatable {
    public let lineIndex: Int
    public let ingredientId: String      // the ingredient that is taken: the line's own or the chosen member
    public let kind: ProposalKind
    public let amount: Decimal           // in `unit`; 0 for a presence proposal
    public let unit: MeasureUnit
    public let stock: Decimal            // in `unit`; 0 for a presence proposal
    public let rowId: String?            // presence proposals only: the row that expires first
}

public struct OutcomeEvent: Sendable, Equatable {
    public let outcome: Outcome; public let source: OutcomeSource
    public let ingredientId: String?; public let name: String
    public let quantity: Decimal; public let unit: MeasureUnit; public let zone: StorageZone
    public let daysLeftAtEvent: Int
}

public struct CookResult: Sendable, Equatable { public let rows: [Row]; public let events: [OutcomeEvent] }
```

| Symbol | Signature | Rule | Oracle |
|---|---|---|---|
| `propose(recipe:servings:swaps:rows:content:today:)` | `(Recipe, Int, [String: String], [Row], ContentBundle, CalendarDay) -> [Proposal]` | B-16 | `propose_deductions` |
| `apply(_:presenceOn:to:today:)` | `([Proposal], Set<String>, [Row], CalendarDay) -> CookResult` | B-16 | `apply_deductions` |
| `stockLine(for:rows:today:)` | `(Proposal, [Row], CalendarDay) -> String` | B-16 | `stock_line` |

`swaps` maps the ingredient of a line to the member chosen for it; a line is identified by its ingredient (I-03), where the oracle uses the line's index. `presenceOn` holds the row ids of the presence proposals that the person switched on. `apply` returns the rows in the order it was given, with a shrunk row replaced in place and an emptied row removed. An event has no instant: Data adds it when it stores the event. `stockLine` returns the empty text for a proposal that has no row, which `propose` never makes.

### 4.10 Home and share text (T-10)

| Symbol | Signature | Rule | Oracle |
|---|---|---|---|
| `HomeRules.counts(rows:today:)` | `([Row], CalendarDay) -> HomeCounts` | B-21 | `home_model` |
| `HomeRules.cookNext(_:)` | `([Match]) -> Match?` | B-21 | `cook_next` |
| `HomeRules.cookNextLine(_:content:)` | `(Match, ContentBundle) -> String` | B-21 | `cook_next_line` |
| `ShareText.text(recipe:servings:shown:content:)` | `(Recipe, Int, [ShownState], ContentBundle) -> String?` | B-23 | `share_text` |

```swift
public struct HomeCounts: Sendable, Equatable {
    public let alertCount: Int; public let alertRows: [String]
    public let expiringSoon: Int; public let lowStock: Int; public let almostEmpty: Int
}
```

`HomeRules.cookNext` takes the matches already in the order of B-09 (`Matching.suggestions`). `ShareText.text` pairs the lines of the recipe with `shown` in order; a line without an entry is not listed, and an entry without a line is ignored.

### 4.11 Timers (T-10b)

File `Rules/Timers.swift`, `public enum Timers`. Seconds are the one `Double` of Core (C-2); the values of the vectors are whole seconds, halves and quarters, which a `Double` holds exactly.

```swift
public struct TimerTimes: Sendable, Equatable { public let startedAt: Double; public let duration: Double; public let endsAt: Double }
```

| Symbol | Signature | Rule | Oracle |
|---|---|---|---|
| `start(now:seconds:)` | `(Double, Int) -> TimerTimes` | B-22 | `start_timer` |
| `plusMinute(_:)` | `(TimerTimes) -> TimerTimes` | B-22 | `plus_minute` |
| `remaining(_:now:)` | `(TimerTimes, Double) -> Double` | B-22 | `remaining` |
| `fill(_:now:)` | `(TimerTimes, Double) -> Double` | B-22 | `fill` |
| `label(_:now:)` | `(TimerTimes, Double) -> String` | B-22 | `timer_label` |
| `idleText(seconds:)` | `(Int) -> String` | B-22 | `idle_text` |
| `isSessionDiscarded(now:lastTouchedAt:timerEnds:)` | `(Double, Double, [Double]) -> Bool` | B-22 | `session_discarded` |
| `alarmTitle(stepTitle:recipeTitle:)` | `(String, String) -> String` | B-22 | `alarm_title` |

Fallbacks (C-8): a value that is not finite reads as 0 for `remaining`; `fill` is 1 when `duration` is 0 or less or when a value is not finite; `idleText` writes a value below 0 as `0 sec`, and for an hour or more it drops seconds that are not a whole minute, which I-19 keeps out of real content. `label` rounds the remaining seconds up before it splits them.

### 4.12 Alarm planner (T-10b)

File `Rules/AlarmPlanner.swift`, `public enum AlarmPlanner`. The semantics and the cases are in `03-ENGINEERING/COOKING-TIMERS-AND-ALARMS.md` §5.

```swift
public struct PlannedTimer: Sendable, Equatable { public let stepPosition: Int; public let endsAt: Double; public let alarmId: String?; public let title: String }
public struct SystemAlarm: Sendable, Equatable { public let id: String; public let fireDate: Double? }   // nil: the alarm has no fixed date
public enum AlarmCall: Sendable, Equatable {
    case requestAuthorization
    case cancel(id: String)
    case forget(stepPosition: Int)
    case schedule(stepPosition: Int, fireDate: Double, title: String)
}
```

| Symbol | Signature | Rule | Oracle |
|---|---|---|---|
| `AlarmPlanner.plan(timers:now:system:authorization:)` | `([PlannedTimer], Double, [SystemAlarm], PermissionState) -> [AlarmCall]` | B-22 | `alarm_plan` |

The plan performs no call. `stepPosition` is the step's place in the recipe, counted from 1, as in the session. The names are those of the vectors (`stepPosition`, `fireDate`, `alarmId`, `op`). Ids are lower-case text; Services lower-cases an alarm's `UUID` string before it builds a `PlannedTimer` or a `SystemAlarm`.

### 4.13 Problem report and event log (T-10c)

Files in `Field/`. The design is in `03-ENGINEERING/FIELD-QUALITY.md`.

```swift
public enum EventCode: String, Sendable, CaseIterable { case appLaunch = "app.launch", appMemory = "app.memory", /* ... the 21 codes of B-26 in its order ... */ stateInvalid = "state.invalid" }
public enum ReportChannel: String, Sendable, CaseIterable { case appstore, testflight, development }
public enum AttachmentState: String, Sendable { case none, included, tooLarge = "too-large" }
public struct AttachmentPlan: Sendable, Equatable { public let state: AttachmentState; public let files: Int; public let bytes: Int }

public struct ReportRecord: Sendable, Equatable {
    public var appVersion: String?, build: String?, channel: ReportChannel?
    public var deviceModel: String?, osVersion: String?, osBuild: String?, calendar: String?
    public var tzOffsetMinutes: Int?, notifications: PermissionState?, alarms: PermissionState?
    public var reminderMinute: Int?, textSize: String?
    public var reduceMotion: Bool?, lowPower: Bool?, freeMB: Int?, items: Int?
    public var diagnosticSizes: [Int], eventLines: [String], note: String?
    public init()                                // every field nil or empty
}
```

The case name of an `EventCode` is its code in lower camel case (`store.open.fail` is `storeOpenFail`), in the order of the table of B-26, so that `EventCode.allCases.map(\.rawValue)` equals the vector list.

| Symbol | Signature | Rule | Oracle |
|---|---|---|---|
| `EventLog.utcText(epoch:)` | `(Int) -> String` | B-26 | `utc_text` |
| `EventLog.detailText(_:)` | `(String) -> String` | B-26 | `detail_text` |
| `EventLog.line(epoch:code:detail:)` | `(Int, EventCode, String) -> String` | B-26 | `event_line` |
| `EventLog.keep(_:newest:)` | `([String], Int) -> [String]` | B-26 | `log_keep` |
| `ProblemReport.factText(_:)` | `(String?) -> String` | B-25 | `fact_text` |
| `ProblemReport.noteText(_:)` | `(String?) -> String` | B-25 | `note_text` |
| `ProblemReport.attachmentPlan(sizes:limit:)` | `([Int], Int) -> AttachmentPlan` | B-25 | `attachment_plan` |
| `ProblemReport.build(_:)` | `(ReportRecord) -> String` | B-25 | `build_report` |
| `ProblemReport.firstLine` | `static let String`, the text `FOODSAFE-REPORT 1` | B-25 | `REPORT_FIRST_LINE` |

`EventLog.line` takes an `EventCode`, so a code outside the closed list cannot be written; the harness maps a code text that is not in the list to the expected `null` itself. `keep` has the default `Policy.logMaxLines`. A field of `ReportRecord` that is `nil` reads `unknown`, except the three that B-25 gives a word of their own: a `reminderMinute` of `nil` reads `off`, a `note` of `nil` reads `none`, and an empty `diagnosticSizes` reads `none`. A number outside the range that B-25 gives for it reads `unknown`; the types already rule out the boolean and fractional values that the vectors test as JSON.

## 5. Test support

Test support lives in the test target, never in `FoodSafeCore` (`Tests/FoodSafeCoreTests/Support/` in the package). `03-ENGINEERING/TESTING.md` maps every vector kind to the call it tests.

| File | Holds | Task |
|---|---|---|
| `Fixtures.swift` | loads `c1.json`, `kitchens.json`, `session-ss1.json` and `rules-vectors.json` from the test bundle; builds `Row`s, a `ContentBundle` (`parse` for an inline content, `decode` for `c1.json`) and the kitchens of `kitchens.json` | T-09 |
| `JSONValue.swift` | `enum JSONValue: Decodable, Equatable` with the cases `null`, `bool`, `int`, `double`, `string`, `array`, `object`. It decodes in the order bool, int, double, string, array, object, so that a JSON `true` or `1.5` is never read as an `Int` | T-09 |
| `VectorText.swift` | the text of a typed value as the vectors write it: `Badge`, `StockState` and `MatchTier` raw values (T-09); `LineStatus.vectorText` (`have`, `swap:<id>`, `missing`, `missingOptional`) and `matchText` (T-10) | T-09, T-10 |

The fixture files in the test target are byte copies of `03-ENGINEERING/fixtures/`. `python3 tools/rules_reference.py --check <the folder of the copy>` proves that they match a fresh run of the oracle; CI runs it.

## 6. Done when

Every task: its files are in the folders of §0 with the symbols of §4; the package builds with zero warnings in the Swift 6 language mode; no file of the target imports anything but Foundation; no API that `03-ENGINEERING/CODING-STANDARDS.md` bans appears; the tests below pass in CI.

**T-09** (types, support, content, expiry, amounts, availability, stock, add picker, starter, reminder, outcomes, stepper)

- The vectors of B-01, B-02, B-03, B-05, B-06, B-07, B-11, B-12, B-17, B-18, B-20, B-24 and B-27 pass. B-04 has no vectors of its own: B-05 carries a base and a number of servings. The vectors test `Amounts.numberText` only through `Amounts.amountText`, so a test checks for every `text` vector of B-05 that the amount text starts with the number text of the same arguments followed by a space.
- Every constant of `Policy` equals its row of the policy table, by literal.
- `CalendarDay` gives these day numbers, which were computed with Python's `datetime.date`, a proleptic Gregorian calendar. Each date also round-trips through `init(dayNumber:)` and `iso`.

| Date | `dayNumber` | Date | `dayNumber` |
|---|---|---|---|
| `0001-01-01` | -719162 | `2000-03-01` | 11017 |
| `1900-03-01` | -25508 | `2024-02-29` | 19782 |
| `1969-12-31` | -1 | `2026-04-18` | 20561 |
| `1970-01-01` | 0 | `2100-03-01` | 47541 |
| `2000-02-29` | 11016 | `9999-12-31` | 2932896 |

- `CalendarDay(iso:)` returns `nil` for `2026-02-29`, `2100-02-29`, `2026-13-01`, `2026-00-10`, `2026-4-18`, `2026/04/18`, `20260418`, ` 2026-04-18`, `0000-01-01`, and for a date written with digits that are not ASCII. `adding(days:)` gives `2027-01-01` for `2026-12-31` plus 1, `2024-02-29` for `2024-02-28` plus 1, `2100-03-01` for `2100-02-28` plus 1, and does not trap for `Int.max` or `Int.min`.
- `parseDecimal` accepts `0`, `12`, `0.5`, `7.250000` and refuses the empty text, `.5`, `5.`, `1e3`, `-1`, `+1`, `1,5`, `12abc`, ` 1`, `1.1234567` and a text with a non-ASCII digit. `roundHalfUp` turns 2.5 into 3, 0.125 at scale 2 into 0.13 and 0.12499 at scale 2 into 0.12. `scaledInt` returns `nil` for a value beyond 10^15.
- `ContentBundle.decode` accepts `c1.json` and the inline contents that have factors. For each of I-01 to I-10 and I-19, a test changes `c1.json` in one place and expects the error of §3.1. The two inline contents without factors fail `decode` with `missingFactor` and load with `parse`. A text that is not JSON, a missing field and a decimal such as `1e3` throw `unreadable`.

**T-10** (substitution, matching, cook and deduct, Home, share text)

- The vectors of B-08, B-09, B-10, B-16, B-21 and B-23 pass, with `Fixtures` and `matchText` as support.
- `Substitution.amount` is one expression (B-10); no function of Core divides a scaled amount before it multiplies it by a factor.
- The vectors do not carry the `name` and the `zone` of an `OutcomeEvent`, so a test checks that each event of a cook has the name and the zone of the row that was removed (B-16).
- The vectors write the `amount` of a presence proposal as `null` and never write `stock`, so a test checks that a presence proposal has `amount` 0, `stock` 0 and the `rowId` of the row that expires first, and that an amount proposal has no `rowId` (B-16).

**T-10b** (timers and alarm planner)

- The vectors of B-22 (`reading`, `idle`, `discard`, `alarmTitle`, `alarmPlan`) pass. `fill` is compared with the absolute tolerance of B-22 and everything else exactly.
- `AlarmPlanner.plan` gives, for the generated cases of `03-ENGINEERING/COOKING-TIMERS-AND-ALARMS.md` §5, the plan that the table states; the `alarmPlan` vectors are those cases.

**T-10c** (problem report and event log)

- The vectors of B-25 and B-26 pass, and `EventCode.allCases.map(\.rawValue)` equals the vector `eventCodes`.
- No function of `Field/` reads the file system, the clock or the system: it builds text from its arguments.
- `ProblemReport.build(ReportRecord())` is exactly these 18 lines, joined by LF with no line break at the end (checked on the oracle with an empty record):

```text
FOODSAFE-REPORT 1
App: unknown (unknown)
Channel: unknown
Device: unknown
System: iOS unknown (unknown)
Calendar: unknown
Time zone: unknown
Notifications: unknown
Alarms: unknown
Reminder: off
Text size: unknown
Reduce Motion: unknown
Low Power Mode: unknown
Storage free: unknown
Items: unknown
Diagnostics: none
Events: 0
Note: none
```

## 7. To confirm

Settled by the T-09 and T-10 vectors on the iOS 26.5 simulator (CI run 48409231887): `NSDecimalRound` with `.plain` rounds every B-05 tie up, the `Decimal` arithmetic keeps the boundary cases exact, `Decimal(string:locale:)` behaves as the shape check of C-4 expects, typed throws compiles in the Swift 6 language mode of CI, and `JSONDecoder` refuses `true` and `1.5` for an `Int` (the B-25 report vectors with `items: true` and `freeMB: 1.5`).

| Item | What is not known | Settled by |
|---|---|---|
| `lowercased()` outside ASCII | Whether it equals Python's `lower()` for every character, for example `İ`. The vectors hold ASCII names only, and every order stays total (C-7), so no rule depends on it. | nothing: recorded only |
