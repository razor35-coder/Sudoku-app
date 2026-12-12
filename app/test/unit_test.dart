import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku_app/services/game_repository.dart';
import 'package:sudoku_app/services/puzzle_service.dart';
import 'package:sudoku_app/services/settings.dart';
import 'package:sudoku_app/services/stats.dart';
import 'package:sudoku_app/services/storage.dart';
import 'package:sudoku_core/sudoku_core.dart';

import 'helpers.dart';

void main() {
  group('statistics', () {
    test('played, completed, best and average per level and in total', () {
      var s = const Stats();
      s = s.recordStarted(Difficulty.easy).recordStarted(Difficulty.easy);
      s = s.recordCompleted(Difficulty.easy, const Duration(seconds: 300));
      s = s.recordStarted(Difficulty.hard);
      s = s.recordCompleted(Difficulty.hard, const Duration(seconds: 600));
      expect(s.level(Difficulty.easy).played, 2);
      expect(s.level(Difficulty.easy).completed, 1);
      expect(s.level(Difficulty.easy).bestMs, 300000);
      expect(s.total.played, 3);
      expect(s.total.completed, 2);
      expect(s.total.bestMs, 300000);
      expect(s.total.averageMs, 450000);
    });

    test('daily streak counts consecutive days and survives JSON', () {
      var s = const Stats();
      for (final d in [
        '2026-12-10',
        '2026-12-11',
        '2026-12-12',
        '2026-12-08',
      ]) {
        s = s.recordCompleted(
          Difficulty.medium,
          const Duration(minutes: 5),
          dailyDay: d,
        );
      }
      expect(s.currentStreak(DateTime(2026, 12, 12)), 3);
      expect(
        s.currentStreak(DateTime(2026, 12, 13)),
        3,
        reason: 'today not yet played',
      );
      expect(s.currentStreak(DateTime(2026, 12, 14)), 0);
      expect(s.bestStreak, 3);
      final r = Stats.fromJson(s.toJson());
      expect(r.dailyDates, s.dailyDates);
      expect(r.level(Difficulty.medium).completed, 4);
    });

    test('corrupted stats fall back safely', () {
      expect(Stats.fromJson('nope').total.played, 0);
      expect(
        Stats.fromJson({
          'levels': {
            'easy': {'played': -3},
          },
        }).level(Difficulty.easy).played,
        0,
      );
    });
  });

  group('settings', () {
    test('round-trip and mapping to session rules', () async {
      final store = MemoryStore();
      final repo = SettingsRepository(store);
      const s = AppSettings(mistakeCheck: false, languageCode: 'tr');
      await repo.save(s);
      final r = repo.load();
      expect(r.mistakeCheck, isFalse);
      expect(r.languageCode, 'tr');
      expect(r.toGameSettings().countMistakes, isFalse);
      expect(r.toGameSettings().mistakeLimit, isNull);
      expect(const AppSettings().toGameSettings().mistakeLimit, 3);
    });
  });

  group('persistence and daily', () {
    test(
      'new game is saved, counted and restored as the last unfinished game',
      () async {
        final store = MemoryStore();
        final app = testApp(store: store);
        final slot = GameSlot.level(Difficulty.easy);
        final session = await app.newGame(slot);
        session.enterValue(
          session.puzzle.givens.indexOf(0),
          session.puzzle.solution[session.puzzle.givens.indexOf(0)],
        );
        await app.games.save(slot, session);
        expect(app.stats.level(Difficulty.easy).played, 1);

        final reopened = testApp(store: store); // simulates an app restart
        final last = reopened.games.lastUnfinished();
        expect(last, isNotNull);
        expect(last!.$1, slot);
        expect(last.$2.values, session.values);
        expect(reopened.stats.level(Difficulty.easy).played, 1);
      },
    );

    test('corrupted save is discarded, not loaded', () async {
      final store = MemoryStore();
      final app = testApp(store: store);
      final slot = GameSlot.level(Difficulty.easy);
      await store.setString(slot.key, '{"broken": true}');
      expect(app.games.load(slot), isNull);
      expect(store.getString(slot.key), isNull);
    });

    test(
      'daily puzzle is deterministic per day and rotates difficulty',
      () async {
        final day = DateTime(2026, 12, 14); // Monday
        expect(PuzzleService.dailyDifficulty(day), Difficulty.easy);
        expect(
          PuzzleService.dailyDifficulty(DateTime(2026, 12, 20)),
          Difficulty.master,
        );
        final a = await testPuzzles().daily(day);
        final b = await testPuzzles().daily(day);
        final c = await testPuzzles().daily(day.add(const Duration(days: 1)));
        expect(a.id, b.id);
        expect(a.id, isNot(c.id));
      },
    );

    test('completing the daily records the streak', () async {
      final app = testApp();
      final (slot, session) = await app.dailyGame();
      for (var i = 0; i < 81; i++) {
        if (session.value(i) == 0) {
          session.enterValue(i, session.puzzle.solution[i]);
        }
      }
      expect(session.status, GameStatus.completed);
      await app.recordCompleted(slot, session);
      expect(app.dailyDoneToday, isTrue);
      expect(app.stats.currentStreak(app.clock()), 1);
    });
  });
}
