#!/bin/bash
set -euo pipefail
shopt -s nullglob
archive="$RUNNER_TEMP/Afterlight.xcarchive"
ipa="$RUNNER_TEMP/Afterlight.ipa"
xcodebuild -project "$RUNNER_TEMP/ios/SoldiersVsZombies.xcodeproj" \
  -scheme SoldiersVsZombies -configuration Release -sdk iphoneos -destination 'generic/platform=iOS' \
  -derivedDataPath "$RUNNER_TEMP/derived" -archivePath "$archive" \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" archive
apps=("$archive"/Products/Applications/*.app)
[[ "${#apps[@]}" == 1 ]]
mkdir -p "$RUNNER_TEMP/bundle/Payload"
ditto "${apps[0]}" "$RUNNER_TEMP/bundle/Payload/$(basename "${apps[0]}")"
(cd "$RUNNER_TEMP/bundle" && ditto -c -k --keepParent Payload "$ipa")
unzip -tq "$ipa"
mkdir -p "$RUNNER_TEMP/unpacked" "$RUNNER_TEMP/inspect"
ditto -x -k "$ipa" "$RUNNER_TEMP/unpacked"
apps=("$RUNNER_TEMP"/unpacked/Payload/*.app)
[[ "${#apps[@]}" == 1 ]]
app="${apps[0]}"
[[ $(plutil -extract CFBundleIdentifier raw "$app/Info.plist") == com.soldiersvszombies.afterlight ]]
executable=$(plutil -extract CFBundleExecutable raw "$app/Info.plist")
lipo "$app/$executable" -verify_arch arm64
packs=("$app"/*.pck)
[[ "${#packs[@]}" == 1 ]]
cp tests/verify.gd "$RUNNER_TEMP/inspect/"
cd "$RUNNER_TEMP/inspect"
Godot --headless --main-pack "${packs[0]}" --fixed-fps 60 --script "$PWD/verify.gd" 2>&1 | tee bundle.log
grep -q 'checks, 0 failures' bundle.log
if grep -q 'ERROR:' bundle.log; then exit 1; fi
