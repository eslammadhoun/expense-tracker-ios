#!/bin/bash
# Lint, build, tests and git checks. Any failure exits non-zero.
# Usage: [SCHEME=App] [DESTINATION='platform=iOS Simulator,name=iPhone 17,OS=latest'] scripts/quality-gate.sh [--quick | --without-ui | --only-ui]
#
# --quick builds only what changed and skips the Release build and UI tests. It can miss warnings in files that were not rebuilt,
# so it does not replace the full gate, which GitHub runs on every PR.
#
# --without-ui and --only-ui split the full gate in two, so that GitHub can run both halves at the same time.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
ROOT=$(pwd -P)
OUT=build/quality-gate
DESTINATION=${DESTINATION:-platform=iOS Simulator,name=iPhone 17,OS=latest}

quick=false
part=all
case "${1:-}" in
    --quick) quick=true ;;
    --without-ui) part=without-ui ;;
    --only-ui) part=only-ui ;;
    "") ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
esac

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

# xcodebuild shuts down a simulator that it started itself, and starting one takes minutes. Starting it here
# keeps it running for the next check. It starts while the app builds. GitHub's machines are used only once.
simulator=""
if [ -z "${CI:-}" ] && [[ "$DESTINATION" == *name=* ]]; then
    name=$(echo "$DESTINATION" | sed -nE 's/.*name=([^,]+).*/\1/p')
    os=$(echo "$DESTINATION" | sed -nE 's/.*OS=([^,]+).*/\1/p')
    simulator=$(xcrun simctl list devices available --json | jq -r --arg name "$name" --arg os "${os:-latest}" '
        [.devices | to_entries[]
            | (.key | capture("[.]iOS-(?<v>[0-9]+(-[0-9]+)*)").v | split("-") | map(tonumber)) as $version
            | .value[] | select(.name == $name) | {udid, version: $version}]
        | map(select($os == "latest" or (.version | map(tostring) | join(".")) == $os))
        | sort_by(.version) | last | .udid // empty')
    [ -n "$simulator" ] || fail "no available simulator matches: $DESTINATION"
    xcrun simctl boot "$simulator" 2>/dev/null
fi

build=(clean build-for-testing)
tests=()
if $quick; then
    build=(build-for-testing)
    tests=("-only-testing:${SCHEME}Tests")
fi
[ $part != without-ui ] || tests=("-only-testing:${SCHEME}Tests")
[ $part != only-ui ] || tests=("-only-testing:${SCHEME}UITests")

# Clean, because incremental builds do not repeat warnings for unchanged files.
step "Build ($SCHEME, $DESTINATION)"
xc "${build[@]}" >"$OUT/build.log" 2>&1 || {
    grep -E 'error:' "$OUT/build.log" | sort -u | head -30
    fail "build (see $OUT/build.log)"
}
warnings=$(grep -F "$ROOT/" "$OUT/build.log" | grep -F ' warning: ' | grep -vF "$ROOT/build/" | sort -u)
[ -z "$warnings" ] || { echo "$warnings"; fail "compiler warnings"; }

# The App Store gets the Release configuration, which can fail even when Debug builds.
if ! $quick && [ $part != only-ui ]; then
    step "Build Release"
    xc build -configuration Release ONLY_ACTIVE_ARCH=YES >"$OUT/release.log" 2>&1 || {
        grep -E 'error:' "$OUT/release.log" | sort -u | head -30
        fail "Release build (see $OUT/release.log)"
    }
fi

step "Test"
# -b starts it again if the first attempt failed. Without it, this would wait forever.
[ -z "$simulator" ] || xcrun simctl bootstatus "$simulator" -b >/dev/null || fail "the simulator did not start"
xc test-without-building ${tests[@]+"${tests[@]}"} -test-timeouts-enabled YES -resultBundlePath "$OUT/tests.xcresult" >"$OUT/test.log" 2>&1
test_status=$?
summary=$(xcrun xcresulttool get test-results summary --path "$OUT/tests.xcresult" --compact 2>/dev/null)
echo "$summary" | jq -r '"passed \(.passedTests), failed \(.failedTests), skipped \(.skippedTests)",
    (.testFailures[]? | "  \(.testName): \(.failureText)")' 2>/dev/null
if [ $test_status -ne 0 ] && [ "$(echo "$summary" | jq -r '.totalTestCount // 0')" = 0 ]; then
    echo "No test ran. End of the log:"
    tail -15 "$OUT/test.log"
fi
[ $test_status -eq 0 ] || fail "tests (see $OUT/test.log)"
[ "$(echo "$summary" | jq -r '.passedTests // 0')" -gt 0 ] || fail "no tests were run"

step "Git"
git diff --check && git diff --cached --check || fail "whitespace errors or conflict markers"
git status --short

[ "$fingerprint" = "$(scripts/source-fingerprint.sh)" ] || fail "sources changed while the gate was running"
if $quick; then
    echo "$fingerprint" >build/quick-passed
    echo "QUICK CHECK PASSED. Not run: UI tests, a clean build and the Release build. The full gate runs on GitHub."
    exit 0
fi
if [ $part != all ]; then
    echo "HALF OF THE GATE PASSED ($part)."
    exit 0
fi
echo "$fingerprint" >build/gate-passed
echo "GATE PASSED. Not covered: real device, manual UI check, accessibility, code review."
