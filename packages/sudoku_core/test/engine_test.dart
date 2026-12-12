import 'package:sudoku_core/sudoku_core.dart';
import 'package:sudoku_core/src/engine/techniques.dart'
    show findFish, findHiddenSubset;
import 'package:test/test.dart';

import 'fixtures.g.dart';

const classic =
    '53..7....6..195....98....6.8...6...34..8.3..17...2...6.6....28....419..5....8..79';
const classicSolution =
    '534678912672195348198342567859761423426853791713924856961537284287419635345286179';

bool isValidSolution(List<int> g) {
  for (final u in units) {
    final seen = <int>{for (final i in u) g[i]};
    if (seen.length != 9 || seen.contains(0)) return false;
  }
  return true;
}

void main() {
  group('geometry', () {
    test('27 units of 9 distinct cells, 20 peers each', () {
      expect(units, hasLength(27));
      for (final u in units) {
        expect(u.toSet(), hasLength(9));
      }
      for (var i = 0; i < cellCount; i++) {
        expect(peers[i], hasLength(20));
        expect(peers[i], isNot(contains(i)));
        for (final p in peers[i]) {
          expect(peers[p], contains(i), reason: 'peer relation is symmetric');
        }
      }
    });

    test('popcount and digitsOf', () {
      expect(popcount(0), 0);
      expect(popcount(allDigits), 9);
      expect(digitsOf(0x105), [1, 3, 9]);
    });
  });

  group('rng', () {
    test('xoshiro128** streams match reference implementation', () {
      final r = Rng(42);
      expect([for (var i = 0; i < 5; i++) r.nextUint32()], rngSeed42);
      final a = Rng.forAttempt(7, 3);
      expect([for (var i = 0; i < 3; i++) a.nextUint32()], rngAttempt7x3);
    });

    test('REG-001: shifted attempt streams never coincide', () {
      // Pre-fix, seeds differing by 0x9E3779B9 shared attempt streams
      // shifted by one attempt and produced duplicate puzzles.
      final r = Rng(2026);
      final states = <String>{};
      for (var i = 0; i < 5000; i++) {
        final s = r.nextUint32();
        final att = r.nextInt(400);
        final a = Rng.forAttempt(s, att + 1);
        final b = Rng.forAttempt((s + 0x9E3779B9) & 0xFFFFFFFF, att);
        expect([
          a.nextUint32(),
          a.nextUint32(),
        ], isNot([b.nextUint32(), b.nextUint32()]));
        expect(states.add(Rng.forAttempt(s, att).state.join(',')), isTrue);
      }
    });

    test('fmix32 is a bijection on a sample', () {
      final seen = <int>{for (var x = 0; x < 100000; x++) fmix32(x * 7919)};
      expect(seen, hasLength(100000));
    });

    test('deriveSeed matches reference implementation', () {
      expect([for (var i = 0; i < 3; i++) deriveSeed(7, i)], deriveSeed7);
    });

    test('nextInt stays in range and shuffle is a permutation', () {
      final r = Rng(7);
      for (var i = 0; i < 10000; i++) {
        final v = r.nextInt(9);
        expect(v, inInclusiveRange(0, 8));
      }
      final list = List<int>.generate(50, (i) => i);
      r.shuffle(list);
      expect(list.toSet(), hasLength(50));
    });
  });

  group('solver', () {
    test('solves a classic puzzle uniquely', () {
      final s = Solver();
      final g = parseGridStrict(classic);
      expect(formatGrid(s.solve(g)!), classicSolution);
      expect(s.countSolutions(g), 1);
      expect(s.hasUniqueSolution(g), isTrue);
      expect(s.nodes, greaterThan(0));
    });

    test('detects contradictions and multiple solutions', () {
      final s = Solver();
      final dup = parseGridStrict(classic);
      dup[2] = 5; // second 5 in row 1
      expect(s.countSolutions(dup), 0);
      expect(s.solve(dup), isNull);
      expect(s.countSolutions(List<int>.filled(81, 0)), 2);
      expect(s.countSolutions(List<int>.filled(81, 0), limit: 5), 5);
    });

    test('solves a hard benchmark (17-clue) puzzle', () {
      final s = Solver();
      const p17 =
          '.......1.4.........2...........5.4.7..8...3....1.9....3..4..2...5.1........8.6...';
      final sol = s.solve(parseGridStrict(p17));
      expect(sol, isNotNull);
      expect(isValidSolution(sol!), isTrue);
      expect(s.countSolutions(parseGridStrict(p17)), 1);
    });

    test('randomSolution produces valid grids and is seed-deterministic', () {
      final a = Solver().randomSolution(Rng(123));
      final b = Solver().randomSolution(Rng(123));
      final c = Solver().randomSolution(Rng(124));
      expect(isValidSolution(a), isTrue);
      expect(a, b);
      expect(a, isNot(c));
    });

    test('rejects malformed input', () {
      expect(() => Solver().countSolutions([1, 2, 3]), throwsArgumentError);
      final bad = List<int>.filled(81, 0)..[0] = 10;
      expect(() => Solver().countSolutions(bad), throwsArgumentError);
    });
  });

  group('grader', () {
    test('classic puzzle is singles-only', () {
      final g = grade(
        parseGridStrict(classic),
        solution: parseGridStrict(classicSolution),
      );
      expect(g.solved, isTrue);
      expect(g.maxTier, 0);
      expect(g.score, 204);
      expect(g.steps, hasLength(51));
    });

    for (final entry in techniqueFixtures.entries) {
      test('fixture exercises ${entry.key} soundly', () {
        final givens = parseGridStrict(entry.value);
        final sol = Solver().solve(givens)!;
        final g = grade(givens, solution: sol); // throws on unsound step
        expect(g.solved, isTrue);
        expect(g.counts[Technique.values.byName(entry.key)], greaterThan(0));
      });
    }

    test('hidden quad finder on constructed candidates', () {
      final b = CandidateBoard(List<int>.filled(81, 0));
      for (var i = 4; i < 9; i++) {
        b.cands[i] &= ~0xF; // digits 1-4 confined to r1c1..r1c4
      }
      final step = findHiddenSubset(b, 4)!;
      expect(step.technique, Technique.hiddenQuad);
      expect(step.eliminations, hasLength(20));
      expect(step.eliminations.map((e) => e.cell).toSet(), {0, 1, 2, 3});
      expect(step.eliminations.map((e) => e.digit).toSet(), {5, 6, 7, 8, 9});
      expect(
        nextStep(b)!.technique,
        Technique.hiddenQuad,
        reason: 'no easier technique applies',
      );
    });

    test('jellyfish finder on constructed candidates', () {
      final b = CandidateBoard(List<int>.filled(81, 0));
      for (var r = 0; r < 4; r++) {
        for (var c = 4; c < 9; c++) {
          b.cands[r * 9 + c] &= ~1; // digit 1 in rows 1-4 confined to cols 1-4
        }
      }
      expect(findFish(b, 2), isNull);
      expect(findFish(b, 3), isNull);
      final step = findFish(b, 4)!;
      expect(step.technique, Technique.jellyfish);
      expect(step.eliminations, hasLength(20));
      expect(step.eliminations.every((e) => e.digit == 1), isTrue);
      expect(
        step.eliminations.every((e) => e.cell ~/ 9 >= 4 && e.cell % 9 < 4),
        isTrue,
      );
    });

    test('maxTier caps the technique set', () {
      final givens = parseGridStrict(techniqueFixtures['skyscraper']!);
      final capped = grade(givens, maxTier: 0);
      final full = grade(givens);
      expect(full.solved, isTrue);
      expect(capped.solved, isFalse);
    });
  });

  group('difficulty', () {
    test('codes round-trip', () {
      for (final d in Difficulty.values) {
        expect(Difficulty.fromCode(d.code), d);
      }
      expect(() => Difficulty.fromCode('?'), throwsArgumentError);
    });
  });

  group('puzzle', () {
    test('id is a stable content hash and JSON round-trips', () {
      final givens = parseGridStrict(classic);
      expect(puzzleIdFor(givens), '91e2a8ab9620332d');
      final p = Puzzle(
        givens: givens,
        solution: parseGridStrict(classicSolution),
        difficulty: Difficulty.easy,
        score: 204,
        hardest: Technique.nakedSingle,
        seed: 0,
      );
      // Hand-made metadata (not engine-graded): skip re-grade verification.
      final q = Puzzle.fromJson(p.toJson(), verify: false);
      expect(q, p);
      expect(q.givens, p.givens);
      expect(q.difficulty, Difficulty.easy);
      expect(p.displayId, 'E-91E2A8AB');
      expect(p.givensCount, 30);
    });

    test('tampered JSON is rejected', () {
      final p = Puzzle(
        givens: parseGridStrict(classic),
        solution: parseGridStrict(classicSolution),
        difficulty: Difficulty.easy,
        score: 0,
        hardest: null,
        seed: 0,
      );
      final j = p.toJson()..['id'] = '0000000000000000';
      expect(() => Puzzle.fromJson(j), throwsFormatException);
    });
  });
}
