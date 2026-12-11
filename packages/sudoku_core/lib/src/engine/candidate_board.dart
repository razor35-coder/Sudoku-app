/// Candidate-tracking board used by the logical grader and hint system.
library;

import 'geometry.dart';
import 'technique.dart';

class CandidateBoard {
  /// Builds a board from [givens] (81 values, 0 = empty) with full candidates.
  CandidateBoard(List<int> givens)
      : values = List<int>.of(givens),
        cands = List<int>.filled(cellCount, 0) {
    if (givens.length != cellCount) {
      throw ArgumentError.value(givens.length, 'givens.length', 'must be 81');
    }
    for (var i = 0; i < cellCount; i++) {
      if (values[i] != 0) continue;
      var used = 0;
      for (final p in peers[i]) {
        final v = values[p];
        if (v != 0) used |= 1 << (v - 1);
      }
      cands[i] = ~used & allDigits;
    }
  }

  /// Placed digits (0 = empty).
  final List<int> values;

  /// Candidate masks of empty cells (0 for filled cells).
  final List<int> cands;

  bool isEmpty(int i) => values[i] == 0;

  bool has(int i, int bit) => values[i] == 0 && (cands[i] & bit) != 0;

  void place(int i, int d) {
    values[i] = d;
    cands[i] = 0;
    final keep = ~(1 << (d - 1));
    for (final p in peers[i]) {
      cands[p] &= keep;
    }
  }

  void apply(SolveStep step) {
    final p = step.placement;
    if (p != null) place(p.cell, p.digit);
    for (final e in step.eliminations) {
      cands[e.cell] &= ~(1 << (e.digit - 1));
    }
  }

  bool get isSolved {
    for (final v in values) {
      if (v == 0) return false;
    }
    return true;
  }

  /// True when some empty cell has no candidate left.
  bool get isBroken {
    for (var i = 0; i < cellCount; i++) {
      if (values[i] == 0 && cands[i] == 0) return true;
    }
    return false;
  }
}
