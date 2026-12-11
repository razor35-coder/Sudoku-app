#!/usr/bin/env bash
# Generates the Android and iOS host projects with the pinned Flutter SDK and
# applies the configurable app identity. Safe to re-run: `flutter create`
# only adds missing files and never overwrites lib/ or test/.
#
#   APP_NAME="Sudoku" APP_ID="com.example.sudoku" bash tool/setup_platforms.sh
set -euo pipefail
cd "$(dirname "$0")/.."

APP_NAME="${APP_NAME:-Sudoku}"
APP_ID="${APP_ID:-com.example.sudoku}"

if [[ ! "$APP_NAME" =~ ^[A-Za-z0-9\ _.-]+$ ]]; then
  echo "APP_NAME may contain only letters, digits, spaces, '_', '.', '-'" >&2
  exit 1
fi
if [[ ! "$APP_ID" =~ ^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$ ]]; then
  echo "Invalid APP_ID: $APP_ID" >&2
  exit 1
fi

flutter --version
if [ ! -d android ] || [ ! -d ios ]; then
  flutter create --platforms=android,ios --org "${APP_ID%.*}" --project-name sudoku_app .
fi

# --- Android: application id (namespace stays so MainActivity resolves) + label
GRADLE=android/app/build.gradle.kts
if [ -f "$GRADLE" ]; then
  sed -i.bak -E "s/applicationId = \"[^\"]+\"/applicationId = \"${APP_ID}\"/" "$GRADLE"
else
  GRADLE=android/app/build.gradle
  sed -i.bak -E "s/applicationId \"[^\"]+\"/applicationId \"${APP_ID}\"/" "$GRADLE"
fi
rm -f "$GRADLE.bak"
MANIFEST=android/app/src/main/AndroidManifest.xml
sed -i.bak -E "s/android:label=\"[^\"]*\"/android:label=\"${APP_NAME}\"/" "$MANIFEST"
rm -f "$MANIFEST.bak"

# --- iOS: bundle id + display name
PBX=ios/Runner.xcodeproj/project.pbxproj
sed -i.bak -E \
  -e "s/(PRODUCT_BUNDLE_IDENTIFIER = )[^;]*\.RunnerTests;/\1${APP_ID}.RunnerTests;/" \
  -e "/RunnerTests;/! s/(PRODUCT_BUNDLE_IDENTIFIER = )[^;]+;/\1${APP_ID};/" "$PBX"
rm -f "$PBX.bak"
PLIST=ios/Runner/Info.plist
if grep -q "<key>CFBundleDisplayName</key>" "$PLIST"; then
  perl -0pi -e "s#(<key>CFBundleDisplayName</key>\s*<string>)[^<]*(</string>)#\${1}${APP_NAME}\${2}#" "$PLIST"
fi

grep -n "applicationId" "$GRADLE"
grep -n "android:label" "$MANIFEST"
grep -c "PRODUCT_BUNDLE_IDENTIFIER = ${APP_ID}" "$PBX"
echo "Platforms ready: $APP_NAME ($APP_ID)"
