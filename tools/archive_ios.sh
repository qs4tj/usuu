#!/bin/bash
# Run on the disposable macOS Actions runner after Godot generates Xcode files.
set -euo pipefail
shopt -s nullglob
archive="$RUNNER_TEMP/Outpost.xcarchive"
ipa="$RUNNER_TEMP/Soldiers-vs-Zombies.ipa"
output="$RUNNER_TEMP/package"
mkdir -p "$output/Payload"
signing=(CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="")
kind=Unsigned
if [[ -n "$IOS_CERTIFICATE_BASE64" && -n "$IOS_PROVISIONING_PROFILE_BASE64" ]]; then
  kind=Signed
  umask 077
  keychain="$RUNNER_TEMP/Signing.keychain-db"
  password=$(openssl rand -hex 24)
  security create-keychain -p "$password" "$keychain"
  security unlock-keychain -p "$password" "$keychain"
  security list-keychains -d user -s "$keychain"
  echo "$IOS_CERTIFICATE_BASE64" | base64 -D > "$RUNNER_TEMP/sign.p12"
  security import "$RUNNER_TEMP/sign.p12" -k "$keychain" -P "$IOS_CERTIFICATE_PASSWORD" -T /usr/bin/codesign
  security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$password" "$keychain" >/dev/null
  echo "$IOS_PROVISIONING_PROFILE_BASE64" | base64 -D > "$RUNNER_TEMP/profile.mobileprovision"
  security cms -D -i "$RUNNER_TEMP/profile.mobileprovision" > "$RUNNER_TEMP/profile.plist"
  profile_dir="$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"
  mkdir -p "$profile_dir"
  uuid=$(plutil -extract UUID raw "$RUNNER_TEMP/profile.plist")
  team=$(plutil -extract TeamIdentifier.0 raw "$RUNNER_TEMP/profile.plist")
  cp "$RUNNER_TEMP/profile.mobileprovision" "$profile_dir/$uuid.mobileprovision"
  identity=$(security find-identity -v -p codesigning "$keychain" | awk '/Apple (Development|Distribution):/ {print $2; exit}')
  test -n "$identity"
  signing=(CODE_SIGNING_ALLOWED=YES CODE_SIGNING_REQUIRED=YES CODE_SIGN_STYLE=Manual
    "DEVELOPMENT_TEAM=$team" "CODE_SIGN_IDENTITY=$identity" "PROVISIONING_PROFILE_SPECIFIER=$uuid")
else
  echo "Signing inputs unavailable. Building unsigned archive for manual signing."
fi
unset IOS_CERTIFICATE_BASE64 IOS_CERTIFICATE_PASSWORD IOS_PROVISIONING_PROFILE_BASE64
xcodebuild -project "$RUNNER_TEMP/ios/SoldiersVsZombies.xcodeproj" \
  -scheme SoldiersVsZombies -configuration Release -sdk iphoneos -destination 'generic/platform=iOS' \
  -derivedDataPath "$RUNNER_TEMP/derived" -archivePath "$archive" "${signing[@]}" archive
if [[ $kind == Signed ]]; then
  python3 - "$RUNNER_TEMP" <<'PY'
import plistlib
import sys
from pathlib import Path
folder = Path(sys.argv[1])
profile = plistlib.loads((folder / 'profile.plist').read_bytes())
method = 'debugging' if profile['Entitlements'].get('get-task-allow') else 'release-testing'
options = dict(method=method, signingStyle='manual', teamID=profile['TeamIdentifier'][0],
               provisioningProfiles={'com.soldiersvszombies.game': profile['UUID']})
(folder / 'export.plist').write_bytes(plistlib.dumps(options))
PY
  xcodebuild -exportArchive -archivePath "$archive" -exportPath "$RUNNER_TEMP/signed" \
    -exportOptionsPlist "$RUNNER_TEMP/export.plist"
  builds=("$RUNNER_TEMP"/signed/*.ipa)
  [[ "${#builds[@]}" == 1 ]]
  cp "${builds[0]}" "$ipa"
  ditto -x -k "$ipa" "$output"
  codesign --verify --strict "$output"/Payload/*.app
else
  apps=("$archive"/Products/Applications/*.app)
  [[ "${#apps[@]}" == 1 ]]
  ditto "${apps[0]}" "$output/Payload/$(basename "${apps[0]}")"
  (cd "$output" && ditto -c -k --keepParent Payload "$ipa")
fi
unzip -tq "$ipa"
echo "BUILD_KIND=$kind" >> "$GITHUB_ENV"
packs=("$output"/Payload/*.app/*.pck)
[[ "${#packs[@]}" == 1 ]]
# Verify the arm64 runtime is in the actual packaged app. The host-side
# PCK smoke tests use the matching macOS library, never the device binary.
terrain=$(find "$output/Payload" -type f -iname '*libterrain*' -print | head -n 1)
test -n "$terrain"
file "$terrain" | tee "$RUNNER_TEMP/terrain.log"
grep -q 'arm64' "$RUNNER_TEMP/terrain.log"
mkdir -p "$RUNNER_TEMP/verify/addons/terrain_3d/bin"
cp -R addons/terrain_3d/bin/*.framework "$RUNNER_TEMP/verify/addons/terrain_3d/bin/"
cp tools/{ios_pack,stride,movement,outpost,skylight}_test.gd "$RUNNER_TEMP/verify/"
cd "$RUNNER_TEMP/verify"
for test in ios_pack stride movement outpost skylight; do
  Godot --headless --main-pack "${packs[0]}" --fixed-fps 60 --script "$PWD/${test}_test.gd" 2>&1 | tee "$test.log"
  grep -q 'checks, 0 failures' "$test.log"
  if grep -q 'SCRIPT ERROR' "$test.log"; then exit 1; fi
done
