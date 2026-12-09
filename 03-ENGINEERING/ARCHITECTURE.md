# Architecture

How the FoodSafe code is divided, where each file lives, which part may talk to which, and how a launch, a screen and a system call fit together. The rules are in `01-PRODUCT/BUSINESS-RULES.md`, the Swift shape of the rules in `03-ENGINEERING/CORE-API.md`, what is stored in `01-PRODUCT/DATA-MODEL.md`, and what each screen does in `01-PRODUCT/SURFACE-SPECS.md`. This document adds nothing to them. It fixes the shape that holds them, so that the code, the tests and the task cards describe one thing.

**The kit root is the project root.** The folder that holds `AGENTS.md` is the repository root, and every path in the kit is relative to it. The code is added beside the kit folders. The kit's content files are the app's content files: the project reads `04-CONTENT/content.json`, `assets/art/` and `assets/fonts/` where they are and never copies them.

## 1. Layers

```text
FoodSafeCore  <-  FoodSafeData  <-  FoodSafeServices  <-  FoodSafeFeatures  <-  App
```

A layer imports itself and the layers to its left, and nothing else. This is enforced by the target dependencies of the package (§2), so a wrong import does not compile.

| Layer | Is | Imports | Never |
|---|---|---|---|
| `FoodSafeCore` | every rule, every value type and the content decoder; pure functions | Foundation | a screen, storage, a clock, a system service (C-6 of CORE-API) |
| `FoodSafeData` | SwiftData records, the schema, `KitchenStore` | Core, SwiftData | a screen, a notification, an alarm |
| `FoodSafeServices` | the code that calls the system behind seams: alarms, notifications, the day, diagnostics, the event log files, mail availability, haptics, screen-awake | Core, Data, AlarmKit, UserNotifications, MetricKit, UIKit where a system type needs it | a SwiftUI view |
| `FoodSafeFeatures` | the model and the view of every surface, the design system, the copy, the navigation | Core, Data, Services, SwiftUI | a direct call of AlarmKit, UserNotifications, MetricKit or SwiftData; a rule written again (a model calls Core) |
| App | the entry point, the composition root, launch routing, the real wiring, the debug wiring | all layers | a rule, a screen |

**Where a rule lives.** A number, a sentence or an order that a business rule decides is computed by Core and nowhere else. A view never formats an amount, a date text or a status. When a view needs text that no rule writes, the text is in the copy (§6).

**The Field code** (`FIELD-QUALITY.md`): `EventCode`, `EventLog` and `ProblemReport` are in Core (`Field/`); `EventLogStore`, `DiagnosticsStore`, `DiagnosticsSource` and the fact reader are in Services; the model of S-18 and S-19 is in Features; the mail composer is presented by the App target (§5).

## 2. Repository layout

```text
AGENTS.md  opencode.json  project.yml  README.md  .gitignore
00-READ-FIRST/ 01-PRODUCT/ 02-DESIGN/ 03-ENGINEERING/ 04-CONTENT/ 05-PLAN/ 06-PROMPTS/ tools/ assets/    (the kit)
Packages/FoodSafeKit/
  Package.swift
  Sources/
    FoodSafeCore/        Types/ Support/ Content/ Rules/ Field/
    FoodSafeData/        Schema/ Store/
    FoodSafeServices/    Alarms/ Notifications/ Calendar/ Diagnostics/ Files/ Mail/ Platform/
    FoodSafeFeatures/    Design/ Copy/ Shell/ Home/ Inventory/ Item/ Picker/ UseFirst/ Recipes/ Recipe/ Cooking/ Settings/ Welcome/ Starter/ Problems/
    FoodSafeFakes/       fakes of every seam of Services (Debug builds only, §7)
  Tests/
    FoodSafeCoreTests/  FoodSafeDataTests/  FoodSafeServicesTests/  FoodSafeFeaturesTests/
App/
  Sources/               FoodSafeApp.swift, CompositionRoot.swift, LaunchRouter.swift, MailComposerView.swift, DebugLaunch.swift
  Resources/             PrivacyInfo.xcprivacy, Info.plist values, the app icon
  AppTests/              FoodSafeAppTests
  UITests/               FoodSafeUITests
.github/workflows/       ci.yml, release.yml
```

- **One local package** holds the four layers and the fakes. Each layer is a library target; a test target depends on its own layer and on the layers to its left, never on a layer to its right (TESTING §1). `Package.swift` declares the Swift 6 language mode for every target (`swiftLanguageModes: [.v6]`), the platform `iOS` at the minimum system of the kit and `macOS` at the version that lets `swift test` run locally. The first run of T-00 accepted both lines; CI runs the Core tests in the simulator scheme like the others, because `swift test --filter` still builds every target and the layers above Core are iOS-only.
- **The Xcode project is generated** from `project.yml` by XcodeGen on the runner and is never committed (`.gitignore`). `project.yml` holds the app target, `FoodSafeAppTests`, `FoodSafeUITests`, the package reference, the resource folders (`04-CONTENT/content.json`, `assets/art` and `assets/fonts` as folder references, `type: folder`; the first run of T-00 put them in the bundle as `content.json`, `art/` and `fonts/`), the Info.plist values and the build settings. The exact build commands are in `03-ENGINEERING/BUILD-ENVIRONMENT.md`.
- **The target names** are `FoodSafeCore`, `FoodSafeData`, `FoodSafeServices`, `FoodSafeFeatures`, `FoodSafeFakes`, `FoodSafeCoreTests`, `FoodSafeDataTests`, `FoodSafeServicesTests`, `FoodSafeFeaturesTests`, `FoodSafeAppTests`, `FoodSafeUITests`, and the app target `FoodSafe`. The bundle identifier is an owner input (`OWNER-INPUTS.md`).
- **File size.** No view file has more than 200 lines and no type more than 300 (CODING-STANDARDS). A surface that needs more is split into subviews in its own folder.

## 3. Data flow

1. **Content** is decoded once at launch by `ContentBundle.decode` from the bytes of `content.json` in the bundle. A failure is E-10: S-18 shows and nothing else runs.
2. **State** lives in two places only. Stored state (rows, outcomes, session, timers, settings, saved recipes) is in `KitchenStore`. Screen state (a search text, an open sheet, the servings of a recipe that is not being cooked) is in the model of the surface and is forgotten with it.
3. **A model** is a `@MainActor @Observable final class` made with its dependencies as init arguments: the content, `KitchenStore`, the services it needs as protocols, and `AppClock`. It exposes values that a view draws and functions that a view calls. A model never holds a view type and never imports anything but Core, Data, Services and Foundation.
4. **A view** reads a model and calls its functions. It has no logic that a test could need: a state that a test must check is a property of the model.
5. **A write** goes through `KitchenStore` (one operation, one ending: DATA-MODEL §6). After a successful write the model reads the stock again and recomputes what it shows from Core. There is no cache that a write must remember to clear: the model recomputes from the stored rows.
6. **Time.** Models receive `AppClock` (§4) and never read the real clock. `AppModel` publishes `today` and refreshes it when the app becomes active and when `NSCalendarDayChangedNotification` arrives (R-00-7, E-08).
7. **Errors.** A function of Data throws a typed error (`WriteError`, `StoreError`). The model turns it into the state that the surface spec names (E-06, E-07, E-10) and sends one event to the log. A model never swallows an error without an event, with the single exception named in CODING-STANDARDS.

## 4. Services and seams

Each system service sits behind a protocol with a real type in `FoodSafeServices` and a fake in `FoodSafeFakes`. A model only sees the protocol. Every seam is `Sendable`.

| Seam | Real type | What it does | Where its behaviour is decided |
|---|---|---|---|
| `AppClock` | `SystemClock` | `now() -> Double` and `today() -> CalendarDay` through `DayCalendar`, the only code in the app that reads `Date()`, `Calendar.current` or `TimeZone.current` | CORE-API C-6 |
| `AlarmService` | `AlarmKitService` | permission, schedule, cancel and the two update streams; carries out the calls of Core's alarm planner | `COOKING-TIMERS-AND-ALARMS.md` §4 and §5 |
| `AlarmCoordinator` | `AlarmCoordinator` (an actor) | makes the plan from the store and the system, carries it out in order, never overlaps two runs, runs again once when work arrived meanwhile | `COOKING-TIMERS-AND-ALARMS.md` §5.3 and §5.4 |
| `DigestService` | `UserNotificationsDigest` | permission, and the one notification per day for the next days that have something to say | B-17 |
| `EventSink` | `EventLogStore` (an actor) | `record(_:_:)` writes `Application Support/FoodSafe/events.log` | `FIELD-QUALITY.md` §4 |
| `DiagnosticsSource` | `MetricKitDiagnosticsSource` | `start()`; delivers each payload to `DiagnosticsStore` | `FIELD-QUALITY.md` §5 |
| `FactReader` | `SystemFactReader` | the device and app facts of the problem report | `FIELD-QUALITY.md` §3.3 |
| `MailService` | `SystemMailService` | says whether mail can be sent; the App target presents the composer and reports its result | `FIELD-QUALITY.md` §3.1, S-19 |
| `Haptics` | `SystemHaptics` | the named haptics of `02-DESIGN/MOTION-AND-HAPTICS.md`, and nothing when the system has none | MOTION-AND-HAPTICS |
| `ScreenAwake` | `SystemScreenAwake` | keeps the screen on during cooking and gives the switch back on every exit | S-07 |

**Concurrency.** Swift 6 language mode, zero warnings. UI and models are on the main actor. `EventLogStore`, `DiagnosticsStore` and `AlarmCoordinator` are actors. `KitchenStore` is `@MainActor` (DATA-MODEL §6). A callback from the system (MetricKit, the notification centre, the alarm streams) enters through an `async` function or an `AsyncStream`, never through a completion handler that touches a model. `DispatchQueue.main.async` and `Task.detached` are banned (CODING-STANDARDS).

## 5. Launch

The App target owns the order of the first second. `CompositionRoot` makes the real services (or the fakes of §7), and `LaunchRouter` decides the first surface by N-08.

1. Make `EventLogStore`. Start `MetricKitDiagnosticsSource` (its failure is logged and never blocks).
2. Decode the content. On failure send `content.load.fail` and show S-18 in its recipe variant.
3. `KitchenStore.open`. On failure send `store.open.fail` and show S-18 in its store variant (R-18-1: when both fail, the store variant shows).
4. `discardSessionIfIdle`, then the alarm coordinator runs once (DATA-MODEL §7).
5. Show S-18, S-01, S-14 or the tabs by N-08.
6. Whenever the scene becomes active: refresh `today`, call `discardSessionIfIdle`, run the alarm coordinator, make the digest again.

`MailComposerView` wraps `MFMailComposeViewController` and lives in the App target because it is a UIKit type that no model may touch; the S-19 model asks `MailService` whether mail can be sent and receives the result as a value.

## 6. Features

**Navigation.** `Shell/` holds `RootTabs` (the native three-tab `TabView` of N-01), one `NavigationStack` per tab with a typed `Route` enum, and `AppRouter`, an `@Observable` object that every cross-tab move goes through (N-05, N-07, N-09). A route is a value, so a test can ask what a tap leads to without a view.

**One folder per surface group.** The model and the views of S-nn are in the folder named in §2: `Home/` S-02 and S-17, `Inventory/` S-04, `Item/` S-03, `Picker/` S-15, `UseFirst/` S-12, `Recipes/` S-05, `Recipe/` S-06, S-08, S-09, `Cooking/` S-07 and S-16, `Settings/` S-13 (with the About and Licenses pages), `Welcome/` S-01, `Starter/` S-14, `Problems/` S-18 and S-19. The name of a model is `<Surface>Model`, of a view `<Surface>View`.

**Design.** `Design/` holds the tokens as Swift constants that equal `02-DESIGN/tokens.json` (a test compares them), the font loading, the art loader (one function: an art id to an image, with the fallbacks of the surface specs), the shared components (card, chip, row, button styles, the Undo bar, the toast) and the motion and haptic helpers. A surface uses components and tokens and never a literal colour, size or font name.

**Copy.** `Copy/` holds every text of the app in one place, one file per surface, as constants in a caseless `enum` (`Copy.s02.banner`). A text that a rule writes (an amount, a badge, a status) is not here. A reviewer can compare the folder with SURFACE-SPECS line by line, and a test compares the strings that the specs put in backticks.

**Accessibility identifiers** follow R-00-11 (`sNN.<element>`), set from one helper so that a typo is a compile error (a constant for each element).

## 7. Debug wiring

The App target reads the launch argument `-FoodSafeUITest` under `#if DEBUG` only. With it the composition root uses `FoodSafeFakes` (a fixed clock at `2026-04-18`, the fake alarm, digest and mail services) and a store held in memory that holds the kitchen of the argument `-FoodSafeKitchen <K1|K2|...|empty>`. Without the argument the app is the real one. `FoodSafeFakes` is wrapped in `#if DEBUG` from its first line to its last, so a Release build contains none of it (`FoodSafeAppTests` checks that the Release binary has no symbol of it; `confirm` how, in BUILD-ENVIRONMENT).

## 8. Folders on the phone

`Application Support/FoodSafe/` holds `events.log` and `Diagnostics/` (FIELD-QUALITY §4 and §5). The SwiftData store is in its default place and is not a file that the code names. The folder is excluded from backup if the build shows that this is needed (`confirm`); it holds no personal content. Nothing is written to `Documents` or to `UserDefaults`, and the app has no extension, no widget and no shared container.

## 9. To confirm

Settled by the first run of T-00: the macOS platform line is accepted (the Core tests ran with `swift test` on the runner), and a package target is linked into the app and tested through XcodeGen's `packages:` key without a manual scheme.

| What | How it is checked |
|---|---|
| That `#if DEBUG` inside a package target follows the app's configuration | a Release build and a symbol check (§7) |
| Typed throws in Core | CORE-API §7 |
