#!/usr/bin/env bash
# Generates the iOS host project with the pinned Flutter SDK and applies the
# configurable iOS identity. The Android project is committed (app/android)
# and is NOT touched here; its identity is changed only by tool/set_app_id.sh.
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
if [ ! -d ios ]; then
  flutter create --platforms=ios --org "${APP_ID%.*}" --project-name sudoku_app .
fi

PBX=ios/Runner.xcodeproj/project.pbxproj
sed -i.bak -E \
  -e "s/(PRODUCT_BUNDLE_IDENTIFIER = )[^;]*\.RunnerTests;/\1${APP_ID}.RunnerTests;/" \
  -e "/RunnerTests;/! s/(PRODUCT_BUNDLE_IDENTIFIER = )[^;]+;/\1${APP_ID};/" "$PBX"
rm -f "$PBX.bak"
PLIST=ios/Runner/Info.plist
if grep -q "<key>CFBundleDisplayName</key>" "$PLIST"; then
  perl -0pi -e "s#(<key>CFBundleDisplayName</key>\s*<string>)[^<]*(</string>)#\${1}${APP_NAME}\${2}#" "$PLIST"
fi
grep -c "PRODUCT_BUNDLE_IDENTIFIER = ${APP_ID}" "$PBX"
echo "iOS ready: $APP_NAME ($APP_ID)"
