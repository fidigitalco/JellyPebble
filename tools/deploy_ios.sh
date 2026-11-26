#!/usr/bin/env bash
# Export, build, sign and install JellyPebble on a connected iPhone.
#   tools/deploy_ios.sh [device-id]
# device-id defaults to the first "available (paired)" device in `xcrun devicectl list devices`.
set -euo pipefail
cd "$(dirname "$0")/.."

TEAM_ID="487J3W7W6Q"
BUNDLE_ID="com.fidigital.jellypebble"
DEVICE="${1:-$(xcrun devicectl list devices 2>/dev/null | awk '/available \(paired\)/{for(i=1;i<=NF;i++) if($i ~ /^[0-9A-F-]{36}$/){print $i; exit}}')}"
[ -n "$DEVICE" ] || { echo "No paired iPhone found"; exit 1; }

rm -rf export/ios && mkdir -p export/ios && touch export/.gdignore
godot --headless --import >/dev/null 2>&1 || true
godot --headless --export-release "iOS" export/ios/JellyPebble.ipa

cd export/ios
xcodebuild -project JellyPebble.xcodeproj -scheme JellyPebble -configuration Release \
  -destination "generic/platform=iOS" -derivedDataPath build \
  DEVELOPMENT_TEAM="$TEAM_ID" CODE_SIGN_STYLE=Automatic CODE_SIGN_IDENTITY="Apple Development" \
  PROVISIONING_PROFILE_SPECIFIER="" -allowProvisioningUpdates -quiet build

xcrun devicectl device install app --device "$DEVICE" build/Build/Products/Release-iphoneos/JellyPebble.app
xcrun devicectl device process launch --device "$DEVICE" "$BUNDLE_ID"
