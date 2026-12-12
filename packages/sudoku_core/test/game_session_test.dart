import 'dart:convert';

import 'package:sudoku_core/sudoku_core.dart';
import 'package:test/test.dart';

class FakeClock {
  DateTime now = DateTime(2026, 12, 11, 12);
  DateTime call() => now;
  void advance(Duration d) => now = now.add(d);
}

/// A real engine-generated puzzle, so saved sessions pass the full
/// integrity verification in Puzzle.fromJson (re-grade, uniqueness, ID).
final Puzzle basePuzzle = Generator()
    .generate(seed: 2026, difficulty: Difficulty.easy)
    .puzzle;

Puzzle classicPuzzle() => basePuzzle;

final List<int> givens = basePuzzle.givens;
final List<int> sol = basePuzzle.solution;
final List<int> empties = [
  for (var i = 0; i < 81; i++)
    if (givens[i] == 0) i,
];
final int firstGiven = givens.indexWhere((v) => v != 0);

int wrongDigit(int cell) => sol[cell] % 9 + 1;

/// A given cell that sees [cell] (its digit is a rule conflict for [cell]).
int givenPeer(int cell) => peers[cell].firstWhere((p) => givens[p] != 0);

/// An empty cell that sees [cell].
int emptyPeer(int cell) => peers[cell].firstWhere((p) => givens[p] == 0);

void main() {
  late FakeClock clock;
  late GameSession s;

  setUp(() {
    clock = FakeClock();
    s = GameSession(classicPuzzle(), clock: clock.call);
  });

  test('givens are locked', () {
    final g = firstGiven;
    expect(s.enterValue(g, wrongDigit(g)), EntryResult.ignored);
    expect(s.toggleNote(g, 1), isFalse);
    expect(s.erase(g), isFalse);
    expect(s.value(g), givens[g]);
  });

  test('correct entry, same-number highlight and remaining counts', () {
    final c = empties.first;
    expect(s.enterValue(c, sol[c]), EntryResult.placed);
    expect(s.cellsWithDigit(sol[c]), contains(c));
    expect(s.isWrong(c), isFalse);
    final left = s.remainingPerDigit();
    expect(left[sol[c]], lessThan(9));
  });

  test('mistake detection, duplicate highlighting and mistake limit', () {
    final c = empties.first;
    final p = givenPeer(c);
    final wrong = givens[p]; // duplicates a given in the same unit
    expect(s.enterValue(c, wrong), EntryResult.mistake);
    expect(s.mistakes, 1);
    expect(s.isWrong(c), isTrue);
    expect(s.conflicts(), containsAll([c, p]));

    expect(
      s.enterValue(empties[1], wrongDigit(empties[1])),
      EntryResult.mistake,
    );
    expect(
      s.enterValue(empties[2], wrongDigit(empties[2])),
      EntryResult.failed,
    );
    expect(s.status, GameStatus.failed);
    expect(s.enterValue(empties[3], sol[empties[3]]), EntryResult.ignored);
  });

  test('unlimited mistakes when limit is null', () {
    final t = GameSession(
      classicPuzzle(),
      settings: const GameSettings(mistakeLimit: null),
      clock: clock.call,
    );
    for (var k = 0; k < 10; k++) {
      expect(
        t.enterValue(empties[k], wrongDigit(empties[k])),
        EntryResult.mistake,
      );
    }
    expect(t.status, GameStatus.playing);
  });

  test('re-entering the same digit clears the cell', () {
    final c = empties.first;
    s.enterValue(c, sol[c]);
    expect(s.enterValue(c, sol[c]), EntryResult.cleared);
    expect(s.value(c), 0);
  });

  test(
    'notes toggle, are blocked on filled cells, and auto-remove on placement',
    () {
      final c = empties.first;
      final peer = emptyPeer(c);
      expect(s.toggleNote(peer, sol[c]), isTrue);
      expect(s.hasNote(peer, sol[c]), isTrue);
      s.enterValue(c, sol[c]);
      expect(s.hasNote(peer, sol[c]), isFalse, reason: 'auto-removed');
      expect(s.toggleNote(c, 1), isFalse, reason: 'cell has a value');
      s.undo();
      expect(s.hasNote(peer, sol[c]), isTrue, reason: 'undo restores notes');
    },
  );

  test('auto notes match candidates and are one undo step', () {
    expect(s.fillAutoNotes(), isTrue);
    final b = CandidateBoard(givens);
    for (final i in empties) {
      expect(s.notesMask(i), b.cands[i]);
      expect(s.notes(i), contains(sol[i]));
    }
    expect(s.fillAutoNotes(), isFalse, reason: 'already up to date');
    s.undo();
    for (final i in empties) {
      expect(s.notesMask(i), 0);
    }
    expect(s.clearAllNotes(), isFalse);
  });

  test('undo / redo / erase semantics', () {
    final a = empties[0];
    final b = empties[1];
    s.enterValue(a, sol[a]);
    s.enterValue(b, sol[b]);
    expect(s.undo(), isTrue);
    expect(s.value(b), 0);
    expect(s.redo(), isTrue);
    expect(s.value(b), sol[b]);
    expect(s.undo(), isTrue);
    s.toggleNote(b, 1); // new action clears redo
    expect(s.canRedo, isFalse);
    expect(s.erase(b), isTrue);
    expect(s.notesMask(b), 0);
    expect(s.erase(b), isFalse, reason: 'nothing to erase');
    s.undo();
    expect(s.hasNote(b, 1), isTrue);
  });

  test('input routing via selection and mode', () {
    expect(s.input(1), EntryResult.ignored, reason: 'no selection');
    final c = empties.first;
    s.select(c);
    s.toggleInputMode();
    expect(s.inputMode, InputMode.notes);
    s.input(2);
    expect(s.hasNote(c, 2), isTrue);
    s.toggleInputMode();
    expect(s.input(sol[c]), EntryResult.placed);
    expect(() => s.select(81), throwsRangeError);
    expect(() => s.enterValue(c, 0), throwsRangeError);
  });

  test('timer excludes paused time and stops on completion', () {
    clock.advance(const Duration(seconds: 30));
    expect(s.elapsed, const Duration(seconds: 30));
    s.pause();
    clock.advance(const Duration(minutes: 10));
    expect(s.elapsed, const Duration(seconds: 30));
    expect(
      s.enterValue(empties.first, sol[empties.first]),
      EntryResult.ignored,
      reason: 'no input while paused',
    );
    s.resume();
    clock.advance(const Duration(seconds: 15));
    expect(s.elapsed, const Duration(seconds: 45));

    late EntryResult last;
    for (final i in empties) {
      last = s.enterValue(i, sol[i]);
    }
    expect(last, EntryResult.completed);
    expect(s.status, GameStatus.completed);
    expect(s.progress, 1.0);
    clock.advance(const Duration(hours: 1));
    expect(s.elapsed, const Duration(seconds: 45));
    expect(s.canUndo, isFalse);
  });

  test(
    'persistence round-trip restores board, history and stores as paused',
    () {
      final a = empties[0];
      s.fillAutoNotes();
      s.enterValue(a, sol[a]);
      s.enterValue(empties[1], wrongDigit(empties[1]));
      s.select(a);
      clock.advance(const Duration(seconds: 90));

      final json = jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>;
      final r = GameSession.fromJson(json, clock: clock.call);

      expect(r.puzzle, s.puzzle);
      expect(r.values, s.values);
      for (var i = 0; i < 81; i++) {
        expect(r.notesMask(i), s.notesMask(i));
      }
      expect(r.mistakes, 1);
      expect(r.status, GameStatus.paused);
      expect(r.elapsed, const Duration(seconds: 90));
      expect(r.selectedCell, a);

      r.resume();
      expect(r.undo(), isTrue);
      expect(r.value(empties[1]), 0);
      expect(r.undo(), isTrue);
      expect(r.value(a), 0);
      expect(r.undo(), isTrue);
      expect(r.notesMask(empties[2]), 0);
    },
  );

  test('corrupt save is rejected', () {
    final json = s.toJson();
    json['values'] = '9' * 81;
    expect(() => GameSession.fromJson(json), throwsFormatException);
    final future = s.toJson()..['schema'] = 99;
    expect(() => GameSession.fromJson(future), throwsFormatException);
  });

  test('revision increments on every change', () {
    final r0 = s.revision;
    s.select(empties.first);
    s.input(sol[empties.first]);
    expect(s.revision, greaterThan(r0 + 1));
  });

  group('full-state undo/redo audit', () {
    test('undo restores values, notes of all affected cells and selection', () {
      s.fillAutoNotes();
      final c = empties.first;
      s.select(c);
      final before = s.snapshot();
      s.enterValue(c, sol[c]); // also auto-removes notes in up to 20 peers
      expect(s.snapshot().sameBoard(before), isFalse);
      s.select(empties.last); // selection change is not a command
      s.undo();
      expect(
        s.snapshot().sameBoard(before),
        isTrue,
        reason: 'values + all notes + selection restored',
      );
    });

    test('mistake counter is monotonic across undo (anti-exploit)', () {
      final c = empties.first;
      s.enterValue(c, wrongDigit(c));
      expect(s.mistakes, 1);
      s.undo();
      expect(s.value(c), 0);
      expect(s.mistakes, 1);
    });

    test('randomized action sequences: undo-all/redo-all/persistence', () {
      for (var seed = 1; seed <= 25; seed++) {
        final r = Rng(seed);
        final t = GameSession(
          classicPuzzle(),
          settings: const GameSettings(mistakeLimit: null),
          clock: clock.call,
        );
        final initial = t.snapshot();
        final history = <GameSnapshot>[initial];
        for (var step = 0; step < 300 && t.isActive; step++) {
          final cell = r.nextInt(81);
          final digit = r.nextInt(9) + 1;
          final before = t.snapshot();
          final mistakesBefore = t.mistakes;
          bool changed;
          switch (r.nextInt(7)) {
            case 0:
              t.select(cell);
              changed = false;
            case 1:
            case 2:
              final res = t.enterValue(
                cell,
                r.nextInt(3) == 0 ? sol[cell] : digit,
              );
              changed = res != EntryResult.ignored;
              if (t.isGiven(cell)) expect(res, EntryResult.ignored);
            case 3:
              changed = t.toggleNote(cell, digit);
            case 4:
              changed = t.erase(cell);
            case 5:
              changed = r.nextInt(4) == 0
                  ? t.fillAutoNotes()
                  : t.clearAllNotes();
            default:
              if (t.canUndo) {
                t.undo();
                history.removeLast();
                expect(
                  t.snapshot().values,
                  history.last.values,
                  reason: 'seed $seed step $step undo values',
                );
                expect(
                  t.snapshot().notes,
                  history.last.notes,
                  reason: 'seed $seed step $step undo notes',
                );
              }
              continue;
          }
          expect(t.mistakes, greaterThanOrEqualTo(mistakesBefore));
          for (var i = 0; i < 81; i++) {
            if (t.isGiven(i)) {
              expect(t.value(i), sol[i], reason: 'givens intact');
            }
            if (t.value(i) != 0) {
              expect(t.notesMask(i), 0, reason: 'no notes on values');
            }
          }
          if (changed) {
            history.add(t.snapshot());
          } else if (t.isActive) {
            expect(t.snapshot().values, before.values);
            expect(t.snapshot().notes, before.notes);
          }
          if (step % 37 == 0 && t.isActive) {
            final restored = GameSession.fromJson(
              jsonDecode(jsonEncode(t.toJson())) as Map<String, dynamic>,
              clock: clock.call,
            );
            expect(restored.snapshot().values, t.snapshot().values);
            expect(restored.snapshot().notes, t.snapshot().notes);
            expect(restored.mistakes, t.mistakes);
            expect(restored.status, GameStatus.paused);
            restored.resume();
            expect(restored.canUndo, t.canUndo);
            expect(restored.canRedo, t.canRedo);
            expect(
              (restored.toJson()['undo']! as List<Object?>).length,
              (t.toJson()['undo']! as List<Object?>).length,
            );
          }
        }
        if (!t.isActive) continue; // completed by chance: history frozen
        while (t.redo()) {} // re-apply trailing undos so redo stack is empty
        final finalSnap = t.snapshot();
        var undos = 0;
        while (t.undo()) {
          undos++;
        }
        expect(
          t.snapshot().values,
          initial.values,
          reason: 'seed $seed: undo-all returns to the start',
        );
        expect(t.snapshot().notes, initial.notes);
        while (t.redo()) {
          undos--;
        }
        expect(undos, 0);
        expect(t.snapshot().values, finalSnap.values);
        expect(t.snapshot().notes, finalSnap.notes);
      }
    });
  });

  group('invalid moves and completion', () {
    test(
      'invalid digits and cells throw; actions after completion are ignored',
      () {
        expect(() => s.enterValue(empties.first, 10), throwsRangeError);
        expect(() => s.toggleNote(empties.first, 0), throwsRangeError);
        expect(() => s.select(-1), throwsRangeError);
        for (final i in empties) {
          s.enterValue(i, sol[i]);
        }
        expect(s.status, GameStatus.completed);
        expect(s.enterValue(empties.first, 1), EntryResult.ignored);
        expect(s.erase(empties.first), isFalse);
        expect(s.fillAutoNotes(), isFalse);
        expect(s.undo(), isFalse);
        expect(s.requestHint(), isNull);
      },
    );

    test('completion is detected after correcting a wrong final entry', () {
      for (final i in empties.take(empties.length - 1)) {
        s.enterValue(i, sol[i]);
      }
      final last = empties.last;
      s.enterValue(last, wrongDigit(last));
      s.undo();
      s.enterValue(last, sol[last]);
      expect(s.status, GameStatus.completed);
    });

    test(
      'a save claiming "playing" is restored paused (timer never runs while closed)',
      () {
        final j = s.toJson()..['status'] = 'playing';
        final r = GameSession.fromJson(j, clock: clock.call);
        expect(r.status, GameStatus.paused);
      },
    );

    test(
      'timer persists across save/restore and keeps counting after resume',
      () {
        clock.advance(const Duration(seconds: 40));
        final saved =
            jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>;
        clock.advance(const Duration(hours: 3)); // app closed
        final r = GameSession.fromJson(saved, clock: clock.call);
        expect(r.elapsed, const Duration(seconds: 40));
        r.resume();
        clock.advance(const Duration(seconds: 20));
        expect(r.elapsed, const Duration(seconds: 60));
        r.pause();
        final again = GameSession.fromJson(
          jsonDecode(jsonEncode(r.toJson())) as Map<String, dynamic>,
          clock: clock.call,
        );
        expect(again.elapsed, const Duration(seconds: 60));
      },
    );

    test('restored completed game stays completed and read-only', () {
      for (final i in empties) {
        s.enterValue(i, sol[i]);
      }
      final r = GameSession.fromJson(
        jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>,
      );
      expect(r.status, GameStatus.completed);
      expect(r.enterValue(empties.first, 1), EntryResult.ignored);
    });

    test('malformed saves are rejected with FormatException', () {
      final shortNotes = s.toJson()..['notes'] = [0, 0];
      expect(() => GameSession.fromJson(shortNotes), throwsFormatException);
      final badSel = s.toJson()..['selected'] = 99;
      expect(() => GameSession.fromJson(badSel), throwsFormatException);
      final badStatus = s.toJson()..['status'] = 'nonsense';
      expect(() => GameSession.fromJson(badStatus), throwsFormatException);
      final badNotes = s.toJson()..['notes'] = List<Object>.filled(81, 'x');
      expect(() => GameSession.fromJson(badNotes), throwsFormatException);
      // History that would overwrite a given is rejected at load time.
      final badHistory = s.toJson()
        ..['undo'] = [
          {
            'k': 'setValue',
            'c': [
              [firstGiven, 0, 0, wrongDigit(firstGiven), 0],
            ],
          },
        ];
      expect(() => GameSession.fromJson(badHistory), throwsFormatException);
    });
  });

  group('counter semantics (decision D-08, approved 2026-12-11)', () {
    test('wrong entry -> undo: mistakes unchanged; redo does not recount', () {
      final c = empties.first;
      s.select(c);
      expect(s.enterValue(c, wrongDigit(c)), EntryResult.mistake);
      expect(s.mistakes, 1);
      expect(s.undo(), isTrue);
      expect(s.value(c), 0);
      expect(s.mistakes, 1, reason: 'undo never reverts the mistake counter');
      expect(s.redo(), isTrue);
      expect(s.value(c), wrongDigit(c));
      expect(s.mistakes, 1, reason: 'redo never increments the counter');
      expect(s.undo(), isTrue);
      expect(s.redo(), isTrue);
      expect(s.mistakes, 1);
    });

    test(
      'hint -> undo: hint counter unchanged; undo/redo never count hints',
      () {
        final c = empties.first;
        s.enterValue(c, sol[c]);
        expect(s.requestHint(), isNotNull);
        expect(s.hintsUsed, 1);
        expect(s.undo(), isTrue);
        expect(s.hintsUsed, 1);
        expect(s.redo(), isTrue);
        expect(s.hintsUsed, 1);
      },
    );

    test(
      'undo -> redo restores the exact snapshot (board, selection, counters)',
      () {
        s.fillAutoNotes();
        final c = empties[4];
        s.select(c);
        s.enterValue(c, wrongDigit(c)); // auto-removes notes in peers too
        s.requestHint();
        final after = s.snapshot();
        expect(s.undo(), isTrue);
        expect(s.snapshot() == after, isFalse);
        expect(s.redo(), isTrue);
        expect(
          s.snapshot(),
          after,
          reason: 'values, notes, selection, counters',
        );
      },
    );

    test(
      'save -> reopen: counters and board load exactly; undo still exact',
      () {
        s.fillAutoNotes();
        final a = empties[0];
        final b = empties[1];
        s.select(a);
        s.enterValue(a, sol[a]);
        s.enterValue(b, wrongDigit(b));
        s.requestHint();
        s.requestHint();
        s.toggleNote(empties[2], 1);
        final before = s.snapshot();

        final saved = jsonEncode(s.toJson());
        final r = GameSession.fromJson(
          jsonDecode(saved) as Map<String, dynamic>,
          clock: clock.call,
        );
        expect(r.status, GameStatus.paused);
        r.resume();
        expect(r.snapshot(), before);
        expect(r.mistakes, 1);
        expect(r.hintsUsed, 2);

        expect(r.undo(), isTrue); // undo the note toggle
        expect(r.undo(), isTrue); // undo the wrong entry
        expect(r.value(b), 0);
        expect(r.mistakes, 1);
        expect(r.hintsUsed, 2);
        expect(r.redo(), isTrue);
        expect(r.mistakes, 1);
      },
    );
  });
}
