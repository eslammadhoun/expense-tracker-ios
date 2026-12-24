#!/bin/bash
# PostToolUse: lint the Swift file that was just edited and send any findings back to Claude.
file=$(jq -r '.tool_input.file_path // empty')
[[ "$file" == "$CLAUDE_PROJECT_DIR"/*.swift && -f "$file" ]] || exit 0
findings=$(xcrun swift-format lint --strict --configuration "$CLAUDE_PROJECT_DIR/.swift-format" "$file" 2>&1) && exit 0
echo "$findings" >&2
exit 2
