#!/bin/bash
# Prints a hash of all Swift sources and project files, or nothing if there are no Swift sources.
cd "$(dirname "$0")/.." || exit 1
export LC_ALL=C # Sort the same way whatever the language settings, or unchanged sources get a new hash.
[ -n "$(git ls-files -co --exclude-standard -- '*.swift' | head -1)" ] || exit 0
git ls-files -z -co --exclude-standard -- '*.swift' '*.pbxproj' '*.xcconfig' '*.plist' '*.entitlements' |
    sort -zu | xargs -0 shasum 2>/dev/null | shasum | cut -d' ' -f1
