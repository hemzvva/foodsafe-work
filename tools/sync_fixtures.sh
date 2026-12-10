#!/usr/bin/env bash
# Copies the kit fixtures into the test targets that read them.
#
# SwiftPM resources must live inside the target folder (ARCHITECTURE §2), so
# each test target holds byte copies of 03-ENGINEERING/fixtures. This script is
# the only way they are written; CI proves each copy still matches the kit with
# `python3 -I tools/rules_reference.py --check <the copy folder>`.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source_dir="$root/03-ENGINEERING/fixtures"
target_dirs=(
    "$root/Packages/FoodSafeKit/Tests/FoodSafeCoreTests/Fixtures"
    "$root/Packages/FoodSafeKit/Tests/FoodSafeDataTests/Fixtures"
)

for target_dir in "${target_dirs[@]}"; do
    mkdir -p "$target_dir"
    # A fixture removed from the kit must not linger in the copy.
    rm -f "$target_dir"/*.json
    cp "$source_dir"/*.json "$target_dir"/
    echo "sync_fixtures: copied $(ls "$source_dir"/*.json | wc -l | tr -d ' ') files to ${target_dir#"$root"/}"
done
