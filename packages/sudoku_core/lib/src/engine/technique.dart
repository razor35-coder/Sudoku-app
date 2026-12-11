/// Human solving techniques recognised by the logical grader, with their
/// difficulty tier and score weight.
///
/// Tier semantics:
///   0 – singles
///   1 – intersections and pairs
///   2 – triples, quads and X-Wing
///   3 – single-digit patterns, wings and larger fish
///
/// Enum order is the evaluation order used by the grader and MUST stay in sync
/// with `FINDERS` in qa_reference/sudoku_ref.py.
library;

enum Technique {
  fullHouse(0, 4),
  nakedSingle(0, 4),
  hiddenSingle(0, 14),
  lockedPointing(1, 50),
  lockedClaiming(1, 50),
  nakedPair(1, 60),
  hiddenPair(1, 70),
  nakedTriple(2, 80),
  xWing(2, 100),
  hiddenTriple(2, 100),
  nakedQuad(2, 120),
  hiddenQuad(2, 150),
  skyscraper(3, 130),
  twoStringKite(3, 150),
  xyWing(3, 160),
  swordfish(3, 160),
  xyzWing(3, 180),
  jellyfish(3, 200);

  const Technique(this.tier, this.score);

  /// Difficulty tier (0..3).
  final int tier;

  /// Score weight added to the puzzle score each time the step is applied.
  final int score;

  /// Highest tier the grader knows.
  static const int maxTier = 3;
}

/// A (cell, digit) pair.
class CellDigit {
  const CellDigit(this.cell, this.digit);

  final int cell;
  final int digit;

  @override
  bool operator ==(Object other) =>
      other is CellDigit && other.cell == cell && other.digit == digit;

  @override
  int get hashCode => cell * 16 + digit;

  @override
  String toString() => 'r${cell ~/ 9 + 1}c${cell % 9 + 1}=$digit';
}

/// One logical deduction: either a placement or a set of eliminations.
class SolveStep {
  const SolveStep.place(
    this.technique,
    CellDigit p, {
    this.pattern = const [],
    this.unit,
  })  : placement = p,
        eliminations = const [];

  const SolveStep.eliminate(
    this.technique,
    this.eliminations, {
    this.pattern = const [],
    this.unit,
  }) : placement = null;

  final Technique technique;
  final CellDigit? placement;
  final List<CellDigit> eliminations;

  /// Cells forming the pattern (for hint highlighting). May be empty.
  final List<int> pattern;

  /// Unit (0-8 rows, 9-17 columns, 18-26 boxes) the deduction is based on,
  /// for single-unit techniques; null otherwise.
  final int? unit;

  @override
  String toString() =>
      '${technique.name}: ${placement ?? eliminations.join(',')}';
}
