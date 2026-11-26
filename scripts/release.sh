#!/bin/zsh
# 배포용 빌드 → 서명 → 공증 → 스테이플 → dist/WifiNudge-<버전>.zip
#
# 준비 (최초 1회):
#   xcrun notarytool store-credentials wifinudge-notary \
#     --apple-id <Apple ID> --team-id <팀 ID> --password <앱 암호>
#
# 실행:
#   SIGN_ID="Developer ID Application: 이름 (팀ID)" NOTARY_PROFILE=wifinudge-notary scripts/release.sh
set -euo pipefail
ROOT="${0:A:h:h}"
: "${SIGN_ID:?SIGN_ID 를 Developer ID Application 인증서 이름으로 지정하세요 (security find-identity -v -p codesigning)}"
: "${NOTARY_PROFILE:?NOTARY_PROFILE 을 notarytool store-credentials 로 만든 프로필 이름으로 지정하세요}"

VER=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" "$ROOT/Resources/Info.plist")
APP="$ROOT/build/WifiNudge.app"
DIST="$ROOT/dist"; mkdir -p "$DIST"
ZIP="$DIST/WifiNudge-$VER.zip"

SIGN_ID="$SIGN_ID" "$ROOT/scripts/build.sh"

echo "→ 공증 제출"
rm -f "$ZIP"
ditto -c -k --keepParent "$APP" "$ZIP"
xcrun notarytool submit "$ZIP" --keychain-profile "$NOTARY_PROFILE" --wait

echo "→ 스테이플"
xcrun stapler staple "$APP"
rm -f "$ZIP"
ditto -c -k --keepParent "$APP" "$ZIP"

echo "→ Gatekeeper 확인"
spctl --assess --type execute --verbose=2 "$APP"

SHA=$(shasum -a 256 "$ZIP" | cut -d' ' -f1)
echo
echo "완료: $ZIP"
echo "sha256: $SHA"
echo "(packaging/wifinudge.rb 의 version / sha256 을 업데이트하세요)"
