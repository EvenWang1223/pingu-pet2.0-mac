#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
shasum -a 256 -c SHA256SUMS
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ditto -x -k Pingu-Mac.zip "$tmp"
app="$tmp/Pingu.app"
test -x "$app/Contents/MacOS/Pingu"
lipo -archs "$app/Contents/MacOS/Pingu"
codesign --verify --deep --strict --verbose=2 "$app"
codesign -dv --verbose=2 "$app"
spctl --status
if spctl --assess --type execute --verbose=4 "$app"; then
  echo 'Gatekeeper accepted the archive'
else
  echo '::warning::Gatekeeper did not accept the distributed app. This build is for testing only.'
  if codesign -dv "$app" 2>&1 | grep -q 'Authority=Developer ID Application'; then exit 1; fi
fi
if command -v syspolicy_check >/dev/null; then
  syspolicy_check distribution "$app" || echo '::warning::Distribution preflight did not pass'
fi
