#!/usr/bin/env bash
# Proves that tools/check_banned_api.sh finds every pattern of
# 03-ENGINEERING/CODING-STANDARDS.md §2, exempts a test file from X-06 and X-15
# only, exempts MetricKitDiagnosticsSource.swift from X-12, never reads
# `.build`, and accepts a clean file.
#
# usage: bash tools/check_banned_api_selftest.sh
set -euo pipefail

checker="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/check_banned_api.sh"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

dirty="$tmp/dirty"
app="$dirty/App/Sources"
core="$dirty/Packages/FoodSafeKit/Sources/FoodSafeCore"
features="$dirty/Packages/FoodSafeKit/Sources/FoodSafeFeatures"
services="$dirty/Packages/FoodSafeKit/Sources/FoodSafeServices/Diagnostics"
tests="$dirty/Packages/FoodSafeKit/Tests/FoodSafeCoreTests"
build="$dirty/Packages/FoodSafeKit/.build"
mkdir -p "$app" "$core" "$features" "$services" "$tests" "$build"

# Patterns that apply to every Swift file.
cat > "$app/EveryScope.swift" <<'SWIFT'
let a = DispatchQueue.main.async { }
Task.detached { }
let b = URLSession.shared
let c = NWConnection(host: "x", port: 1, using: .tcp)
UserDefaults.standard
@AppStorage("x") var x = 1
@SceneStorage("y") var y = 1
import Firebase
@unchecked Sendable
nonisolated(unsafe) var z = 1
@preconcurrency import Foundation
SWIFT

# Patterns of the Core, Data and Features scopes.
cat > "$core/CoreScope.swift" <<'SWIFT'
let d = Date()
let e = Calendar.current
let f = TimeZone.current
let g = Locale.current
let h = UUID()
let i = Decimal(string: "1")
let j = String(format: "%d", 1)
let k = NumberFormatter()
let l = 1.5.formatted()
let m = a.localizedCompare(b)
let n = a.localizedStandardCompare(b)
try! something()
let o = p as! Int
fatalError("x")
precondition(true)
assert(true)
print("x")
NSLog("x")
os_log("x")
let q = Logger()
SWIFT

# The Features scope holds Date, Calendar, Locale and the text builders.
cat > "$features/FeaturesScope.swift" <<'SWIFT'
let a = Date()
let b = Calendar.current
let c = Locale.current
let d = String(format: "%d", 1)
let e = 1.5.formatted()
print("x")
SWIFT

# The X-16 patterns (T-01): literal colours, fonts and sizes in a view.
cat > "$features/Literals.swift" <<'SWIFT'
import SwiftUI
let a = Color(red: 1, green: 0, blue: 0)
let b = Font.custom("Kalam-Bold", size: 18)
let c = Text("x").padding(12)
let d = Image(systemName: "plus")
SWIFT

# A test file: X-06 and X-15 are out of scope, the others are not.
cat > "$tests/CoreTests.swift" <<'SWIFT'
func test() throws {
    try! something()
    print("debug")
    DispatchQueue.main.async { }
}
SWIFT

# The one X-12 exception.
cat > "$services/MetricKitDiagnosticsSource.swift" <<'SWIFT'
final class MetricKitDiagnosticsSource: NSObject, @unchecked Sendable { }
SWIFT

# The one X-09 exception.
cat > "$core/DecimalSupport.swift" <<'SWIFT'
let parsed = Decimal(string: "1")
SWIFT

# A file in `.build` is never read.
cat > "$build/Generated.swift" <<'SWIFT'
DispatchQueue.main.async { }
SWIFT

out="$("$checker" "$dirty" 2>&1 || true)"
status=0

for id in X-01 X-02 X-03 X-04 X-05 X-06 X-07 X-08 X-09 X-10 X-11 X-12 X-13 X-14 X-15 X-16; do
    if ! grep -q "^$id " <<< "$out"; then
        echo "selftest: $id was not found"
        status=1
    fi
done

if grep -E '^X-(06|15) .*Tests/' <<< "$out"; then
    echo "selftest: X-06 or X-15 was reported in a test file"
    status=1
fi

if grep -E '^X-12 .*MetricKitDiagnosticsSource\.swift' <<< "$out"; then
    echo "selftest: X-12 was reported for its one exception"
    status=1
fi

if grep -E '^X-09 .*DecimalSupport\.swift' <<< "$out"; then
    echo "selftest: X-09 was reported for its one exception"
    status=1
fi

if grep -q 'Generated\.swift' <<< "$out"; then
    echo "selftest: a file in .build was read"
    status=1
fi

# A clean tree passes.
mkdir -p "$tmp/clean/App/Sources"
cat > "$tmp/clean/App/Sources/View.swift" <<'SWIFT'
import SwiftUI

struct GreetingView: View {
    var body: some View {
        Text("Hello")
    }
}
SWIFT
if ! "$checker" "$tmp/clean"; then
    echo "selftest: a clean file was reported"
    status=1
fi

if [[ "$status" -eq 0 ]]; then
    echo "check_banned_api_selftest: OK"
fi
exit "$status"
