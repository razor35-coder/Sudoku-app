import 'package:sudoku_core/sudoku_core.dart';
import 'package:sudoku_core/src/engine/techniques.dart'
    show findFish, findHiddenSubset;
import 'package:test/test.dart';

import 'fixtures.g.dart';

const engine = HintEngine();

/// Verifies one hint against the board it was computed for.
void checkHint(Hint h, List<int> givens, List<int> solution, List<int> values) {
  final board = CandidateBoard(values);
  expect(h.explanation, isNotEmpty);
  switch (h.kind) {
    case HintKind.incorrectEntry:
      expect(values[h.cell], isNot(0));
      expect(values[h.cell], isNot(solution[h.cell]));
      expect(givens[h.cell], 0, reason: 'givens are never wrong');
    case HintKind.incorrectNotes:
      expect(values[h.cell], 0);
    case HintKind.placement:
      expect(givens[h.cell], 0);
      expect(values[h.cell], 0, reason: 'targets an empty cell');
      expect(h.digit, solution[h.cell], reason: 'correct digit');
      expect(
        (board.cands[h.cell] >> (h.digit! - 1)) & 1,
        1,
        reason: 'digit is a current candidate',
      );
      expect(h.explanation, contains(cellName(h.cell)));
      expect(h.explanation, contains('${h.digit}'));
    case HintKind.elimination:
      expect(h.eliminations, isNotEmpty);
      for (final e in h.eliminations) {
        expect(values[e.cell], 0);
        expect(
          e.digit,
          isNot(solution[e.cell]),
          reason: 'never eliminates the solution',
        );
        expect(
          (board.cands[e.cell] >> (e.digit - 1)) & 1,
          1,
          reason: 'eliminated digit is a current candidate',
        );
        // Independent refutation: placing it must make the puzzle unsolvable.
        final trial = List<int>.of(values)..[e.cell] = e.digit;
        expect(Solver().countSolutions(trial, limit: 1), 0);
      }
      expect(h.leadsTo, isNotNull);
      expect(h.leadsTo!.digit, solution[h.leadsTo!.cell]);
      expect(values[h.leadsTo!.cell], 0);
      expect(h.stepsToPlacement, greaterThan(0));
    case HintKind.reveal:
      expect(values[h.cell], 0);
      expect(h.digit, solution[h.cell]);
  }
}

/// Plays a puzzle using only hints; returns the oracle-format trace.
String playTrace(List<int> givens) {
  final solution = Solver().solve(givens)!;
  final values = List<int>.of(givens);
  final out = <String>[];
  while (values.contains(0)) {
    final h = engine.next(solution: solution, values: values)!;
    checkHint(h, givens, solution, values);
    if (h.kind == HintKind.reveal) {
      out.add('R${h.cell}:${h.digit}');
      values[h.cell] = h.digit!;
    } else {
      final t = h.leadsTo!;
      out.add('${h.technique!.name}@${t.cell}:${t.digit}');
      values[t.cell] = t.digit;
    }
  }
  expect(values, solution);
  return out.join(' ');
}

void main() {
  group('hint play-through matches the oracle trace', () {
    for (final entry in hintTraces.entries) {
      test(entry.key.substring(0, 20), () {
        expect(playTrace(parseGridStrict(entry.key)), entry.value);
      });
    }
  });

  test('solved board returns null', () {
    final p = Generator().generate(seed: 3, difficulty: Difficulty.easy).puzzle;
    expect(engine.next(solution: p.solution, values: p.solution), isNull);
  });

  test('incorrect entry is reported before anything else', () {
    final p = Generator().generate(seed: 3, difficulty: Difficulty.easy).puzzle;
    final values = List<int>.of(p.givens);
    final empties = [
      for (var i = 0; i < 81; i++)
        if (values[i] == 0) i,
    ];
    final bad = empties[5];
    values[bad] = p.solution[bad] % 9 + 1;
    final notes = List<int>.filled(81, 0)
      ..[empties[0]] = 1; // also wrong notes?
    final h = engine.next(solution: p.solution, values: values, notes: notes)!;
    expect(h.kind, HintKind.incorrectEntry);
    expect(h.cell, bad);
    checkHint(h, p.givens, p.solution, values);
  });

  test('notes missing the solution digit are reported', () {
    final p = Generator()
        .generate(seed: 4, difficulty: Difficulty.medium)
        .puzzle;
    final c = [
      for (var i = 0; i < 81; i++)
        if (p.givens[i] == 0) i,
    ][3];
    final notes = List<int>.filled(81, 0)
      ..[c] = allDigits & ~(1 << (p.solution[c] - 1));
    final h = engine.next(
      solution: p.solution,
      values: p.givens,
      notes: notes,
    )!;
    expect(h.kind, HintKind.incorrectNotes);
    expect(h.cell, c);
    // Correct notes do not trigger it.
    notes[c] = allDigits;
    expect(
      engine.next(solution: p.solution, values: p.givens, notes: notes)!.kind,
      isNot(HintKind.incorrectNotes),
    );
  });

  test('every level can be completed with hints alone and no reveal', () {
    for (final d in Difficulty.values) {
      for (final seed in const [11, 12]) {
        final p = Generator().generate(seed: seed, difficulty: d).puzzle;
        expect(playTrace(p.givens), isNot(contains('R')));
      }
    }
  });

  group('each technique explained independently', () {
    for (final entry in techniqueFixtures.entries) {
      test(entry.key, () {
        final t = Technique.values.byName(entry.key);
        final givens = parseGridStrict(entry.value);
        final solution = Solver().solve(givens)!;
        final b = CandidateBoard(givens);
        var seen = false;
        while (!b.isSolved) {
          final step = nextStep(b)!;
          if (step.technique == t) {
            seen = true;
            final text = engine.explainStep(step, b);
            expect(text, isNotEmpty);
            final p = step.placement;
            if (p != null) {
              expect(p.digit, solution[p.cell]);
              expect(text, contains(cellName(p.cell)));
            }
            for (final e in step.eliminations) {
              expect(e.digit, isNot(solution[e.cell]));
              expect(
                text,
                contains(cellName(e.cell)),
                reason: 'explanation names every affected cell',
              );
            }
          }
          b.apply(step);
        }
        expect(seen, isTrue);
      });
    }

    test('hidden quad and jellyfish (constructed boards)', () {
      final hq = CandidateBoard(List<int>.filled(81, 0));
      for (var i = 4; i < 9; i++) {
        hq.cands[i] &= ~0xF;
      }
      final s1 = findHiddenSubset(hq, 4)!;
      expect(engine.explainStep(s1, hq), contains('Hidden quad'));
      expect(engine.explainStep(s1, hq), contains('1, 2, 3, 4'));

      final jf = CandidateBoard(List<int>.filled(81, 0));
      for (var r = 0; r < 4; r++) {
        for (var c = 4; c < 9; c++) {
          jf.cands[r * 9 + c] &= ~1;
        }
      }
      final s2 = findFish(jf, 4)!;
      final text = engine.explainStep(s2, jf);
      expect(text, contains('Jellyfish'));
      expect(text, contains('rows 1, 2, 3, 4'));
      expect(text, contains('columns 1, 2, 3, 4'));
    });
  });

  test('GameSession.requestHint counts hints and never mutates the board', () {
    final p = Generator().generate(seed: 8, difficulty: Difficulty.hard).puzzle;
    final s = GameSession(p);
    final before = s.snapshot();
    final h = s.requestHint()!;
    expect(s.hintsUsed, 1);
    expect(s.snapshot().sameBoard(before), isTrue);
    checkHint(h, p.givens, p.solution, s.values);
  });
}
