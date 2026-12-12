import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku_app/services/game_repository.dart';
import 'package:sudoku_app/services/puzzle_service.dart';
import 'package:sudoku_app/state/app_controller.dart';
import 'package:sudoku_app/state/game_controller.dart';
import 'package:sudoku_app/ui/game/board.dart';
import 'package:sudoku_app/ui/game/game_screen.dart';
import 'package:sudoku_app/ui/home/home_screen.dart';
import 'package:sudoku_core/sudoku_core.dart';

import 'helpers.dart';

final Puzzle easyPuzzle = PuzzleService.generateWithFallback(
  7,
  Difficulty.easy,
);

/// Taps the centre of [cell] on the board.
Future<void> tapCell(WidgetTester tester, int cell) async {
  final box = tester.getRect(find.byType(SudokuBoard));
  final cs = box.width / 9;
  await tester.tapAt(
    box.topLeft + Offset((cell % 9 + 0.5) * cs, (cell ~/ 9 + 0.5) * cs),
  );
  await tester.pump();
}

Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(ValueKey(key)));
  await tester.pump();
}

Future<(AppController, GameController)> pumpGame(
  WidgetTester tester, {
  Puzzle? puzzle,
}) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final app = testApp();
  final slot = GameSlot.level(Difficulty.easy);
  final session = GameSession(
    puzzle ?? easyPuzzle,
    settings: app.settings.toGameSettings(),
  );
  final controller = GameController(app: app, slot: slot, session: session);
  await tester.pumpWidget(
    harness(app, GameScreen(createController: () => controller)),
  );
  await tester.pump();
  return (app, controller);
}

/// Unmounts everything so periodic timers are cancelled before the test ends.
Future<void> unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('home shows the main menu in English and Turkish', (
    tester,
  ) async {
    final app = testApp();
    await tester.pumpWidget(harness(app, const HomeScreen()));
    await tester.pump();
    for (final t in [
      'New game',
      'Daily Sudoku',
      'Statistics',
      'Settings',
      'Premium',
    ]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    await tester.pumpWidget(
      harness(app, const HomeScreen(), locale: const Locale('tr')),
    );
    await tester.pump();
    for (final t in [
      'Yeni oyun',
      'Günlük Sudoku',
      'İstatistikler',
      'Ayarlar',
    ]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
  });

  testWidgets('enter, undo, redo, erase, notes and hint on the game screen', (
    tester,
  ) async {
    final (_, c) = await pumpGame(tester);
    final s = c.session;
    final cell = s.puzzle.givens.indexOf(0);
    final digit = s.puzzle.solution[cell];

    expect(find.byType(SudokuBoard), findsOneWidget);
    await tapCell(tester, cell);
    expect(s.selectedCell, cell);

    await tapKey(tester, 'pad-$digit');
    expect(s.value(cell), digit);

    await tapKey(tester, 'action-undo');
    expect(s.value(cell), 0);
    await tapKey(tester, 'action-redo');
    expect(s.value(cell), digit);
    await tapKey(tester, 'action-erase');
    expect(s.value(cell), 0);

    await tapKey(tester, 'action-notes');
    expect(s.inputMode, InputMode.notes);
    await tapKey(tester, 'pad-${digit % 9 + 1}');
    expect(s.hasNote(cell, digit % 9 + 1), isTrue);
    await tapKey(tester, 'action-notes');
    expect(s.inputMode, InputMode.value);
    await tapKey(tester, 'action-erase'); // clear the (deliberately wrong) note
    expect(s.notesMask(cell), 0);

    final filled = s.filledCount;
    await tapKey(tester, 'action-hint');
    // Let the hint card's AnimatedSize finish so the Apply button is hittable.
    await tester.pump(const Duration(milliseconds: 250));
    expect(c.activeHint, isNotNull);
    await tapKey(tester, 'action-hint'); // same hint again: not spent twice
    expect(s.hintsUsed, 1);
    expect(find.byKey(const ValueKey('hint-apply')), findsOneWidget);
    await tapKey(tester, 'hint-apply');
    expect(s.filledCount, filled + 1);
    expect(s.hintsUsed, 1);

    await unmount(tester);
  });

  testWidgets('wrong entry is counted and survives undo (D-08)', (
    tester,
  ) async {
    final (_, c) = await pumpGame(tester);
    final s = c.session;
    final cell = s.puzzle.givens.indexOf(0);
    final wrong = s.puzzle.solution[cell] % 9 + 1;
    await tapCell(tester, cell);
    await tapKey(tester, 'pad-$wrong');
    expect(s.mistakes, 1);
    await tapKey(tester, 'action-undo');
    expect(s.value(cell), 0);
    expect(s.mistakes, 1);
    await unmount(tester);
  });

  testWidgets('pause hides the board and resume continues', (tester) async {
    final (_, c) = await pumpGame(tester);
    await tester.tap(find.byTooltip('Pause'));
    await tester.pump();
    expect(c.session.status, GameStatus.paused);
    expect(find.text('Resume'), findsOneWidget);
    await tester.tap(find.text('Resume'));
    await tester.pump();
    expect(c.session.status, GameStatus.playing);
    await unmount(tester);
  });

  testWidgets(
    'completing the puzzle shows the success screen and records stats',
    (tester) async {
      final (app, c) = await pumpGame(tester);
      final s = c.session;
      final empties = [
        for (var i = 0; i < 81; i++)
          if (s.value(i) == 0) i,
      ];
      for (final i in empties.take(empties.length - 1)) {
        s.enterValue(i, s.puzzle.solution[i]);
      }
      final last = empties.last;
      await tapCell(tester, last);
      await tapKey(tester, 'pad-${s.puzzle.solution[last]}');
      for (var k = 0; k < 10; k++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(s.status, GameStatus.completed);
      expect(find.text('Well done!'), findsOneWidget);
      expect(app.stats.level(Difficulty.easy).completed, 1);
      await unmount(tester);
    },
  );

  testWidgets('game is autosaved and can be reopened', (tester) async {
    final (app, c) = await pumpGame(tester);
    final s = c.session;
    final cell = s.puzzle.givens.indexOf(0);
    await tapCell(tester, cell);
    await tapKey(tester, 'pad-${s.puzzle.solution[cell]}');
    await tester.pump(const Duration(milliseconds: 400)); // autosave debounce
    final restored = app.games.load(GameSlot.level(Difficulty.easy));
    expect(restored, isNotNull);
    expect(restored!.value(cell), s.puzzle.solution[cell]);
    await unmount(tester);
  });
}
