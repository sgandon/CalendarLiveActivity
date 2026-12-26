#!/bin/bash
# Build, sign and upload the app to TestFlight. One-time setup: see README.md.
# Credentials are read from ~/.appstoreconnect and never stored in this repo.
set -euo pipefail
cd "$(dirname "$0")/.."

fail() { echo "error: $*" >&2; exit 1; }

TEAM_ID=$(/usr/libexec/PlistBuddy -c 'Print :teamID' scripts/ExportOptions.plist)
ARCHIVE=build/CalendarLiveActivity.xcarchive
EXPORT=build/export
PAYLOAD=build/ipa
IPA=build/CalendarLiveActivity.ipa

# Check the setup before spending time on a build.
# Apple requires the iOS 27 SDK from April 2027. Use Xcode 27 or later here
# without changing the Mac's default Xcode; set DEVELOPER_DIR to override.
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
XCODE_VERSION=$(xcodebuild -version | awk 'NR == 1 { print $2 }')
[[ "${XCODE_VERSION%%.*}" -ge 27 ]] || fail "Xcode 27 or later is required, found ${XCODE_VERSION:-none} in $DEVELOPER_DIR"
echo "==> Using Xcode $XCODE_VERSION"

IDENTITY=$(security find-identity -v -p codesigning |
  awk -v team="($TEAM_ID)" '/"Apple Distribution: / && index($0, team) { print $2; exit }')
[[ -n "$IDENTITY" ]] || fail "no Apple Distribution certificate for team $TEAM_ID on this Mac"

shopt -s nullglob
KEYS=("$HOME"/.appstoreconnect/private_keys/AuthKey_*.p8)
[[ ${#KEYS[@]} -eq 1 ]] || fail "expected one AuthKey_*.p8 in ~/.appstoreconnect/private_keys, found ${#KEYS[@]}"
KEY_ID=$(basename "${KEYS[0]}" .p8)
KEY_ID=${KEY_ID#AuthKey_}
[[ -s "$HOME/.appstoreconnect/issuer_id" ]] || fail "~/.appstoreconnect/issuer_id is missing"
ISSUER_ID=$(tr -d '[:space:]' < "$HOME/.appstoreconnect/issuer_id")

rm -rf "$ARCHIVE" "$EXPORT" "$PAYLOAD" "$IPA"

echo "==> Building the release archive"
# TestFlight needs a new build number for every upload: use the UTC time.
xcodebuild archive \
  -project CalendarLiveActivity.xcodeproj \
  -scheme CalendarLiveActivity \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath "$ARCHIVE" \
  -allowProvisioningUpdates \
  -quiet \
  CURRENT_PROJECT_VERSION="$(date -u +%Y%m%d%H%M)"

echo "==> Exporting for the App Store"
xcodebuild -exportArchive \
  -archivePath "$ARCHIVE" \
  -exportOptionsPlist scripts/ExportOptions.plist \
  -exportPath "$EXPORT" \
  -allowProvisioningUpdates \
  -quiet

echo "==> Re-signing"
# Xcode's export writes accented letters of the certificate name in a different
# Unicode form than the certificate, so the signature fails its own requirement
# and Apple rejects it. Signing again lets codesign read the name correctly.
ditto -x -k "$EXPORT/CalendarLiveActivity.ipa" "$PAYLOAD"
APP="$PAYLOAD/Payload/CalendarLiveActivity.app"
for bundle in "$APP"/PlugIns/*.appex "$APP"; do # inner bundles first
  codesign --force --sign "$IDENTITY" \
    --preserve-metadata=identifier,entitlements,flags,runtime "$bundle"
  codesign --verify --strict "$bundle"
done
(cd "$PAYLOAD" && zip -qry "../$(basename "$IPA")" .)

echo "==> Uploading to App Store Connect"
xcrun altool --upload-app -f "$IPA" -t ios --api-key "$KEY_ID" --api-issuer "$ISSUER_ID"

echo "==> Uploaded. The build appears in TestFlight once Apple has processed it."
