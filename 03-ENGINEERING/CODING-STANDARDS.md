# Coding standards

The few rules that every Swift file of FoodSafe obeys, and the table of what is banned. They are short on purpose: the architecture (`03-ENGINEERING/ARCHITECTURE.md`) and the Core conventions (`03-ENGINEERING/CORE-API.md` C-1 to C-13) carry the rest. A rule here is checked by a build, a test or the banned-API script of T-00, not by a reviewer's memory.

## 1. Rules

1. **Swift 6 language mode and zero warnings**, in every target and every test target. A warning is fixed at its cause. It is never silenced with a pragma, a flag, `@preconcurrency` or `nonisolated(unsafe)`, except where §5 allows.
2. **No trap in app code.** No `!`, `try!`, `as!`, `fatalError`, `precondition`, `assert`, `preconditionFailure` or unchecked index. A test file may use `try` and `#require`. The one place where the code meets a state that the rules exclude writes `state.invalid` with a word of `StateCheck` and takes the safe branch (`03-ENGINEERING/FIELD-QUALITY.md` §4).
3. **No force-unwrapped resource.** A font, an image or a file that cannot be found falls back as the surface spec says and writes `state.invalid`. `FoodSafeAppTests` finds a missing one before a person does (TESTING §5).
4. **Errors are typed and reach a state.** A function that can fail throws a typed error that the model turns into the state of the surface spec. A `catch` that does nothing is a defect.
5. **The one error that is ignored on purpose** is a failure to write the event log or a diagnostic file (`EventLogStore`, `DiagnosticsStore`): the log is never the cause of a problem. It carries a comment that names `FIELD-QUALITY.md` §1 rule 5. No other `catch` or `try?` swallows an error.
6. **No network, no third-party code, no analytics, no account.** `import` of a package outside Apple's SDK fails the review. The app contains no URL session.
7. **A rule is never written twice.** A number, an order or a sentence that a business rule decides is computed by a Core function. A view or a model that formats an amount, an expiry text or a status has a defect.
8. **Names.** Types in `UpperCamelCase`, functions and properties in `lowerCamelCase`, no abbreviation that a reader must look up. A type is never named `Unit`, `Timer`, `Stepper` or `Content` (CORE-API, Names). A file holds one main type and is named after it.
9. **Size.** A view file has at most 200 lines and a type at most 300. A longer one is split by meaning, not by line count.
10. **Comments say why.** A doc comment on every public symbol; the first words of a rule function are `/// B-nn` (C-9). A comment that repeats the code is removed.
11. **Texts live in one place.** A user-facing string is a constant of `FoodSafeFeatures/Copy/` or comes from a Core rule. A literal in a view is a defect (ARCHITECTURE §6).
12. **No literal colour, size or font name in a view.** They come from `Design/` tokens (ARCHITECTURE §6).
13. **Accessibility is part of the view.** Every control has the identifier `sNN.<element>`, a label and, where it has one, a value (R-00-11, `03-ENGINEERING/ACCESSIBILITY.md`). It is written with the view, not afterwards.
14. **Tests with the code.** Code that a model or a rule needs arrives with its test in the same commit (TESTING §2).
15. **Commits are small and green.** One task step per commit, the build and the tests passing, a message that says what changed and which card.

## 2. Banned API

The check is `tools/check_banned_api.sh` (written in T-00): it runs these patterns over the files in scope and prints the rule id of each hit; a hit fails CI. `scope` is a path glob.

| Id | Pattern | Scope | Why |
|---|---|---|---|
| X-01 | `DispatchQueue\.main\.async` | all Swift | Swift concurrency and `@MainActor` are the app's model; a dispatch hides an isolation error. |
| X-02 | `Task\.detached` | all Swift | It drops actor isolation and priority; a plain `Task` inherits them. |
| X-03 | `\bDate\(\)` | `Packages/FoodSafeKit/Sources/FoodSafeCore/**`, `FoodSafeData/**`, `FoodSafeFeatures/**` | Time is a parameter (C-6); only `SystemClock` in Services reads the clock. |
| X-04 | `Calendar\.current\|TimeZone\.current\|Locale\.current` | Core, Data, Features | The same; `DayCalendar` is the one place. |
| X-05 | `UUID\(\)` | Core | Ids are parameters (C-6). |
| X-06 | `\btry!\|\bas!\|fatalError\(\|precondition\(\|assert\(` | `Sources/**` | No trap (rule 2). |
| X-07 | `URLSession\|NWConnection\|CFNetwork` | all Swift | No network. |
| X-08 | `UserDefaults\|@AppStorage\|@SceneStorage` | all Swift | Settings live in the store (DATA-MODEL §1). |
| X-09 | `Decimal\(string:` | Core outside `DecimalSupport.swift` | One parsing place (C-4). |
| X-10 | `String\(format:\|NumberFormatter\|\.formatted\(` | Core, Features | Text is built by Core from integers (C-5); a view never formats a number. |
| X-11 | `import (Alamofire\|Firebase\|Sentry\|Crashlytics\|Mixpanel\|Amplitude)` | all Swift | No third-party code or analytics. |
| X-12 | `@unchecked Sendable` | all Swift except `FoodSafeServices/Diagnostics/MetricKitDiagnosticsSource.swift` | §5. |
| X-13 | `nonisolated\(unsafe\)\|@preconcurrency` | all Swift | A warning is fixed, not hidden. |
| X-14 | `\.localizedCompare\|\.localizedStandardCompare` | Core | Orders are scalar orders (C-7). |
| X-15 | `print\(\|NSLog\(\|os_log\(\|Logger\(` | `Sources/**` | The event log is the only log (FIELD-QUALITY §4). |
| X-16 | a literal colour (`Color(red:`, `Color.white`, `#colorLiteral`, `UIColor(`, `NSColor(`), a literal font (`Font.custom(`, `.font(.system(`, one of the five font names), `Image(systemName:`, or a literal size (`.padding(12)`, `.frame(width: 12)`, `.cornerRadius(8)`, `.offset(x: 8)`, `spacing: 8`, `minimum: 8`, `lineWidth: 2`) | `FoodSafeFeatures/**`, except the token files `Design/Tokens/Palette.swift`, `Design/Type/FSTextRole.swift` and `Design/Type/FSFace.swift` | A view or component names no literal colour, size or font: they come from the design tokens (ARCHITECTURE §6). |

A test file is out of scope of X-06 and X-15 only. The script's own test feeds it a file with each pattern and checks that each is found.

## 3. Style that the compiler cannot check

- Prefer value types; a class is for `@Observable` models, `@Model` records and the system's own protocols.
- Prefer early return over nesting; no function longer than a screen.
- Prefer a small `enum` with cases over a string or a Boolean pair that can contradict itself.
- A view body that has a conditional with more than one branch of logic moves the condition to the model.
- No commented-out code is committed.

## 4. Files that are generated or fixed

The files of `03-ENGINEERING/fixtures/`, `tools/replica-texts.json` and the blocks marked `GENERATED` in the kit are written by the tools. They are never edited by hand (`05-PLAN/tasks/README.md`).

## 5. Concurrency

- Everything that touches a view or a model is on the main actor. Actors are `EventLogStore`, `DiagnosticsStore` and `AlarmCoordinator`.
- A value that crosses an isolation boundary is `Sendable`; Core's types already are (C-1).
- `@unchecked Sendable` is allowed once: on `MetricKitDiagnosticsSource`, which MetricKit requires to be an `NSObject` subscriber. It must be a `final` class with immutable stored properties and carry a comment that names this section (`03-ENGINEERING/FIELD-QUALITY.md` §5). If the compiler accepts the class without it, the attribute is removed.
- A callback API of the system is wrapped once, in Services, into an `async` function or an `AsyncStream`; no model holds a completion handler.
- Long work is never on the main actor. The app has none that needs to leave it (the data is a few hundred small records), so a new background task is a decision recorded in `05-PLAN/QUESTIONS.md`.
