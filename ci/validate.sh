#!/usr/bin/env bash
# Usage: ci/validate.sh <godot-binary>   Fails on import, script or gameplay errors.
set -euo pipefail
GODOT="${1:?path to the Godot 4.8 binary}"
BAD='SCRIPT ERROR|Parse Error|Failed to load script|Failed loading resource'

die() { echo "::error::$1"; exit 1; }

for f in project.godot export_presets.cfg scenes/main/boot.tscn; do
  [ -s "$f" ] || die "Missing required file: $f"
done
grep -q 'name="Android"' export_presets.cfg || die "Android export preset missing"
grep -q 'name="Windows Desktop"' export_presets.cfg || die "Windows export preset missing"

run() { # run <log> <args...>
  local log="$1"; shift
  local code=0
  timeout 600 "$GODOT" --headless --path . "$@" >"$log" 2>&1 || code=$?
  cat "$log"
  [ "$code" -eq 0 ] || die "Godot exited with code $code ($log)"
  if grep -E "$BAD" "$log"; then die "Errors found in $log"; fi
}

mkdir -p builds/logs
touch builds/.gdignore
# The first import of a clean checkout builds the cache; the second must be clean.
timeout 600 "$GODOT" --headless --path . --import >builds/logs/first-import.log 2>&1 || true
run builds/logs/import.log --import
run builds/logs/smoke.log --fixed-fps 60 res://tests/smoke_test.tscn
grep -q SMOKE_TEST_PASSED builds/logs/smoke.log || die "Smoke test did not pass"
run builds/logs/launch.log --fixed-fps 60 --quit-after 600
echo "Validation passed."
