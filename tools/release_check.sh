#!/usr/bin/env bash
# The seven release checks of 03-ENGINEERING/BUILD-ENVIRONMENT.md §7.
#
# usage: APP_PATH=<built FoodSafe.app> [FS_SUPPORT_EMAIL=... FS_PRIVACY_URL=...
#        FS_SUPPORT_URL=... LAST_UPLOADED_BUILD=<n>] bash tools/release_check.sh
#
# The values are the repository variables of BUILD-ENVIRONMENT §5, never a
# literal in this repository. The script prints the name of the first problem
# and exits 1; it prints `release_check: OK` when all seven checks pass.
set -uo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
app_path="${APP_PATH:-}"
plist="$app_path/Info.plist"
binary="$app_path/FoodSafe"

fail() {
    echo "release_check: $*"
    exit 1
}

# 1. The three FS_ values are present and not empty in the built Info.plist.
check_value() { # <Info.plist key> <variable name>
    local key="$1" variable="$2" want got
    want="${!variable:-}"
    [[ -n "$want" ]] || fail "1 $variable is empty"
    [[ -n "$app_path" && -f "$plist" ]] || fail "1 the built Info.plist is missing (set APP_PATH)"
    got="$(/usr/libexec/PlistBuddy -c "Print :$key" "$plist" 2>/dev/null)" \
        || fail "1 $key is missing from the built Info.plist"
    [[ -n "$got" ]] || fail "1 $key is empty in the built Info.plist"
    [[ "$got" == "$want" ]] || fail "1 $key does not hold $variable"
}
check_value FSSupportEmail FS_SUPPORT_EMAIL
check_value FSPrivacyURL FS_PRIVACY_URL
check_value FSSupportURL FS_SUPPORT_URL

# 2. The alarm key is present and not empty, and it is the only usage description.
alarm_key="NSAlarmKitUsageDescription"
alarm_text="$(/usr/libexec/PlistBuddy -c "Print :$alarm_key" "$plist" 2>/dev/null)" \
    || fail "2 $alarm_key is missing from the built Info.plist"
[[ -n "$alarm_text" ]] || fail "2 $alarm_key is empty in the built Info.plist"
usage_keys="$(plutil -p "$plist" | grep -o '"[^"]*UsageDescription"' | tr -d '"' | sort -u)"
[[ "$usage_keys" == "$alarm_key" ]] \
    || fail "2 the usage descriptions are not exactly $alarm_key: $(echo "$usage_keys" | tr '\n' ' ')"

# 3. The privacy manifest is in the bundle and matches its source in 04-APP-STORE.
manifest="$app_path/PrivacyInfo.xcprivacy"
manifest_source="$root/04-APP-STORE/PrivacyInfo.xcprivacy"
[[ -f "$manifest" ]] || fail "3 PrivacyInfo.xcprivacy is not in the app bundle"
[[ -f "$manifest_source" ]] || fail "3 04-APP-STORE/PrivacyInfo.xcprivacy is missing"
cmp -s "$manifest" "$manifest_source" || fail "3 the bundled privacy manifest differs from 04-APP-STORE"

# 4. No entitlements file and no iCloud capability.
entitlements="$(find "$root" -name '*.entitlements' -not -path '*/.git/*' -not -path '*/build/*' -not -path '*/.build/*' | head -1)"
[[ -z "$entitlements" ]] || fail "4 an entitlements file exists: ${entitlements#"$root"/}"
if grep -qiE 'entitlements|icloud' "$root/project.yml"; then
    fail "4 project.yml declares an entitlements file or iCloud"
fi

# 5. The debug launch argument and the fakes are absent from the Release binary.
[[ -f "$binary" ]] || fail "5 the app binary is missing (set APP_PATH to the Release app)"
if grep -aq -- '-FoodSafeUITest' "$binary"; then
    fail "5 the debug launch argument is in the Release binary"
fi
if grep -aq -- 'FoodSafeFakes' "$binary"; then
    fail "5 FoodSafeFakes is in the Release binary"
fi

# 6. The version numbers are set, and the build number is higher than the last
#    uploaded one when the release job knows it. The upload history lives in App
#    Store Connect, so the workflow passes LAST_UPLOADED_BUILD from the
#    repository variable of the same name; without it only the presence of the
#    numbers is checked, and App Store Connect itself refuses a reused number.
version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$plist" 2>/dev/null)"
build="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$plist" 2>/dev/null)"
[[ -n "$version" ]] || fail "6 the marketing version is not set"
[[ "$build" =~ ^[0-9]+$ ]] || fail "6 the build number is not an integer: '$build'"
[[ "$build" -gt 0 ]] || fail "6 the build number is not positive"
if [[ -n "${LAST_UPLOADED_BUILD:-}" ]]; then
    [[ "$build" -gt "$LAST_UPLOADED_BUILD" ]] || fail "6 build $build is not higher than the last uploaded $LAST_UPLOADED_BUILD"
fi

# 7. The kit checks pass.
last_line="$(cd "$root" && python3 -I tools/kit_check.py 2>&1 | tail -1)"
[[ "$last_line" == "kit_check: OK" ]] || fail "7 kit_check did not end with OK: $last_line"

echo "release_check: OK ($version build $build)"
