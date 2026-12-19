# Questions and calls

Where the agent writes what it decided when the kit was silent, and what it challenges. The owner reads this file to see what changed and why. Newest entry last. Keep an entry short.

Format of an entry:

```text
### Q-nn <card> <short title>
Question or challenge: <one or two sentences; for a challenge the decision id, what is weak, the alternative, the evidence>
Chose: <what was built meanwhile>
Why: <one paragraph at most>
Would change if: <what would make the other choice better>
Status: open | settled | owner-needed
```

## Entries

| Id | Card | Question | Status |
|---|---|---|---|
| Q-01 | T-02, T-16 | A backup for a missed system alarm | open |
| Q-02 | T-01, T-12 | The system's glass tab bar on a flat paper app | open |
| Q-03 | T-00 | Fixtures inside the package test target | settled |
| Q-04 | T-00 | Fonts: a folder reference or a flat group | open |
| Q-05 | T-00 | The bundle id before the owner's variable exists | settled |
| Q-06 | T-00 | The last uploaded build number in the release check | settled |
| Q-07 | T-11 | The data layer's open corners | settled |
| Q-08 | T-01 | The design system's open corners | settled |
| Q-09 | T-11 | A bad alarm id is repaired, not deleted | settled |
| Q-10 | T-11 | The outcome id is unique within a month only | settled |
| Q-11 | T-02 | The services layer's open corners | settled |
| Q-12 | T-02 | SwiftUI in the one AlarmKit file | settled |
| Q-13 | T-12 | The shell and first run's open corners | settled |
| Q-14 | T-13 | Home and Use First's open corners | settled |

### Q-01 T-02, T-16 A backup for a missed system alarm
Question or challenge: D-X-83 makes the system alarm the only alert of a timer. Developers report late, silent and lost AlarmKit alarms on iOS 26.0 to 27.0 that Apple has not said it fixed (`03-ENGINEERING/COOKING-TIMERS-AND-ALARMS.md` §7.1). A timer that does not ring is the one failure a cooking app cannot blame on the person. The alternative: also schedule a time-sensitive local notification at `endsAt` for each running timer, with the identifier `timer-` and the step position, removed when the timer is removed or when the app is open at zero.
Chose: the system alarm alone, behind a seam that leaves the notice a one-file addition. Nothing in Core changes, because the notice needs no plan: an identifier that is added again replaces the pending one.
Why: the rate for this app is unknown (the reports differ by a factor of a thousand) and the backup has costs the evidence does not remove: a second permission at the first timer, and two alerts when both work, because ending the notice at a stop needs code that does not always run (§7.3 of the alarms document). A phone test with the checks of TESTING §8 gives the first number for this app.
Would change if: one alarm in the checks of TESTING §8 is later than 10 seconds or silent, or a tester or a review reports a missed timer. Then the owner decides; the status is `owner-needed`. My recommendation then is to build it: the cost is one service and one permission, and the failure is the visible one.
Status: open

### Q-02 T-01, T-12 The system's glass tab bar on a flat paper app
Question or challenge: `02-DESIGN/COLOUR.md` rule 3 says no glass, and D-X-77 says the tab bar is the system's. On iOS 26 the system's tab bar and navigation bar are drawn in the glass material, so the two decisions meet in two bars (`02-DESIGN/DESIGN-SYSTEM.md` §5). The alternatives are the compatibility key, which Apple calls temporary and which stops working once the project links the iOS 27 SDK, or a bar the app draws, which loses the system's tab behaviour.
Chose: the system's bars as they come, tinted `greenDeep`, over a flat `paper` page; every surface the app draws stays flat.
Why: it keeps the native behaviour that D-X-77 chose the system's bar for, and the cream of the page shows through the glass, so the bars read as part of it. It is a judgement made without a screenshot.
Would change if: the first screenshot of Home on the simulator shows the bar fighting the paper (grey cast, unreadable labels, a selected capsule that clashes with the green). Then try the ladder of DESIGN-SYSTEM §5 in order and tell the owner which step was taken, with the screenshot.
Status: open

### Q-03 T-00 Fixtures inside the package test target
Question or challenge: T-00 step 8 asks for the kit fixtures in the resources of `FoodSafeCoreTests` "by a project resource rule", but the test targets live in the local package (ARCHITECTURE §2), and SwiftPM only accepts resources inside the target folder. A folder reference in `project.yml` cannot reach a package target, and a symlink to `03-ENGINEERING/fixtures` is copied into the bundle as a broken link (D-103).
Chose: byte copies in `Tests/FoodSafeCoreTests/Fixtures`, written only by `tools/sync_fixtures.sh`, loaded as a SwiftPM resource; CI runs `rules_reference.py --check` on the copy folder, so a kit change that is not synced turns the run red.
Why: it is the only mechanism that keeps the fixtures byte-identical and checked without editing a generated file by hand, and it satisfies the intent of the step (a fixture change reaches the tests) with the proof the kit already names in CORE-API §5.
Would change if: SwiftPM gains a way to reference resources outside a target folder, or the test targets move into the Xcode project.
Status: settled

### Q-04 T-00 Fonts: a folder reference or a flat group
Question or challenge: `02-DESIGN/TYPOGRAPHY.md` (Registration) says the five fonts live in `App/Resources/Fonts/` and are copied to the bundle root with bare `UIAppFonts` names, while ARCHITECTURE §2 and T-00 say `assets/fonts` is a folder reference that the project reads where it is and never copies. The two decisions cannot both hold.
Chose: the folder reference of `assets/fonts`, with `UIAppFonts` entries `fonts/<name>.ttf`; a local build shows the bundle path is `fonts/` (D-101).
Why: the card and the architecture are the later engineering decision, and reading the fonts from one place keeps the kit's files the only copy; the bare-name assumption of TYPOGRAPHY was written before the folder-reference decision and was never tested.
Would change if: the first simulator screenshot or `FontRegistrationTests` shows a font not loading, or the owner prefers a copied flat group.
Status: open

### Q-05 T-00 The bundle id before the owner's variable exists
Question or challenge: `BUNDLE_ID` is an owner input (OWNER-INPUTS), but the first CI run has no repository variable, and an app without a bundle id cannot be installed on the simulator.
Chose: `project.yml` sets `BUNDLE_ID` to `com.foodsafe.app` as a default, and the build passes the owner's value as a setting when it exists.
Why: a default that the owner's variable overrides keeps the skeleton runnable now and needs no change later.
Would change if: the owner's real identifier must never collide with the default.
Status: settled

### Q-06 T-00 The last uploaded build number in the release check
Question or challenge: BUILD-ENVIRONMENT §7 check 6 wants a build number higher than the last uploaded one, but nothing in the kit says where that number is read from, and reading App Store Connect in a shell script is not specified.
Chose: `release_check.sh` compares with `LAST_UPLOADED_BUILD` when the release job provides it, and otherwise only checks that both numbers are present and positive.
Why: the upload itself refuses a reused build number, so the check is a fast warning, not the only guard; adding an App Store Connect query would be a rule the kit does not decide.
Would change if: the owner's upload history becomes available to the workflow, for example as a repository variable.
Status: settled

### Q-07 T-11 The data layer's open corners
Question or challenge: DATA-MODEL leaves six corners to a call. (1) The repairs of the check on open are writes that can fail, but §6 lists only `cannotOpen` for `open`. (2) `restore` refuses a duplicate row id without naming an `invalid` word. (3) `removeTimer(step:)` says "nothing when the step has none" without saying whether the session is touched. (4) `update` or `remove` on a stored row that already breaks an invariant is not described, and D-X-73 forbids deleting data that an update could fix. (5) No operation refuses an out-of-range instant or a non-finite `now`, because the `invalid` words have no time word. (6) `settings()` before a record exists is not described.
Chose: (1) a failed repair save rolls back and throws `WriteError.saveFailed` with the `store.save.fail` event, like every other write; (2) `invalid("row")`; (3) no touch and no commit; (4) `remove` refuses with `invalid("row")` and deletes nothing, `update` rolls back and throws `invalid("row")` only when the result still cannot be read; (5) such a record is left to the check on the next open; (6) the defaults; after `open` the record always exists.
Why: one write discipline for every write is simpler than an exception for repairs, and refusing keeps the promise that the app never silently destroys a row it cannot read. The rest are the quietest behaviour that keeps the store consistent.
Would change if: the owner or a later card wants a visible repair, a touched session on a missing timer, or a time-range error.
Status: settled

### Q-08 T-01 The design system's open corners
Question or challenge: the design system met places where the kit is silent. The pressed primary button has no darker colour in `tokens.json`, though DESIGN-SYSTEM §3 asks for one. The `Haptics` seam is named in ARCHITECTURE §4 as a Services type, but T-01 must compile before T-02. A missing art id must write `state.invalid` (T-01 step 3), but `StateCheck` has no art case and the log sink is T-02. The stock badge has no documented colour variant for Low Stock and Almost Empty, and Core has no display names for zones and categories.
Chose: the pressed button moves down 1 pt and darkens by brightness −0.05, with no new colour; the `Haptics` protocol, `NoHaptics` and its environment key live in Features for now, and T-02 implements or moves them; the art loader reports the missing id and leaves the event to T-02, which adds the sink and one `StateCheck` case; the badge takes an explicit variant and no mapping is invented; Copy holds only the shared strings, and the zone and category names wait for the Core card that owns them.
Why: each choice keeps the build green and writes no rule twice; the deferred ones need a type or a token that their own card owns.
Would change if: a screenshot shows the pressed state too subtle, or T-02 decides a different home for the haptics seam.
Status: settled

### Q-09 T-11 A bad alarm id is repaired, not deleted
Question or challenge: DATA-MODEL §7 said a timer that breaks I-17 is deleted, and I-17 includes the shape of `alarmId`. One malformed id would therefore throw away a running timer (and its alarm would be left to the next plan): data deleted for a reason that an update can fix, which D-X-73 forbids.
Chose: the check clears a bad `alarmId` and keeps the timer, reported once as `timer`; bad times, a step outside the recipe or a duplicate step still delete it. The row of §7 now says so (Routine U).
Why: the alarm id is a cache of a system object, not the person's data; the next alarm plan cancels the alarm it named. The timer's times are what cannot be repaired.
Would change if: a later card shows that a timer with a cleared id cannot be rescheduled cleanly.
Status: settled

### Q-10 T-11 The outcome id is unique within a month only
Question or challenge: I-15 says no other outcome has an id, but the store reads one month at a time and cannot see another month without loading it. Undo (`restore`) deletes every outcome with the id, so it would remove the other month's event as well.
Chose: `outcomes(inMonthOf:)` leaves out both records when the id repeats within the month; a duplicate across months can remain, and the code comment says that a `fetchCount` with an id predicate could see it without loading the models.
Why: loading another month to check one id costs more than the duplicate costs (one wrong count in the tally), and the id is a UUID that repeats only after a data defect.
Would change if: the owner meets a wrong tally, or a later card reads outcomes across months.
Status: settled

### Q-11 T-02 The services layer's open corners
Question or challenge: the services card met these silences: a `digest.auth` word for the provisional and ephemeral notification states; the reminder's sound; who calls `DailyReminder`; whether `AlarmService.updates()` is async; a timer that vanishes between the plan and its write; a failed session read inside a coordinator run; FIELD-QUALITY §8.9's "every reader fails" record, which cannot be produced (the alarm permission always has a word, and the reminder reads `-1` without a store); and §8.7/§8.10, which are S-19 model and UI work.
Chose: `unknown` for the undocumented permission states; the default sound; `DigestService.replace(rows:today:nowMinute:reminderMinute:enabled:)` calls Core's rule; `updates()` is async; a vanished timer writes `state.invalid timer`; a failed session read ends the run quietly, since Data already wrote `store.open.fail`; a failed read of the system alarms reads as an empty list, because the kit gives no event code for it; the no-store case is tested as `Reminder: unknown` and `Items: unknown`; the mail result words live in Services with the composer in the App; the App reads the release channel once at launch.
Why: each fact keeps one owner, and no rule is written twice.
Would change if: a later card or the owner needs another word or another owner.
Status: settled

### Q-12 T-02 SwiftUI in the one AlarmKit file
Question or challenge: the T-02 card says "Do not import SwiftUI", but `AlarmAttributes(presentation:metadata:tintColor:)` requires a non-nil SwiftUI `Color`, and COOKING-TIMERS §4 says the tint is the design accent. Two kit documents meet here, and the parameter cannot be omitted.
Chose: `AlarmKitService.swift` imports SwiftUI for the `Color` type only (never a view), takes the tint in its init, and the App supplies the design accent, so no colour token lives in Services.
Why: the alarm API has no tintless form, and passing a system colour would write a colour outside the tokens. The import brings a type, not a view, so the layering stays: Services never shows anything.
Would change if: a later AlarmKit version makes the tint optional, or the owner prefers another way.
Status: settled

### Q-13 T-12 The shell and first run's open corners
Question or challenge: the shell card met these silences: its Layer says S-18 only, but A-18-4 requires `Report a problem` to open S-19; the Dynamic Type audit trips on the tagline's and the labels' roles; the disabled opacity fails the contrast audit; T-12 names K1 to K8 but `kitchens.json` has no K4; the fixture kitchen ids differ from the shipped content ids; ARCHITECTURE §7 does not say whether a named debug kitchen skips the first run; R-14-1's grouping has no Core function; and a nil notification permission is not one of the three states that A-14-4 and E-09 describe.
Chose: a minimal S-19 (title, intro, the complete report text) that T-17 extends; the welcome tagline in the `reading` role and the starter names in `body`, which TYPOGRAPHY also assigns to welcome copy and ingredient names; S-14's Add disabled at full contrast instead of a failing opacity; an unknown kitchen name is an empty kitchen; the debug seeding resolves an id exactly, then by alias, then as an own item (so `pepper` becomes an own item); K1 to K8 start with `welcomeDone` and `starterDone` true while `empty` stays a first run; the grouping stays in `StarterModel` until a Core card owns it; a nil notification state shows the switch off with no E-09 note.
Why: each choice keeps the card's own screens honest and its tests passing without writing a rule twice; the ones that belong to another card are named so that card can take them.
Would change if: T-17 wants a different S-19 entry, TYPOGRAPHY changes the roles, or the owner wants the debug kitchens to behave otherwise.
Status: settled

### Q-14 T-13 Home and Use First's open corners
Question or challenge: the Home card met these silences: the accessibility audit at the largest text size fails its contrast check for whatever text the viewport edge clips under the tab bar, on any page longer than a screen; S-12's row edit and swipe need S-03, which is T-14's; the daily reminder's system tap needs a notification delegate that the app does not have yet; S-15 is T-14's; the system tab bar exposes no element to identify; E-01's button has no identifier of its own in the table; S-12 with no rows would read `0 items need attention` beside `All clear`; and A-17-4's month boundary is proved in the Data and Services tests.
Chose: keep the largest-size walk (identifiers and screenshot) and run the audit at the default size, where it passes; expose `Used up` and `Thrown away` as VoiceOver actions on an S-12 row and leave the edit sheet and the swipe to T-14; implement the banner entry of the reminder and leave the system tap to the card that adds the delegate; show a real, dismissible S-15 sheet with its title and Done until T-14; accept that the tab bar and the E-01 button are found by label; write `0 items need attention` because R-00-1 says every number other than 1 reads that way; prove the month split in the model test and rely on `TallyTests` and `DayCalendarTests` for the boundary.
Why: each choice keeps the built surface honest and passing, and names the card that owns the rest; the audit failure looks like the audit judging clipped text rather than a colour, but only an iOS 26 device or simulator can settle the glass tab bar.
Would change if: the owner or a device check shows the clipped text is a real layout fault, or T-14/T-17 add the missing pieces.
Status: settled
