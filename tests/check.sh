#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
touch build/.gdignore
log=$(mktemp)
trap 'rm -f "$log"' EXIT
run_check() {
  godot --headless "$@" 2>&1 | tee "$log"
  if grep -Eq 'SCRIPT ERROR:|^ERROR:|Parse Error:|^FAIL' "$log"; then
    echo "Godot reported errors" >&2
    exit 1
  fi
}
run_check --import
for source in src/*.gd tests/*.gd; do
  run_check -s "$source" --check-only
done
run_check --quit-after 5
run_check -s tests/logic.gd
run_check -s tests/art.gd
run_check -s tests/hud.gd
run_check -s tests/tablet.gd
run_check -s tests/smoke.gd
run_check -s tests/economy.gd
run_check -s tests/checkout.gd
run_check -s tests/upgrades.gd
run_check -s tests/tutorial.gd
run_check -s tests/stock.gd
run_check -s tests/care.gd
run_check -s tests/strategy.gd
run_check -s tests/district.gd
run_check -s tests/neighborhood.gd
run_check -s tests/enterprise.gd
run_check -s tests/own_store.gd
run_check -s tests/market.gd
run_check -s tests/cartons.gd
run_check -s tests/touch.gd
