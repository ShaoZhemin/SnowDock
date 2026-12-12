#!/bin/bash
# 构建并生成 DMG / ZIP 到 release/
set -euo pipefail
cd "$(dirname "$0")"

./build.sh

VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" Info.plist)
NAME="SnowDock"
ARTIFACT="$NAME-$VERSION-beta"
STAGE="dist/$ARTIFACT"
RELEASE="release"

rm -rf "$STAGE"
rm -f "$RELEASE/$ARTIFACT.dmg" "$RELEASE/$ARTIFACT.zip"
mkdir -p "$STAGE" "$RELEASE"

cp -R "build/$NAME.app" "$STAGE/"
cp "安装说明.txt" "$STAGE/"
ln -s /Applications "$STAGE/Applications"

echo "▸ DMG"
hdiutil create \
  -volname "$NAME $VERSION β" \
  -srcfolder "$STAGE" \
  -ov -format UDZO \
  "$RELEASE/$ARTIFACT.dmg" >/dev/null

echo "▸ ZIP"
ditto -c -k --sequesterRsrc --keepParent "build/$NAME.app" \
  "$RELEASE/$ARTIFACT.zip"

echo
echo "done:"
ls -lh "$RELEASE/$ARTIFACT.dmg" "$RELEASE/$ARTIFACT.zip"
