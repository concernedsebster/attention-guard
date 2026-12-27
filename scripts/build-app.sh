#!/bin/bash
# Builds "Attention Guard.app" and a disk image in build/.
#
#   scripts/build-app.sh            release build for Apple silicon and Intel, plus the disk image
#   scripts/build-app.sh --debug    fast build for this Mac only, no disk image
#
# Set SIGN_IDENTITY to a "Developer ID Application: ..." certificate for a build that Apple can notarize.
# Without it the app gets an ad-hoc signature, which has no name or account in it.
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION=$(sed -n 's/.*static let version = "\(.*\)"/\1/p' Sources/GuardCore/Constants.swift)
IDENTITY="${SIGN_IDENTITY:--}"
APP="build/Attention Guard.app"

if [[ "${1:-}" == "--debug" ]]; then
  FLAGS=(-c debug)
else
  # Keep local folder names out of the shipped program.
  FLAGS=(-c release --arch arm64 --arch x86_64 -Xswiftc -file-prefix-map -Xswiftc "$PWD=.")
fi
swift build "${FLAGS[@]}" --product AttentionGuard
swift build "${FLAGS[@]}" --product attention-guardd
BIN=$(swift build "${FLAGS[@]}" --show-bin-path)

mkdir -p build
# The layered icon has a light, a dark and a clear version. The .icns file is for macOS 14 and 15.
ICONS=build/icon
mkdir -p "$ICONS"
xcrun actool scripts/AppIcon.icon --compile "$ICONS" --app-icon AppIcon --platform macosx --target-device mac \
  --minimum-deployment-target 14.0 --output-partial-info-plist "$ICONS/icon.plist" > /dev/null

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN/AttentionGuard" "$BIN/attention-guardd" "$APP/Contents/MacOS/"
# SwiftPM records macOS 14 as the SDK, and macOS then draws the app in the old design. Record the real SDK.
vtool -set-build-version macos 14.0 "$(xcrun --show-sdk-version)" -replace \
  -output "$APP/Contents/MacOS/AttentionGuard" "$APP/Contents/MacOS/AttentionGuard" 2> /dev/null
cp "$ICONS/AppIcon.icns" "$ICONS/Assets.car" scripts/sounds/*.wav "$APP/Contents/Resources/"
if [[ "${1:-}" != "--debug" ]]; then strip -Sx "$APP/Contents/MacOS/"*; fi

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleIdentifier</key><string>app.attentionguard.AttentionGuard</string>
  <key>CFBundleName</key><string>Attention Guard</string>
  <key>CFBundleDisplayName</key><string>Attention Guard</string>
  <key>CFBundleExecutable</key><string>AttentionGuard</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundleIconName</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.productivity</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSCameraUsageDescription</key><string>The guard checks that your face is in view while you say the sentence. Video stays on this Mac and is not saved.</string>
  <key>NSMicrophoneUsageDescription</key><string>The guard listens for the sentence that unblocks a site. Audio stays on this Mac and is not saved.</string>
  <key>NSSpeechRecognitionUsageDescription</key><string>The guard checks the sentence with speech recognition on this Mac.</string>
</dict>
</plist>
PLIST

# The hardened runtime stops other programs from loading code into the app. That code could use the camera
# permission of the app, and give orders to the daemon.
OPTIONS=(--force --options runtime --sign "$IDENTITY")
if [[ "$IDENTITY" != "-" ]]; then OPTIONS+=(--timestamp); fi
codesign "${OPTIONS[@]}" --identifier app.attentionguard.daemon "$APP/Contents/MacOS/attention-guardd"
codesign "${OPTIONS[@]}" --entitlements scripts/app.entitlements "$APP"
codesign --verify --deep --strict "$APP"
echo "Built $APP ($VERSION)"

if [[ "${1:-}" == "--debug" ]]; then exit 0; fi

# The disk image opens as a window with a background and an arrow. dmgbuild makes it without the help of Finder.
TOOLS=build/dmg-tools
if [[ ! -x "$TOOLS/bin/dmgbuild" ]]; then
  python3 -m venv "$TOOLS"
  "$TOOLS/bin/pip" install --quiet "dmgbuild==1.6.7"
fi
rm -f build/AttentionGuard.dmg
"$TOOLS/bin/dmgbuild" -s scripts/dmg/settings.py -D app="$APP" "Attention Guard $VERSION" build/AttentionGuard.dmg > /dev/null
# Check the app that people really get.
MOUNT=$(mktemp -d)
hdiutil attach -quiet -readonly -nobrowse -mountpoint "$MOUNT" build/AttentionGuard.dmg
trap 'hdiutil detach -quiet "$MOUNT"' EXIT
codesign --verify --deep --strict "$MOUNT/$(basename "$APP")"
diff -r "$APP" "$MOUNT/$(basename "$APP")"
shasum -a 256 build/AttentionGuard.dmg
