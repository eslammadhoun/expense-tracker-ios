#!/bin/bash
# Stop: if the sources changed since the quality gate last passed, remind Claude once per source state.
[ "$(jq -r '.stop_hook_active // false')" = true ] && exit 0
cd "$CLAUDE_PROJECT_DIR" || exit 0
now=$(scripts/source-fingerprint.sh)
[ -n "$now" ] || exit 0
[ "$now" = "$(cat build/gate-passed 2>/dev/null)" ] && exit 0
[ "$now" = "$(cat build/gate-reminded 2>/dev/null)" ] && exit 0
mkdir -p build && echo "$now" >build/gate-reminded
echo "Sources changed since the quality gate last passed. Run scripts/quality-gate.sh, or tell the user plainly that it has not passed and why." >&2
exit 2
