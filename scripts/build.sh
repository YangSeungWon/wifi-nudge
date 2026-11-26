#!/bin/zsh
# WifiNudge.app 빌드 (Intel + Apple Silicon 유니버설)
#
#   scripts/build.sh            개발용: ad-hoc 서명 → build/WifiNudge.app
#   SIGN_ID="Developer ID Application: ..." scripts/build.sh
#                               배포용: Developer ID + Hardened Runtime 서명
set -euo pipefail
ROOT="${0:A:h:h}"
BUILD="$ROOT/build"
APP="$BUILD/WifiNudge.app"
BID=$(/usr/libexec/PlistBuddy -c "Print CFBundleIdentifier" "$ROOT/Resources/Info.plist")
MIN_OS=$(/usr/libexec/PlistBuddy -c "Print LSMinimumSystemVersion" "$ROOT/Resources/Info.plist")

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$APP/Contents/Library/LaunchAgents" "$BUILD/obj"

# 아이콘
if [[ ! -f "$BUILD/AppIcon.icns" ]]; then
  ICONSET="$BUILD/AppIcon.iconset"; mkdir -p "$ICONSET"
  swift "$ROOT/scripts/make-icon.swift" "$BUILD/icon_1024.png" >/dev/null
  for s in 16 32 128 256 512; do
    sips -z $s $s "$BUILD/icon_1024.png" --out "$ICONSET/icon_${s}x${s}.png" >/dev/null
    sips -z $((s*2)) $((s*2)) "$BUILD/icon_1024.png" --out "$ICONSET/icon_${s}x${s}@2x.png" >/dev/null
  done
  iconutil -c icns "$ICONSET" -o "$BUILD/AppIcon.icns"
fi
cp "$BUILD/AppIcon.icns" "$APP/Contents/Resources/"
cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"
cp -R "$ROOT"/Resources/*.lproj "$APP/Contents/Resources/"
cp "$ROOT/Resources/$BID.agent.plist" "$APP/Contents/Library/LaunchAgents/"

# 컴파일 (아키텍처별 → lipo)
for arch in arm64 x86_64; do
  swiftc -O -target "$arch-apple-macos$MIN_OS" "$ROOT"/Sources/*.swift -o "$BUILD/obj/WifiNudge-$arch"
done
lipo -create "$BUILD"/obj/WifiNudge-{arm64,x86_64} -output "$APP/Contents/MacOS/WifiNudge"

# 서명
if [[ -n "${SIGN_ID:-}" ]]; then
  codesign --force --options runtime --timestamp \
    --entitlements "$ROOT/Resources/WifiNudge.entitlements" \
    -s "$SIGN_ID" "$APP"
else
  codesign --force -s - --entitlements "$ROOT/Resources/WifiNudge.entitlements" "$APP"
fi
codesign --verify --strict --verbose=1 "$APP"
echo "built: $APP ($(lipo -archs "$APP/Contents/MacOS/WifiNudge"))"
