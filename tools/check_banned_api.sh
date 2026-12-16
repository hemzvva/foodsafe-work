#!/usr/bin/env bash
# Checks the banned API of 03-ENGINEERING/CODING-STANDARDS.md §2.
#
# usage: bash tools/check_banned_api.sh [root]
#
# Prints one line per hit, `X-nn path:line: text`, and exits 1 when there is a
# hit. A test file is out of scope of X-06 and X-15 only. The scopes are the
# path globs of the table; `.build`, `build`, `DerivedData` and `.git` are
# never searched. One grep runs for each rule over the whole file list, so the
# number of processes stays small.
set -uo pipefail

root="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
found=0

files=()
while IFS= read -r -d '' file; do
    files+=("$file")
done < <(find "$root" -type f -name '*.swift' \
    -not -path '*/.build/*' -not -path '*/build/*' \
    -not -path '*/DerivedData/*' -not -path '*/.git/*' -print0)

is_test_file() {
    case "$1" in
        */Tests/*|*/AppTests/*|*/UITests/*) return 0 ;;
        *) return 1 ;;
    esac
}

# in_scope <file path relative to root> <scope>
in_scope() {
    local rel="$1" scope="$2"
    case "$scope" in
        all) return 0 ;;
        core) [[ "$rel" == Packages/FoodSafeKit/Sources/FoodSafeCore/* ]] ;;
        data) [[ "$rel" == Packages/FoodSafeKit/Sources/FoodSafeData/* ]] ;;
        features) [[ "$rel" == Packages/FoodSafeKit/Sources/FoodSafeFeatures/* ]] ;;
        sources) [[ "$rel" == Packages/FoodSafeKit/Sources/* || "$rel" == App/Sources/* ]] ;;
        *) return 1 ;;
    esac
}

# check <id> <extended regex> <scope> [exception path suffix]
check() {
    local id="$1" pattern="$2" scope="$3" exception="${4:-}"
    local hit path rel
    if [[ "${#files[@]}" -eq 0 ]]; then
        return
    fi
    while IFS= read -r hit; do
        [[ -n "$hit" ]] || continue
        path="${hit%%:*}"
        rel="${path#"$root"/}"
        in_scope "$rel" "$scope" || continue
        if [[ "$id" == "X-06" || "$id" == "X-15" ]] && is_test_file "$rel"; then
            continue
        fi
        if [[ -n "$exception" && "$rel" == *"$exception" ]]; then
            continue
        fi
        printf '%s %s\n' "$id" "$hit"
        found=1
    done < <(grep -nHE -- "$pattern" "${files[@]}" 2>/dev/null)
}

# The words `Date()`, `try!` and `as!` need a boundary before them so that
# `updateDate()` or `tryAgain` do not match; POSIX classes keep it portable.
check X-01   'DispatchQueue\.main\.async'                          all
check X-02   'Task\.detached'                                      all
check X-03   '(^|[^[:alnum:]_])Date\(\)'                           core
check X-03   '(^|[^[:alnum:]_])Date\(\)'                           data
check X-03   '(^|[^[:alnum:]_])Date\(\)'                           features
check X-04   'Calendar\.current|TimeZone\.current|Locale\.current' core
check X-04   'Calendar\.current|TimeZone\.current|Locale\.current' data
check X-04   'Calendar\.current|TimeZone\.current|Locale\.current' features
check X-05   'UUID\(\)'                                           core
check X-06   '(^|[^[:alnum:]_])try!|(^|[^[:alnum:]_])as!|fatalError\(|precondition\(|assert\(' sources
check X-07   'URLSession|NWConnection|CFNetwork'                   all
check X-08   'UserDefaults|@AppStorage|@SceneStorage'              all
check X-09   'Decimal\(string:'                                    core DecimalSupport.swift
check X-10   'String\(format:|NumberFormatter|\.formatted\('        core
check X-10   'String\(format:|NumberFormatter|\.formatted\('        features
check X-11   'import (Alamofire|Firebase|Sentry|Crashlytics|Mixpanel|Amplitude)' all
check X-12   '@unchecked Sendable'                                 all MetricKitDiagnosticsSource.swift
check X-13   'nonisolated\(unsafe\)|@preconcurrency'                all
check X-14   '\.localizedCompare|\.localizedStandardCompare'       core
check X-15   'print\(|NSLog|os_log|Logger\('                        sources
# X-16 (T-01): a view or component names no literal colour, size or font.
check X-16   'Color\((red|white|hue|\.sRGB)|Color\.(clear|black|white|red|blue|green|yellow|orange|pink|purple|gray|primary|secondary)|#colorLiteral|UIColor\(|NSColor\(' features Palette.swift
check X-16   'Font\.custom\('                                      features FSTextRole.swift
check X-16   '\.font\(\.system\(|Image\(systemName:'                features
check X-16   '"(PatrickHand-Regular|CaveatBrush-Regular|Kalam-Light|Kalam-Regular|Kalam-Bold)"' features FSFace.swift
check X-16   '\.padding\([1-9]|\.frame\([^)]*(width|height|minWidth|minHeight|maxWidth|maxHeight|idealWidth|idealHeight): *[1-9]|\.cornerRadius\([1-9]|\.offset\([^)]*: *[1-9]|spacing: *[1-9]|minimum: *[1-9]|lineWidth: *[1-9]' features

exit "$found"
