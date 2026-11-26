#!/usr/bin/env bash
# Builds the "iOS Store" preset, archives it and uploads it to App Store Connect.
#   tools/release_ios.sh
# Bump application/version (build number) in export_presets.cfg first: every
# upload needs a new build number.
set -euo pipefail
cd "$(dirname "$0")/.."
TEAM_ID="487J3W7W6Q"

rm -rf export/ios_store && mkdir -p export/ios_store && touch export/.gdignore
godot --headless --import >/dev/null 2>&1 || true
godot --headless --export-release "iOS Store" export/ios_store/JellyPebble.ipa

cd export/ios_store
xcodebuild -project JellyPebble.xcodeproj -scheme JellyPebble -configuration Release \
  -destination "generic/platform=iOS" -archivePath build/JellyPebble.xcarchive \
  DEVELOPMENT_TEAM="$TEAM_ID" CODE_SIGN_STYLE=Automatic CODE_SIGN_IDENTITY="Apple Development" \
  PROVISIONING_PROFILE_SPECIFIER="" -allowProvisioningUpdates -quiet archive

PLIST=build/JellyPebble.xcarchive/Products/Applications/JellyPebble.app/Info.plist
echo "Archived $(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' $PLIST) ($(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' $PLIST))"
if /usr/libexec/PlistBuddy -c "Print :NSUserTrackingUsageDescription" $PLIST >/dev/null 2>&1; then
  echo "WARNING: NSUserTrackingUsageDescription present - App Privacy must declare tracking"
fi

cat > build/ExportOptions.plist <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>upload</string>
  <key>teamID</key><string>$TEAM_ID</string>
  <key>signingStyle</key><string>automatic</string>
  <key>uploadSymbols</key><true/>
  <key>manageAppVersionAndBuildNumber</key><false/>
</dict></plist>
PLIST
xcodebuild -exportArchive -archivePath build/JellyPebble.xcarchive \
  -exportOptionsPlist build/ExportOptions.plist -exportPath build/upload -allowProvisioningUpdates
