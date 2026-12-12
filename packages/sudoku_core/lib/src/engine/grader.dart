/// Logical grader: solves a puzzle using only human techniques, always
/// applying the easiest available deduction, and records the path.
library;

import 'budget.dart';
import 'candidate_board.dart';
import 'technique.dart';
import 'techniques.dart';

class Grade {
  /// Whether the technique set solved the puzzle without guessing.
  bool solved = false;

  /// Sum of technique scores along the path.
  int score = 0;

  /// Highest tier used (-1 when no step was needed).
  int maxTier = -1;

  /// Hardest technique used (highest tier, then highest score).
  Technique? hardest;

  /// Applied steps in order.
  final List<SolveStep> steps = <SolveStep>[];

  /// Usage count per technique.
  final Map<Technique, int> counts = <Technique, int>{};

  int tierCount(int tier) {
    var n = 0;
    counts.forEach((t, c) {
      if (t.tier == tier) n += c;
    });
    return n;
  }

  @override
  String toString() =>
      'Grade(solved: $solved, score: $score, maxTier: $maxTier, '
      'hardest: ${hardest?.name})';
}

/// Thrown when a technique produces a contradiction or a deduction that
/// disagrees with a known solution (indicates an engine bug).
class GraderInvariantError extends Error {
  GraderInvariantError(this.message);
  final String message;
  @override
  String toString() => 'GraderInvariantError: $message';
}

/// Returns the next deduction (easiest first) or null when stuck.
/// With [cancel], the check runs before every technique finder and throws
/// [OperationCancelled]; the longest uninterruptible unit is one finder call.
SolveStep? nextStep(
  CandidateBoard b, {
  int maxTier = Technique.maxTier,
  CancellationCheck? cancel,
}) {
  for (final (tier, finder) in finders) {
    if (tier > maxTier) break;
    if (cancel != null && cancel()) throw const OperationCancelled();
    final step = finder(b);
    if (step != null) return step;
  }
  return null;
}

/// Grades [givens]. Techniques above [maxTier] are not attempted. When
/// [solution] is provided every deduction is verified against it.
Grade grade(
  List<int> givens, {
  int maxTier = Technique.maxTier,
  List<int>? solution,
  CancellationCheck? cancel,
}) {
  final b = CandidateBoard(givens);
  final g = Grade();
  while (!b.isSolved) {
    if (b.isBroken) {
      throw GraderInvariantError('contradiction reached');
    }
    final step = nextStep(b, maxTier: maxTier, cancel: cancel);
    if (step == null) return g;
    if (solution != null) {
      final p = step.placement;
      if (p != null && solution[p.cell] != p.digit) {
        throw GraderInvariantError('${step.technique.name} wrong placement $p');
      }
      for (final e in step.eliminations) {
        if (solution[e.cell] == e.digit) {
          throw GraderInvariantError(
            '${step.technique.name} eliminated solution $e',
          );
        }
      }
    }
    b.apply(step);
    final t = step.technique;
    g.steps.add(step);
    g.counts[t] = (g.counts[t] ?? 0) + 1;
    g.score += t.score;
    final h = g.hardest;
    if (t.tier > g.maxTier ||
        (t.tier == g.maxTier && h != null && t.score > h.score)) {
      g.maxTier = t.tier;
      g.hardest = t;
    }
  }
  g.solved = true;
  return g;
}
