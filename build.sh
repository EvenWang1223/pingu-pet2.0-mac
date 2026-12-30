#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
app=build/Pingu.app
res="$app/Contents/Resources"
bin="$app/Contents/MacOS"
mkdir -p "$res/Frames" "$bin" build/Pingu.iconset
cp Info.plist "$app/Contents/"
plutil -lint "$app/Contents/Info.plist"
ditto -x -k Frames.zip "$res/Frames"
cp noot.wav "$res/"
for n in 16 32 128 256 512; do
  sips -z "$n" "$n" "$res/Frames/idle.png" --out "build/Pingu.iconset/icon_${n}x${n}.png" >/dev/null
  sips -z "$((2*n))" "$((2*n))" "$res/Frames/idle.png" --out "build/Pingu.iconset/icon_${n}x${n}@2x.png" >/dev/null
done
iconutil -c icns build/Pingu.iconset -o "$res/Pingu.icns"
swiftc -swift-version 5 State.swift Tests.swift -o build/tests
build/tests "$res"
for arch in arm64 x86_64; do
  swiftc -swift-version 5 -O -target "$arch-apple-macosx12.0" -framework AppKit -framework AVFoundation State.swift main.swift -o "build/Pingu-$arch"
done
lipo -create build/Pingu-arm64 build/Pingu-x86_64 -output "$bin/Pingu"
lipo -archs "$bin/Pingu"
lipo "$bin/Pingu" -verify_arch arm64 x86_64
codesign --force --sign - "$app"
codesign --verify --deep --strict --verbose=2 "$app"
ditto -c -k --keepParent "$app" build/Pingu-Mac.zip
(cd build && shasum -a 256 Pingu-Mac.zip | tee SHA256SUMS)
