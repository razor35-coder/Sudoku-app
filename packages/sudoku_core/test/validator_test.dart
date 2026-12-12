import 'package:sudoku_core/sudoku_core.dart';
import 'package:test/test.dart';

const classic =
    '53..7....6..195....98....6.8...6...34..8.3..17...2...6.6....28....419..5....8..79';
const classicSolution =
    '534678912672195348198342567859761423426853791713924856961537284287419635345286179';

void main() {
  const v = PuzzleValidator();

  test('unique puzzle returns its solution', () {
    final r = v.validate(parseGridStrict(classic));
    expect(r.status, ValidationStatus.unique);
    expect(r.isValidPuzzle, isTrue);
    expect(formatGrid(r.solution!), classicSolution);
  });

  test('complete valid grid is unique with zero empties', () {
    final r = v.validate(parseGridStrict(classicSolution));
    expect(r.status, ValidationStatus.unique);
  });

  test('empty grid and too-few-clue grids have multiple solutions', () {
    expect(
      v.validate(List<int>.filled(81, 0)).status,
      ValidationStatus.multiple,
    );
    final one = List<int>.filled(81, 0)..[40] = 5;
    expect(v.validate(one).status, ValidationStatus.multiple);
  });

  test('wrong length and bad values are rejected', () {
    expect(v.validate(const []).status, ValidationStatus.wrongLength);
    expect(
      v.validate(List<int>.filled(80, 0)).status,
      ValidationStatus.wrongLength,
    );
    expect(
      v.validate(List<int>.filled(82, 0)).status,
      ValidationStatus.wrongLength,
    );
    expect(
      v.validate(List<int>.filled(81, 0)..[3] = 10).status,
      ValidationStatus.badValue,
    );
    expect(
      v.validate(List<int>.filled(81, 0)..[3] = -1).status,
      ValidationStatus.badValue,
    );
  });

  test('row, column and box duplicates report the involved cells', () {
    final row = List<int>.filled(81, 0)
      ..[0] = 4
      ..[8] = 4;
    expect(v.validate(row).conflictCells, [0, 8]);
    final col = List<int>.filled(81, 0)
      ..[1] = 7
      ..[73] = 7;
    expect(v.validate(col).conflictCells, [1, 73]);
    final box = List<int>.filled(81, 0)
      ..[0] = 2
      ..[20] = 2;
    final r = v.validate(box);
    expect(r.status, ValidationStatus.conflict);
    expect(r.conflictCells, [0, 20]);
    final full = parseGridStrict(classicSolution)
      ..[0] = 3; // breaks a full grid
    expect(v.validate(full).status, ValidationStatus.conflict);
  });

  test('unsolvable grid without direct duplicates', () {
    final g = List<int>.filled(81, 0);
    for (var c = 0; c < 8; c++) {
      g[c] = c + 1; // row 1 = 1..8, cell r1c9 must be 9
    }
    g[17] = 9; // but 9 sits in column 9 (r2c9)
    expect(v.validate(g).status, ValidationStatus.unsolvable);
  });

  test('hostile input is bounded by the node budget', () {
    const tight = PuzzleValidator(nodeLimit: 10);
    expect(
      tight.validate(List<int>.filled(81, 0)).status,
      ValidationStatus.budgetExceeded,
    );
    expect(
      () => Solver().countSolutions(List<int>.filled(81, 0), nodeLimit: 10),
      throwsA(isA<SolverBudgetExceeded>()),
    );
  });

  test('validator agrees with generator output for every level', () {
    for (final d in Difficulty.values) {
      final p = Generator().generate(seed: 99, difficulty: d).puzzle;
      final r = v.validate(p.givens);
      expect(r.status, ValidationStatus.unique);
      expect(r.solution, p.solution);
    }
  });

  test('generator time limit aborts with timedOut metrics', () {
    final mon = InMemoryGenerationMonitor();
    expect(
      () => Generator(
        timeLimit: Duration.zero,
        monitor: mon,
      ).generate(seed: 1, difficulty: Difficulty.master),
      throwsA(
        isA<GenerationFailure>().having(
          (f) => f.metrics.timedOut,
          'timedOut',
          isTrue,
        ),
      ),
    );
    expect(mon.summary()['master']!['timeouts'], 1);
    // A generous limit does not change the deterministic result.
    final a = Generator(
      timeLimit: const Duration(minutes: 5),
    ).generate(seed: 5, difficulty: Difficulty.hard).puzzle;
    final b = Generator().generate(seed: 5, difficulty: Difficulty.hard).puzzle;
    expect(a.id, b.id);
  });
}
