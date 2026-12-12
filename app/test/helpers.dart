import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:sudoku_app/app/scope.dart';
import 'package:sudoku_app/app/theme.dart';
import 'package:sudoku_app/l10n/strings.dart';
import 'package:sudoku_app/services/puzzle_service.dart';
import 'package:sudoku_app/services/storage.dart';
import 'package:sudoku_app/state/app_controller.dart';
import 'package:sudoku_app/ui/home/home_screen.dart';

/// Synchronous puzzle generation (no isolate) for widget tests.
PuzzleService testPuzzles() => PuzzleService(
  generator: (seed, d) async => PuzzleService.generateWithFallback(seed, d),
);

AppController testApp({MemoryStore? store, DateTime Function()? clock}) =>
    AppController(
      store: store ?? MemoryStore(),
      puzzles: testPuzzles(),
      clock: clock ?? () => DateTime(2026, 12, 14, 10), // a Monday
    );

/// Wraps [child] with the app's theme, localisation and scope.
Widget harness(
  AppController app,
  Widget child, {
  Locale locale = const Locale('en'),
}) {
  return AppScope(
    controller: app,
    child: MaterialApp(
      theme: AppTheme.light(),
      locale: locale,
      supportedLocales: S.supportedLocales,
      localizationsDelegates: const [
        SDelegate(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      navigatorObservers: [routeObserver],
      home: child,
    ),
  );
}
