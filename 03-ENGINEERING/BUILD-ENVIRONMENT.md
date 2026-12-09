# Build environment

How the app is built, tested, archived and uploaded without the owner's Mac. The owner's computer cannot run the Xcode that this app needs, so every build runs on a GitHub Actions macOS runner. This document fixes the runner, the commands, the workflows, the build values and the release checks. Anything that no source or run has shown is `confirm`: the first CI run of T-00 settles it, and the agent writes the real command in this document in the same commit that makes it work.

## 1. Facts that were read

| Fact | Source | State |
|---|---|---|
| The runner label `macos-26` has Xcode 26.6 as default, Xcode 26.0.1 to 26.5 installed, and simulators for iOS 26.2, 26.4 and 26.5 (none for 26.0 or 26.1) | the runner-images list for `macos-26`, image `20261123`, read on `2026-12-05` (`DOUBT-LOG.md` D-031) | held at the read; the image changes, so T-00 prints the Xcode and simulator lists in every run |
| Xcode 27 is announced as a public preview | the same list | not used |
| The deployment target is iOS 26.1 and the build uses Xcode 26.6; tests run on the iOS 26.5 simulator | the decision that follows from the row above | open until the owner's iPhone and iOS version are known (`05-PLAN/QUESTIONS.md`) |

## 2. The runner

- **Label:** `runs-on: macos-26`. The workflow selects the Xcode explicitly in its first step (`sudo xcode-select -s /Applications/Xcode_26.6.app`: the path of the first run of T-00) and prints `xcodebuild -version`, `xcrun simctl list runtimes` and `swift --version`, so that a failure after an image change is explained by the log.
- **XcodeGen** is installed in the workflow (`brew install xcodegen`; the first run of T-00 installed 2.49.0) and generates `FoodSafe.xcodeproj` from `project.yml`. The project is never committed.
- **A private repository** costs minutes on a macOS runner; a build that is not needed is not run: documents-only commits skip the build (`paths-ignore` for `*.md` and the kit folders that hold no code), and runs of the same branch cancel the earlier one (`concurrency`). `confirm` the minutes of the owner's plan in `OWNER-INPUTS.md`.

## 3. Commands

Each command is run from the repository root. The scheme is `FoodSafe`. A simulator is chosen by UDID, never by name: the first iPhone of the newest available iOS 26.x runtime (iPhone 17 Pro on iOS 26.5 in the first run of T-00).

| Step | Command |
|---|---|
| Generate the project | `xcodegen generate` |
| Banned-API check | `bash tools/check_banned_api.sh` |
| Kit checks | `python3 -I tools/kit_check.py` |
| Core tests on the host | not used: `swift test --filter` still builds every target, and the layers above Core import iOS-only frameworks, so the Core tests run in the simulator scheme like the others (ARCHITECTURE §2) |
| All tests on the simulator | `xcodebuild test -project FoodSafe.xcodeproj -scheme FoodSafe -destination 'platform=iOS Simulator,name=<iPhone name from the list>,OS=26.5' -resultBundlePath build/test.xcresult` |
| Zero warnings | the same run with `SWIFT_TREAT_WARNINGS_AS_ERRORS=YES GCC_TREAT_WARNINGS_AS_ERRORS=YES` |
| Archive | `xcodebuild archive -project FoodSafe.xcodeproj -scheme FoodSafe -configuration Release -destination 'generic/platform=iOS' -archivePath build/FoodSafe.xcarchive` plus the signing arguments of §6 |
| Export and upload | `xcodebuild -exportArchive -archivePath build/FoodSafe.xcarchive -exportOptionsPlist ExportOptions.plist` with `destination` set to `upload` in the plist (`confirm`) |

A test target that the scheme must run (`FoodSafeCoreTests`, `FoodSafeDataTests`, `FoodSafeServicesTests`, `FoodSafeFeaturesTests`, `FoodSafeAppTests`, `FoodSafeUITests`) is listed in the `test` action of the scheme in `project.yml`. The UI tests are a separate job so that a failure there does not hide a failure of the others, and they run on one simulator (`TESTING.md` §6).

## 4. Workflows

| File | When | Jobs |
|---|---|---|
| `.github/workflows/ci.yml` | every push and pull request that touches code | `checks` (Ubuntu: `kit_check.py`, `check_banned_api.sh`, the oracle's `--check`), `build-test` (macOS: generate, build with warnings as errors, all tests but the UI tests, `.xcresult` as an artifact), `ui-tests` (macOS: the UI tests, screenshots of every screen as an artifact) |
| `.github/workflows/release.yml` | manual (`workflow_dispatch`) | `release-check` (§7), archive, symbols, export and upload to App Store Connect, the build number written to the summary |

A job fails loudly and uploads the `.xcresult` bundle. A CI run that is red is fixed before the next task starts (`05-PLAN/tasks/README.md`).

## 5. Build values

The values the owner supplies are in `OWNER-INPUTS.md` by name only; they are never in the repository.

| Name | Kind | Becomes |
|---|---|---|
| `FS_SUPPORT_EMAIL` | repository variable | the Info.plist key `FSSupportEmail`, read by S-19 and the report footer |
| `FS_PRIVACY_URL` | repository variable | the Info.plist key `FSPrivacyURL`, shown on the About page |
| `FS_SUPPORT_URL` | repository variable | the Info.plist key `FSSupportURL`, shown on the About page |
| `APPLE_TEAM_ID` | repository variable | `DEVELOPMENT_TEAM` |
| `BUNDLE_ID` | repository variable | `PRODUCT_BUNDLE_IDENTIFIER` |
| `BUILD_NUMBER_OFFSET` | repository variable | added to `GITHUB_RUN_NUMBER` for `CURRENT_PROJECT_VERSION`, so that a number is never reused after a repository change |
| `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_PRIVATE_KEY` | secrets | the App Store Connect API key used for signing and for the upload |

The marketing version is in `project.yml`. In a debug or CI test build the three `FS_` values may be empty and the app shows its empty-value behaviour (S-13, S-19); in a release build an empty one fails the release check.

## 6. Signing

The default path is automatic signing with the App Store Connect API key: the archive and the export pass `-allowProvisioningUpdates -authenticationKeyPath <file> -authenticationKeyID <id> -authenticationKeyIssuerID <issuer>`, the key file is written from the secret `ASC_PRIVATE_KEY` to a temporary path and deleted at the end of the job (`confirm`: that the runner can create the distribution certificate and profile this way; this is the least proven step of the kit). If it cannot, the fallback is manual signing from a certificate and a profile held as secrets (`DIST_CERT_P12_BASE64`, `DIST_CERT_PASSWORD`, `DIST_PROFILE_BASE64`), imported into a temporary keychain that the job deletes. The agent tries the default first, writes the result in this section and in `05-PLAN/QUESTIONS.md`, and stops for the owner only when a missing account permission blocks both.

No signing file, key or profile is ever committed (`.gitignore` lists the extensions).

## 7. Release check

`tools/release_check.sh` runs before every archive and fails with the name of the first problem:

1. `FSSupportEmail`, `FSPrivacyURL` and `FSSupportURL` are present and not empty in the built Info.plist.
2. `NSAlarmKitUsageDescription` is present and not empty, and no other `UsageDescription` key is present (TESTING §5).
3. `PrivacyInfo.xcprivacy` is in the bundle and its data matches `04-APP-STORE/` (the agent writes both in T-21; the required-reason API categories that the code uses are listed there).
4. The project declares no entitlements file and no iCloud capability (DATA-MODEL §11).
5. The debug launch argument and `FoodSafeFakes` are absent from the Release binary (ARCHITECTURE §7).
6. The marketing version and the build number are set and the build number is higher than the last uploaded one.
7. `python3 -I tools/kit_check.py` ends with `kit_check: OK`.

## 8. Symbols and crash data

The archive is built with debug symbols (`DEBUG_INFORMATION_FORMAT = dwarf-with-dsym`) and uploaded with symbols, so that Apple symbolicates the crash reports of channels B, C and D (`03-ENGINEERING/FIELD-QUALITY.md` §2). The `.dSYM` files are also kept as a workflow artifact of the release run, so that an address from a mailed device log can be resolved later by a job that runs the tool shipped with Xcode. They are never committed and never public. `confirm` that the upload step accepts the symbols without extra arguments.

## 9. To confirm

Settled by the first run of `ci.yml` in T-00: the Xcode path `/Applications/Xcode_26.6.app` (Xcode 26.6, Build 17F113), the scheme `FoodSafe`, the simulator iPhone 17 Pro on iOS 26.5, `brew install xcodegen` (2.49.0), `swift test` of Core on the host, and `type: folder` for a resource folder (the app bundle test finds `content.json`, `art/` and `fonts/`).

| What | How |
|---|---|
| Automatic signing through the API key on a runner | the first release run |
| Upload through `exportArchive` with `destination: upload` | the first release run |
| What the free runner minutes allow | `OWNER-INPUTS.md` |
