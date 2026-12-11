# Sudoku app (Flutter)

Offline, account-free classic Sudoku for Android and iOS, built on the
`sudoku_core` engine in `../packages/sudoku_core`.

## Run
```bash
cd app
APP_NAME="Sudoku" APP_ID="com.example.sudoku" bash tool/setup_platforms.sh   # once: generates android/ and ios/
flutter pub get
flutter run
```

## Test and build
```bash
flutter analyze --fatal-infos --fatal-warnings
flutter test
flutter build apk --release            # Android (debug-signed until a keystore is configured)
flutter build ios --release --no-codesign
```
CI: `.github/workflows/app.yml` (Flutter 3.50.2).

## Configuration
- `--dart-define=APP_NAME=…` app title; `--dart-define=PREMIUM_PRODUCT_ID=…` store product (default `premium_lifetime`, non-consumable).
- App identity for the platform projects: `APP_NAME`, `APP_ID` in `tool/setup_platforms.sh`.

## Features
Six levels, notes and auto-notes, undo/redo (mistake and hint counters are never undone), erase,
hints with technique and explanation (TR/EN), timer with pause and auto-pause, mistake
checking (toggle) with a 3-mistake limit (toggle), conflict highlighting, row/column/box and same-digit highlighting,
autosave and continue, completion and game-over screens, daily puzzle with streak,
statistics per level, light and dark themes, Turkish and English, Premium (unlimited hints) via
Google Play Billing / StoreKit.
