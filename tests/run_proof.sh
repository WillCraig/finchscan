#!/usr/bin/env bash
# Proof gate: runs a built finchscan binary against every fixture tree and
# checks exit codes, verdicts, and that no fixture secret ever appears.
# Usage: bash tests/run_proof.sh /path/to/finchscan
set -euo pipefail
cd "$(dirname "$0")/.."
BIN="${1:-}"
if [ -z "$BIN" ] || [ ! -x "$BIN" ]; then
  echo "usage: bash tests/run_proof.sh /path/to/finchscan" >&2
  exit 2
fi

pass=0
fail=0

expect_rc() {
  local layout="$1" scenario="$2" want="$3"
  local root="tests/fixtures/$layout/$scenario"
  local out="/tmp/finchscan-proof-$layout-$scenario.txt"
  local rc=0
  set +e
  "$BIN" --root "$root" > "$out" 2>&1
  rc=$?
  set -e
  if [ "$rc" != "$want" ]; then
    echo "FAIL $layout/$scenario: exit $rc, wanted $want"
    fail=$((fail + 1))
    return
  fi
  if grep -q "FIXTURE_SECRET\|FIXTURE_SECRET_CHAT_TITLE\|s-cdn.anthropic.com/images" "$out"; then
    echo "FAIL $layout/$scenario: sensitive fixture value leaked into output"
    fail=$((fail + 1))
    return
  fi
  # JSON validity + exit code agreement (when python3 exists)
  local jout="/tmp/finchscan-proof-$layout-$scenario.json"
  set +e
  "$BIN" --json --root "$root" > "$jout" 2>&1
  rc=$?
  set -e
  if [ "$rc" != "$want" ]; then
    echo "FAIL $layout/$scenario (--json): exit $rc, wanted $want"
    fail=$((fail + 1))
    return
  fi
  if grep -q "FIXTURE_SECRET\|FIXTURE_SECRET_CHAT_TITLE\|s-cdn.anthropic.com/images" "$jout"; then
    echo "FAIL $layout/$scenario (--json): sensitive fixture value leaked"
    fail=$((fail + 1))
    return
  fi
  if command -v python3 >/dev/null 2>&1; then
    if ! python3 - "$jout" "$want" <<'PY'
import json, sys
doc = json.load(open(sys.argv[1]))
assert doc["exit_code"] == int(sys.argv[2]), (doc["exit_code"], sys.argv[2])
assert doc["tool"] == "finchscan"
assert len(doc["checks"]) == 8
assert "log_coverage" in doc and "installed_version" in doc
PY
    then
      echo "FAIL $layout/$scenario: invalid JSON or exit_code mismatch"
      fail=$((fail + 1))
      return
    fi
  fi
  echo "ok   $layout/$scenario (exit $rc)"
  pass=$((pass + 1))
}

for layout in macos windows linux; do
  expect_rc "$layout" clean 1
  expect_rc "$layout" started 0
  expect_rc "$layout" ran 0
  expect_rc "$layout" asars 0
  expect_rc "$layout" manifest 0
  expect_rc "$layout" nologs 2
done

# Scenario-specific verdict assertions
check_contains() {
  local file="$1" needle="$2" label="$3"
  if grep -q -- "$needle" "$file"; then
    echo "ok   $label"
    pass=$((pass + 1))
  else
    echo "FAIL $label: missing '$needle' in $file"
    fail=$((fail + 1))
  fi
}
for layout in macos windows linux; do
  check_contains "/tmp/finchscan-proof-$layout-started.txt" "STARTED" "$layout started verdict"
  check_contains "/tmp/finchscan-proof-$layout-started.txt" "AFFECTED" "$layout started affected version"
  check_contains "/tmp/finchscan-proof-$layout-ran.txt" "RAN" "$layout ran verdict"
  check_contains "/tmp/finchscan-proof-$layout-ran.txt" "worker forked" "$layout ran log"
  check_contains "/tmp/finchscan-proof-$layout-asars.txt" "PREPARED A REPORT" "$layout asars glistening"
  check_contains "/tmp/finchscan-proof-$layout-asars.txt" "SendBrowserReport=true" "$layout asars ion strings"
  check_contains "/tmp/finchscan-proof-$layout-asars.txt" "CLEAN" "$layout asars clean version"
  check_contains "/tmp/finchscan-proof-$layout-manifest.txt" "com.anthropic.claude_browser_extension.json" "$layout manifest"
  check_contains "/tmp/finchscan-proof-$layout-nologs.txt" "INCONCLUSIVE" "$layout nologs inconclusive"
done

echo "proof gate: passed=$pass failed=$fail"
[ "$fail" = 0 ]
