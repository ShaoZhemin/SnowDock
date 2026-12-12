#!/bin/bash
# 构建 SnowDock.app（Universal 2：Apple Silicon + Intel）
set -euo pipefail
cd "$(dirname "$0")"

APP="SnowDock.app"
OUT="build/$APP"
rm -rf build
mkdir -p "$OUT/Contents/MacOS" "$OUT/Contents/Resources"

FLAGS=(-O -swift-version 5
       -framework AppKit
       -framework CoreGraphics
       -framework ApplicationServices)

echo "▸ arm64"
swiftc "${FLAGS[@]}" -target arm64-apple-macos14.0 \
  Sources/*.swift -o build/SnowDock-arm64

echo "▸ x86_64"
swiftc "${FLAGS[@]}" -target x86_64-apple-macos14.0 \
  Sources/*.swift -o build/SnowDock-x86_64

lipo -create build/SnowDock-arm64 build/SnowDock-x86_64 \
  -output "$OUT/Contents/MacOS/SnowDock"

cp Info.plist "$OUT/Contents/Info.plist"
cp Resources/AppIcon.icns "$OUT/Contents/Resources/AppIcon.icns"

codesign --force --deep --sign - "$OUT"
echo "built: $(pwd)/$OUT"
lipo -info "$OUT/Contents/MacOS/SnowDock"
