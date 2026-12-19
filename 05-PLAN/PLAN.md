# Plan

The order in which the cards are built, what can run beside what, who does what, and the status of each card. The agent keeps the status table current: it changes a row in the same commit that finishes the card.

## 1. The order

```text
T-00 skeleton and CI
 ├─ T-09 core foundation ── T-10 substitution and cooking ── T-10b timers and alarm plan ── T-10c report and log
 │                                   │                                   │
 │                                   └──────────── T-11 data ────────────┘
 │                                                   │
 ├─ T-01 design system ──────────────────────────────┤
 │                                                   └─ T-02 services
 │                                                        │
 └───────────────────────────────── T-12 shell, launch, first run
                                      ├─ T-13 home ─┐
                                      ├─ T-14 inventory and add ─┤
                                      │                          └─ T-15 recipes ── T-16 cooking
                                      └─ T-17 settings and reports
T-01 ── T-18 art production (beside everything after T-01)
T-13..T-17 ── T-19 motion and delight ── T-20 accessibility, performance, journeys
T-17 ── T-21 store pack and owner guides
T-20 + T-21 ── T-22 release ── T-23 review and field drill
```

The numbers between T-02 and T-09 are not used.

**Why this order.** The rules and the data come first because every screen is a model over them, and they are the part that must be exactly right and can be proved without a screen. The design system comes before any screen so that no screen invents its own look. Screens come in the order of the person's first hour: first run, Home, adding food, recipes, cooking. Motion and delight come after the screens exist, because a movement is judged on a real screen. Art runs on its own track because it is slow and independent.

## 2. What may run in parallel

Cards that do not touch the same folders may run at once: T-01 beside T-09 to T-11; T-18 beside everything after T-01; T-13, T-14 and T-17 after T-12. A card never starts before its `Needs` are done and green. The agent decides how to split and schedule the work with whatever coordination its tools offer; the kit assumes none.

## 3. What the owner does

| When | What | Where |
|---|---|---|
| Before T-22 | creates the accounts, the key, the variables and secrets by name | `OWNER-INPUTS.md`, then `OWNER-SETUP-GUIDE.md` once T-21 has written it |
| Any time | tells the agent the iPhone model and iOS version | `05-PLAN/QUESTIONS.md` |
| After T-12, T-15 and T-16 | looks at the CI screenshots and says what feels wrong | the workflow artifacts |
| After T-18 | looks at the new pictures and the app icon | the workflow artifacts |
| After T-22 | installs the TestFlight build on the phone and runs the checks that only a phone can make | `03-ENGINEERING/TESTING.md` §8 |
| After that | sends a problem report from S-19 when something goes wrong and asks the agent to run the field loop | `OWNER-FIELD-GUIDE.md` |

## 4. Status

Values: `not started`, `in progress`, `done`, `done-with-gaps` (say which in the evidence). Evidence is the CI run or the file that shows it.

| Card | What | Status | Evidence |
|---|---|---|---|
| T-00 | skeleton and CI | done | CI run 48395751980 on `fork/t00-skeleton` (PR #1): `checks`, `build-test` and `ui-tests` green; `swift test` of Core on the host; `check_banned_api_selftest` OK; `release_check.sh` fails on the first empty variable |
| T-09 | core foundation | done | CI run 48409231887 on `fork/t09-core`: `checks` and `build-test` green (36 Core tests, every T-09 vector); the UI job timed out on the simulator launch and is fixed by booting it first |
| T-10 | core substitution and cooking | done | CI run 48424794109 on `main`: `checks`, `build-test` and `ui-tests` green; every B-08, B-09, B-10, B-16, B-21 and B-23 vector passes |
| T-10b | core timers and alarm plan | done | CI run 48424794109 on `main`: every B-22 vector, all 27 alarm-plan cases, passes |
| T-10c | core report and log | done | CI run 48424794109 on `main`: every B-25 and B-26 vector passes |
| T-11 | data layer | done | CI run 48476166077 on `main`: all three jobs green; 76 Data tests; the simulator crash fixed (D-115); the two review rounds' findings fixed |
| T-01 | design system | done | CI run 48467563070 on `main`: `checks`, `build-test` and `ui-tests` green; the gallery screenshot is in the `ui-results` artifact |
| T-02 | services | done | CI run 49171901587 on `main`: all three jobs green, the AlarmKit service compiled; 52 Services tests; two reviews fixed |
| T-12 | shell, launch, first run | done | CI run 49929034762 on `main`: all three jobs green; 244 unit tests and the 2 UI walks, audited |
| T-13 | home, this month, use first | done | CI run 50417795059 on `main`: all three jobs green; 273 unit tests and three UI walks |
| T-14 | inventory, item sheet, add picker | not started | |
| T-15 | recipes, recipe, servings, swaps | not started | |
| T-16 | cooking and cook complete | not started | |
| T-17 | settings, about, problem report | not started | |
| T-18 | art production | not started | |
| T-19 | motion, haptics, delight | not started | |
| T-20 | accessibility, performance, journeys | not started | |
| T-21 | store pack and owner guides | not started | |
| T-22 | release pipeline | not started | |
| T-23 | review and field drill | not started | |

## 5. Definition of the finished app

The list of `00-READ-FIRST/MISSION.md` §What done means, and: every card above is `done`; the acceptance coverage check reports no uncovered acceptance; the owner's phone checks of TESTING §8 have been run; a TestFlight build is installed on the owner's phone.
