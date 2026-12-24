#!/bin/bash
# Lint, clean build, tests and git checks. Any failure exits non-zero.
# Usage: [SCHEME=App] [DESTINATION='platform=iOS Simulator,name=iPhone 17'] scripts/quality-gate.sh
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
ROOT=$(pwd -P)
OUT=build/quality-gate
DESTINATION=${DESTINATION:-platform=iOS Simulator,name=iPhone 17,OS=latest}

fail() { echo "GATE FAILED: $*" >&2; exit 1; }
step() { echo "==> $*"; }

rm -rf "$OUT" && mkdir -p "$OUT"
fingerprint=$(scripts/source-fingerprint.sh)

container=$(find . -maxdepth 2 -name '*.xcworkspace' -not -path '*.xcodeproj/*' -not -path './build/*' | head -1)
flag=-workspace
if [ -z "$container" ]; then
    container=$(find . -maxdepth 2 -name '*.xcodeproj' -not -path './build/*' | head -1)
    flag=-project
fi
[ -n "$container" ] || fail "no Xcode project or workspace found"

if [ -z "${SCHEME:-}" ]; then
    schemes=$(xcodebuild -list -json "$flag" "$container" 2>/dev/null | jq -r '(.workspace // .project).schemes[]?')
    [ "$(printf '%s\n' "$schemes" | grep -c .)" -eq 1 ] || fail "set SCHEME to one of: $(echo $schemes)"
    SCHEME=$schemes
fi

step "Lint"
git ls-files -z -co --exclude-standard -- '*.swift' | while IFS= read -r -d '' f; do
    [ -f "$f" ] && printf '%s\0' "$f"
done | xargs -0 xcrun swift-format lint --strict || fail "lint"

xc() {
    xcodebuild "$@" "$flag" "$container" -scheme "$SCHEME" -destination "$DESTINATION" -derivedDataPath build/DerivedData
}

# Clean, because incremental builds do not repeat warnings for unchanged files.
step "Build ($SCHEME, $DESTINATION)"
xc clean build-for-testing >"$OUT/build.log" 2>&1 || {
    grep -E 'error:' "$OUT/build.log" | sort -u | head -30
    fail "build (see $OUT/build.log)"
}
warnings=$(grep -F "$ROOT/" "$OUT/build.log" | grep -F ' warning: ' | grep -vF "$ROOT/build/" | sort -u)
[ -z "$warnings" ] || { echo "$warnings"; fail "compiler warnings"; }

step "Test"
xc test-without-building -test-timeouts-enabled YES -resultBundlePath "$OUT/tests.xcresult" >"$OUT/test.log" 2>&1
test_status=$?
summary=$(xcrun xcresulttool get test-results summary --path "$OUT/tests.xcresult" --compact 2>/dev/null)
echo "$summary" | jq -r '"passed \(.passedTests), failed \(.failedTests), skipped \(.skippedTests)",
    (.testFailures[]? | "  \(.testName): \(.failureText)")' 2>/dev/null
[ $test_status -eq 0 ] || fail "tests (see $OUT/test.log)"
[ "$(echo "$summary" | jq -r '.passedTests // 0')" -gt 0 ] || fail "no tests were run"

step "Git"
git diff --check && git diff --cached --check || fail "whitespace errors or conflict markers"
git status --short

[ "$fingerprint" = "$(scripts/source-fingerprint.sh)" ] || fail "sources changed while the gate was running"
echo "$fingerprint" >build/gate-passed
echo "GATE PASSED. Not covered: real device, manual UI check, accessibility, code review."
