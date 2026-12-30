#!/bin/bash
# Run only on the maintainer's Mac. Uses identities from the local keychain.
set -euo pipefail
cd "$(dirname "$0")"
: "${DEVELOPER_ID:?Set DEVELOPER_ID to the full Developer ID Application identity}"
: "${NOTARY_PROFILE:?Set NOTARY_PROFILE to a notarytool keychain profile name}"
case "$DEVELOPER_ID" in
  "Developer ID Application: "*) ;;
  *) echo "Expected a Developer ID Application identity" >&2; exit 2 ;;
esac
security find-identity -v -p codesigning | grep -F "\"$DEVELOPER_ID\"" >/dev/null || {
  echo "No valid signing identity and private key found" >&2; exit 1;
}
# Build only tracked source inputs in a clean directory, never sign a supplied binary.
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp build.sh Info.plist main.swift State.swift Tests.swift Frames.zip noot.wav "$tmp/"
bash "$tmp/build.sh"
app="$tmp/build/Pingu.app"
codesign --force --timestamp --options runtime --sign "$DEVELOPER_ID" "$app"
codesign --verify --strict --deep --verbose=2 "$app"
ditto -c -k --keepParent "$app" "$tmp/submit.zip"
xcrun notarytool submit "$tmp/submit.zip" --keychain-profile "$NOTARY_PROFILE" --wait --output-format plist > "$tmp/submission.plist"
if [[ $(plutil -extract status raw "$tmp/submission.plist") != Accepted ]]; then
  plutil -p "$tmp/submission.plist" >&2; exit 1
fi
xcrun stapler staple "$app"
xcrun stapler validate "$app"
ditto -c -k --keepParent "$app" "$tmp/Pingu-Mac.zip"
mkdir "$tmp/verify"
ditto -x -k "$tmp/Pingu-Mac.zip" "$tmp/verify"
final="$tmp/verify/Pingu.app"
codesign --verify --strict --deep "$final"
xcrun stapler validate "$final"
spctl --assess --type execute --verbose=4 "$final"
if command -v syspolicy_check >/dev/null; then syspolicy_check distribution "$final"; fi
mkdir -p build/release
cp "$tmp/Pingu-Mac.zip" build/release/
(cd build/release && shasum -a 256 Pingu-Mac.zip > SHA256SUMS)
echo 'Verified release in build/release. No repository files replaced.'
