#!/bin/bash
set -euo pipefail
app="$1"
plist="$app/Contents/Info.plist"
name=SnapLite
mkdir -p "$app/Contents/Frameworks"
ditto .build/sparkle/Sparkle.framework "$app/Contents/Frameworks/Sparkle.framework"
cp .build/sparkle/LICENSE "$app/Contents/Resources/Sparkle-LICENSE.txt"
plutil -replace SUFeedURL -string "https://raw.githubusercontent.com/Honva-y/app-updates/main/$name/appcast.xml" "$plist"
plutil -replace SUPublicEDKey -string 'GrMQKlPRGG7p5MBgHtt+bjhhJlvSmgZWwRvbPD3aVjw=' "$plist"
plutil -replace SUScheduledCheckInterval -integer 86400 "$plist"
for option in SUEnableAutomaticChecks SURequireSignedFeed SURequireFeedBundleIdentifier SUVerifyUpdateBeforeExtraction CFBundleAllowMixedLocalizations; do
    plutil -replace "$option" -bool true "$plist"
done
plutil -replace SUAllowsAutomaticUpdates -bool false "$plist"
