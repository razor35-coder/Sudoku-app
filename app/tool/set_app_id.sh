#!/usr/bin/env bash
# Changes the app identity in every place that holds it. Run ONCE, after the
# final brand and package name are decided and BEFORE the first Play upload
# (see docs/release/PACKAGE_RENAME.md). Afterwards the Play package name can
# never change again.
#
#   bash tool/set_app_id.sh com.yourbrand.sudoku "Your Sudoku"
set -euo pipefail
cd "$(dirname "$0")/.."

NEW_ID="${1:?usage: set_app_id.sh <application.id> <App Name>}"
NEW_NAME="${2:?usage: set_app_id.sh <application.id> <App Name>}"
if [[ ! "$NEW_ID" =~ ^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$ ]] || [[ "$NEW_ID" == com.example.* ]]; then
  echo "Invalid or reserved application id: $NEW_ID (com.example.* is rejected by Play)" >&2
  exit 1
fi
if [[ ! "$NEW_NAME" =~ ^[A-Za-z0-9\ _.-]+$ ]]; then
  echo "App name may contain only letters, digits, spaces, '_', '.', '-'" >&2
  exit 1
fi

# Android: Play identity (applicationId) and launcher label. The Kotlin
# namespace/package (com.example.sudoku_app) is internal and may stay.
sed -i.bak -E "s/applicationId = \"[^\"]+\"/applicationId = \"${NEW_ID}\"/" android/app/build.gradle.kts
sed -i.bak -E "s/android:label=\"[^\"]*\"/android:label=\"${NEW_NAME}\"/" android/app/src/main/AndroidManifest.xml
rm -f android/app/build.gradle.kts.bak android/app/src/main/AndroidManifest.xml.bak

# CI defaults (iOS identity + names in workflows).
for wf in ../.github/workflows/app.yml ../.github/workflows/release.yml; do
  sed -i.bak -E -e "s/^  APP_ID: \"[^\"]+\"/  APP_ID: \"${NEW_ID}\"/" \
                -e "s/^  APP_NAME: \"[^\"]+\"/  APP_NAME: \"${NEW_NAME}\"/" "$wf"
  rm -f "$wf.bak"
done

grep -n "applicationId" android/app/build.gradle.kts
grep -n "android:label" android/app/src/main/AndroidManifest.xml
grep -n "APP_ID:\|APP_NAME:" ../.github/workflows/app.yml ../.github/workflows/release.yml
