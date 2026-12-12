/// Build-time configuration. The app name and store product ID stay
/// configurable until brand decisions are final (docs/release/STORE_REQUIREMENTS.md).
///
/// flutter run --dart-define=APP_NAME=Sudoku --dart-define=PREMIUM_PRODUCT_ID=premium_lifetime
class AppConfig {
  const AppConfig._();

  static const String appName = String.fromEnvironment(
    'APP_NAME',
    defaultValue: 'Sudoku',
  );

  /// Non-consumable product that unlocks Premium on both stores.
  static const String premiumProductId = String.fromEnvironment(
    'PREMIUM_PRODUCT_ID',
    defaultValue: 'premium_lifetime',
  );

  /// Hints per puzzle without Premium. Premium removes the limit.
  static const int freeHintsPerGame = 3;

  /// Generation budget before falling back to an unlimited background run.
  static const Duration generationBudget = Duration(milliseconds: 1500);
}
