import 'dart:convert';

import 'package:sudoku_core/sudoku_core.dart';
import 'package:test/test.dart';

final Puzzle easy = Generator()
    .generate(seed: 2026, difficulty: Difficulty.easy)
    .puzzle;

Map<String, Object?> puzzleJson() =>
    jsonDecode(jsonEncode(easy.toJson())) as Map<String, Object?>;

Map<String, dynamic> sessionJson(GameSession s) =>
    jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>;

String replaceAt(String s, int i, String ch) =>
    s.substring(0, i) + ch + s.substring(i + 1);

void main() {
  group('strict grid parsing (serialized data)', () {
    final canonical = formatGrid(easy.givens);

    test('accepts the canonical 81-char form', () {
      expect(parseGridStrict(canonical), easy.givens);
    });

    test('rejects wrong length', () {
      expect(
        () => parseGridStrict(canonical.substring(1)),
        throwsFormatException,
      );
      expect(() => parseGridStrict('$canonical.'), throwsFormatException);
      expect(() => parseGridStrict(''), throwsFormatException);
    });

    test('rejects 0, separators, whitespace and other characters', () {
      for (final bad in ['0', ' ', '|', '-', '+', 'a', 'x', '\n', '١', '#']) {
        expect(
          () => parseGridStrict(replaceAt(canonical, 40, bad)),
          throwsFormatException,
          reason: 'character "$bad" must be rejected',
        );
      }
    });

    test('never normalizes: a separator does not shift cells', () {
      final shifted =
          '${canonical.substring(0, 9)}|${canonical.substring(9, 80)}';
      expect(shifted.length, 81);
      expect(() => parseGridStrict(shifted), throwsFormatException);
    });
  });

  group('lenient parsing (user imports only)', () {
    test('accepts layout characters and alternative empty markers', () {
      final rows = [
        for (var r = 0; r < 9; r++)
          formatGrid(
            easy.givens.sublist(r * 9, r * 9 + 9),
          ).replaceAll('.', '0'),
      ];
      final pretty = rows
          .map(
            (r) =>
                '${r.substring(0, 3)} | ${r.substring(3, 6)} | '
                '${r.substring(6)}',
          )
          .join('\n------+-------+------\n');
      expect(parseGridLenient(pretty), easy.givens);
      expect(
        parseGridLenient(formatGrid(easy.givens).replaceAll('.', '_')),
        easy.givens,
      );
    });

    test('still rejects unknown characters and wrong cell counts', () {
      expect(
        () => parseGridLenient('${formatGrid(easy.givens)}x'),
        throwsFormatException,
      );
      expect(
        () => parseGridLenient(formatGrid(easy.givens).substring(3)),
        throwsFormatException,
      );
    });
  });

  group('Puzzle constructor integrity', () {
    Puzzle make({
      List<int>? givens,
      List<int>? solution,
      int score = 0,
      int seed = 0,
      int version = engineVersion,
    }) => Puzzle(
      givens: givens ?? easy.givens,
      solution: solution ?? easy.solution,
      difficulty: Difficulty.easy,
      score: score,
      hardest: null,
      seed: seed,
      version: version,
    );

    test('valid data is accepted', () {
      expect(make().id, easy.id);
    });

    test('wrong cell counts', () {
      expect(() => make(givens: easy.givens.sublist(1)), throwsArgumentError);
      expect(() => make(solution: [...easy.solution, 1]), throwsArgumentError);
    });

    test('values out of range', () {
      expect(
        () => make(givens: List.of(easy.givens)..[0] = 10),
        throwsArgumentError,
      );
      expect(
        () => make(givens: List.of(easy.givens)..[0] = -1),
        throwsArgumentError,
      );
      expect(
        () => make(solution: List.of(easy.solution)..[0] = 0),
        throwsArgumentError,
      );
    });

    test('invalid solution grids', () {
      // Swap two cells of one row: row stays valid, columns/boxes break.
      final swapped = List.of(easy.solution);
      final t = swapped[0];
      swapped[0] = swapped[4];
      swapped[4] = t;
      expect(isCompleteValidSolution(swapped), isFalse);
      expect(
        () => make(solution: swapped, givens: List.filled(81, 0)),
        throwsArgumentError,
      );
      final dup = List.of(easy.solution)..[1] = easy.solution[0];
      expect(
        () => make(solution: dup, givens: List.filled(81, 0)),
        throwsArgumentError,
      );
    });

    test('givens that contradict the solution', () {
      final g = List.of(easy.givens);
      final cell = g.indexWhere((v) => v != 0);
      g[cell] = easy.solution[cell] % 9 + 1;
      expect(() => make(givens: g), throwsArgumentError);
    });

    test('invalid metadata: score, seed, version', () {
      expect(() => make(score: -1), throwsArgumentError);
      expect(() => make(seed: -1), throwsArgumentError);
      expect(() => make(seed: 0x100000000), throwsArgumentError);
      expect(() => make(version: 2), throwsArgumentError);
      expect(() => make(version: engineVersion + 1), throwsArgumentError);
    });
  });

  group('Puzzle.fromJson tampering and malformed saves', () {
    test('round-trip with full verification for every level', () {
      for (final d in Difficulty.values) {
        final p = Generator().generate(seed: 31, difficulty: d).puzzle;
        final q = Puzzle.fromJson(
          jsonDecode(jsonEncode(p.toJson())) as Map<String, Object?>,
        );
        expect(q.id, p.id);
        expect(q.difficulty, d);
        expect(q.score, p.score);
        expect(q.hardest, p.hardest);
      }
    });

    void rejects(void Function(Map<String, Object?> j) mutate, String why) {
      final j = puzzleJson();
      mutate(j);
      expect(() => Puzzle.fromJson(j), throwsFormatException, reason: why);
    }

    test('unsupported engine versions are rejected explicitly', () {
      for (final v in [0, 1, 2, engineVersion + 1, 99]) {
        final j = puzzleJson()..['version'] = v;
        expect(
          () => Puzzle.fromJson(j),
          throwsA(
            isA<UnsupportedEngineVersion>().having(
              (e) => e.version,
              'version',
              v,
            ),
          ),
        );
      }
      rejects((j) => j.remove('version'), 'missing version');
      rejects((j) => j['version'] = '3', 'string version');
    });

    test('tampered or invalid metadata', () {
      rejects((j) => j['difficulty'] = Difficulty.master.code, 'difficulty');
      rejects((j) => j['difficulty'] = 'Q', 'unknown difficulty');
      rejects((j) => j['score'] = (j['score']! as int) + 1, 'score');
      rejects((j) => j['score'] = -5, 'negative score');
      rejects((j) => j['hardest'] = 'jellyfish', 'hardest');
      rejects((j) => j['hardest'] = 'notATechnique', 'unknown hardest');
      rejects((j) => j['hardest'] = 7, 'hardest type');
      rejects((j) => j['seed'] = -1, 'negative seed');
      rejects((j) => j['seed'] = 0x100000000, 'seed too large');
      rejects((j) => j['seed'] = 1.5, 'seed type');
      rejects((j) => j.remove('id'), 'missing id');
      rejects((j) => j.remove('hardest'), 'missing hardest key');
      rejects((j) => j['id'] = '0000000000000000', 'id mismatch');
    });

    test('corrupted grids', () {
      final g = formatGrid(easy.givens);
      final s = formatGrid(easy.solution);
      rejects((j) => j['givens'] = replaceAt(g, 10, 'x'), 'bad char');
      rejects((j) => j['givens'] = g.replaceAll('.', '0'), '0 not canonical');
      rejects((j) => j['givens'] = g.substring(1), 'length');
      rejects(
        (j) => j['solution'] = replaceAt(s, 0, '.'),
        'incomplete solution',
      );
      final swapped = s[4] + s.substring(1, 4) + s[0] + s.substring(5);
      rejects((j) => j['solution'] = swapped, 'invalid solution');
      final cell = easy.givens.indexWhere((v) => v != 0);
      final contradict = replaceAt(g, cell, '${easy.solution[cell] % 9 + 1}');
      rejects((j) {
        j['givens'] = contradict;
        j['id'] = puzzleIdFor(parseGridStrict(contradict));
      }, 'given contradicts solution (id recomputed)');
    });

    test('removing a given with a recomputed id is detected by re-grading', () {
      final g = List.of(easy.givens);
      final cell = g.indexWhere((v) => v != 0);
      g[cell] = 0;
      rejects((j) {
        j['givens'] = formatGrid(g);
        j['id'] = puzzleIdFor(g);
      }, 'grade or uniqueness must no longer match the stored metadata');
    });
  });

  group('GameSession restore: counters, durations, history', () {
    late GameSession s;
    setUp(() {
      s = GameSession(easy);
      final c = easy.givens.indexWhere((v) => v == 0);
      s.select(c);
      s.fillAutoNotes();
      s.enterValue(c, easy.solution[c]);
    });

    void rejects(void Function(Map<String, dynamic> j) mutate, String why) {
      final j = sessionJson(s);
      mutate(j);
      expect(() => GameSession.fromJson(j), throwsFormatException, reason: why);
    }

    test('baseline save restores', () {
      expect(GameSession.fromJson(sessionJson(s)).values, s.values);
    });

    test('negative or out-of-range counters and durations', () {
      rejects((j) => j['mistakes'] = -1, 'negative mistakes');
      rejects((j) => j['hintsUsed'] = -1, 'negative hints');
      rejects((j) => j['elapsedMs'] = -1, 'negative elapsed');
      rejects(
        (j) => j['elapsedMs'] = GameSession.maxElapsed.inMilliseconds + 1,
        'elapsed too large',
      );
      rejects((j) => j['mistakes'] = 3, 'limit reached but not failed');
      rejects((j) => j['mistakes'] = '1', 'counter type');
      rejects((j) => j.remove('hintsUsed'), 'missing counter');
    });

    test('inconsistent status and settings', () {
      rejects((j) => j['status'] = 'completed', 'completed on unsolved board');
      rejects((j) => j['status'] = 'failed', 'failed below the limit');
      rejects(
        (j) => (j['settings'] as Map<String, dynamic>)['mistakeLimit'] = 0,
        'limit 0',
      );
      rejects(
        (j) => (j['settings'] as Map<String, dynamic>)['mistakeLimit'] = -2,
        'limit < 0',
      );
      rejects(
        (j) => (j['settings'] as Map<String, dynamic>).remove('countMistakes'),
        'missing setting',
      );
      rejects((j) => j['inputMode'] = 'pen', 'unknown input mode');
      rejects((j) => j['schema'] = 0, 'schema 0');
      rejects((j) => j.remove('schema'), 'missing schema');
    });

    test('corrupted board data is rejected, not normalized', () {
      rejects(
        (j) => j['values'] = (j['values'] as String).substring(1),
        'short values',
      );
      rejects(
        (j) => j['values'] = replaceAt(j['values'] as String, 0, 'z'),
        'bad character',
      );
      rejects((j) {
        final n = List<Object?>.of(j['notes'] as List<dynamic>);
        n[0] = 0x200;
        j['notes'] = n;
      }, 'notes mask out of range');
      rejects((j) {
        final filled = easy.givens.indexWhere((v) => v != 0);
        final n = List<Object?>.of(j['notes'] as List<dynamic>);
        n[filled] = 1;
        j['notes'] = n;
      }, 'notes on a filled cell');
    });

    test('corrupted undo/redo history', () {
      rejects((j) => j['undo'] = 'nope', 'history type');
      rejects((j) => j['undo'] = [42], 'history entry type');
      rejects((j) {
        final u = (j['undo'] as List<dynamic>).cast<Map<String, dynamic>>();
        u.last['k'] = 'teleport';
      }, 'unknown command kind');
      rejects((j) {
        final u = (j['undo'] as List<dynamic>).cast<Map<String, dynamic>>();
        final change = List<Object?>.of(
          (u.last['c'] as List<dynamic>).first as List<dynamic>,
        );
        change[3] =
            (change[3]! as int) % 9 + 1; // after-value no longer matches
        (u.last['c'] as List<dynamic>)[0] = change;
      }, 'undo chain does not match the board');
      rejects((j) {
        j['redo'] = [
          {
            'k': 'setValue',
            'c': [
              [easy.givens.lastIndexWhere((v) => v == 0), 5, 0, 6, 0],
            ],
            'sb': null,
            'sa': null,
          },
        ];
      }, 'redo chain does not match the board');
      rejects((j) {
        final u = (j['undo'] as List<dynamic>).cast<Map<String, dynamic>>();
        u.last['sb'] = 81;
      }, 'history selection out of range');
    });

    test('a legitimately failed game restores as failed and read-only', () {
      final f = GameSession(easy);
      final open = [
        for (var i = 0; i < 81; i++)
          if (easy.givens[i] == 0) i,
      ];
      for (var k = 0; k < 3; k++) {
        f.enterValue(open[k], easy.solution[open[k]] % 9 + 1);
      }
      expect(f.status, GameStatus.failed);
      final r = GameSession.fromJson(sessionJson(f));
      expect(r.status, GameStatus.failed);
      expect(r.mistakes, 3);
      expect(
        r.enterValue(open[5], easy.solution[open[5]]),
        EntryResult.ignored,
      );
    });

    test('impossible terminal states are rejected', () {
      final f = GameSession(easy);
      final open = [
        for (var i = 0; i < 81; i++)
          if (easy.givens[i] == 0) i,
      ];
      for (var k = 0; k < 3; k++) {
        f.enterValue(open[k], easy.solution[open[k]] % 9 + 1);
      }
      final failed = sessionJson(f);
      // Failed status but the wrong entries were removed from the board.
      final cleaned = Map<String, dynamic>.of(failed)
        ..['values'] = formatGrid(easy.givens)
        ..['undo'] = <Object>[]
        ..['redo'] = <Object>[];
      expect(() => GameSession.fromJson(cleaned), throwsFormatException);
      // Completed status with the mistake limit reached.
      final done = GameSession(easy);
      for (final i in open) {
        done.enterValue(i, easy.solution[i]);
      }
      final j = sessionJson(done)..['mistakes'] = 3;
      expect(() => GameSession.fromJson(j), throwsFormatException);
    });

    test('history that would put notes on a filled cell is rejected', () {
      rejects((j) {
        final u = (j['undo'] as List<dynamic>).cast<Map<String, dynamic>>();
        final change = List<Object?>.of(
          (u.last['c'] as List<dynamic>).first as List<dynamic>,
        );
        change[1] = easy.solution[change[0]! as int]; // before value
        change[2] = 1; // before notes on that value
        (u.last['c'] as List<dynamic>)[0] = change;
      }, 'undo would restore notes on a filled cell');
    });

    test('a consistent history survives and still undoes exactly', () {
      final r = GameSession.fromJson(sessionJson(s))..resume();
      final before = r.snapshot();
      expect(r.undo(), isTrue);
      expect(r.redo(), isTrue);
      expect(r.snapshot(), before);
    });
  });

  group('generator time budget (cooperative cancellation)', () {
    test('overrun past the limit stays small', () {
      // Python oracle measurement: max 3.4 ms over 1,347 timed-out calls
      // (reports/budget_report.json). CI bound is generous for JIT warm-up.
      const bound = Duration(milliseconds: 100);
      var timedOut = 0;
      for (final d in [Difficulty.hard, Difficulty.expert, Difficulty.master]) {
        for (final ms in [1, 5, 20]) {
          for (var k = 0; k < 5; k++) {
            final limit = Duration(milliseconds: ms);
            try {
              Generator(
                timeLimit: limit,
              ).generate(seed: 900 + k, difficulty: d);
            } on GenerationFailure catch (e) {
              expect(e.metrics.timedOut, isTrue);
              expect(
                e.metrics.elapsed - limit,
                lessThan(bound),
                reason: '${d.name} ${ms}ms k=$k',
              );
              timedOut++;
            }
          }
        }
      }
      expect(timedOut, greaterThan(0));
    });

    test('solver and grader honour cancellation directly', () {
      // Poll happens every solverCancelPollInterval nodes: start just below it.
      final solver = Solver()
        ..nodes = solverCancelPollInterval - 1
        ..cancel = () => true;
      expect(
        () => solver.countSolutions(List<int>.filled(81, 0)),
        throwsA(isA<OperationCancelled>()),
      );
      expect(
        () => grade(easy.givens, cancel: () => true),
        throwsA(isA<OperationCancelled>()),
      );
    });

    test('a generous limit never changes the result', () {
      for (final d in Difficulty.values) {
        final a = Generator(
          timeLimit: const Duration(minutes: 5),
        ).generate(seed: 12, difficulty: d).puzzle;
        final b = Generator().generate(seed: 12, difficulty: d).puzzle;
        expect(a.id, b.id);
      }
    });
  });
}
