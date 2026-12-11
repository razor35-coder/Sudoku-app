/// Six player-facing difficulty levels and the data-calibrated rules that map
/// a logical grade to a level. See docs/architecture/DIFFICULTY_MODEL.md.
library;

import 'grader.dart';
import 'technique.dart';

enum Difficulty {
  beginner(code: 'B', digTier: 0, minGivens: 40, maxGivens: 46),
  easy(code: 'E', digTier: 0, minGivens: 32, maxGivens: 39),
  medium(code: 'M', digTier: 0),
  hard(code: 'H', digTier: 2),
  expert(code: 'X', digTier: 3),
  master(code: 'Z', digTier: 3);

  const Difficulty({
    required this.code,
    required this.digTier,
    this.minGivens = 0,
    this.maxGivens = 0,
  });

  /// One-letter code used in display IDs and storage.
  final String code;

  /// Highest technique tier allowed while removing clues.
  final int digTier;

  /// Inclusive bounds on the given count targeted while digging.
  /// `maxGivens == 0` means "dig to a minimal puzzle".
  final int minGivens;
  final int maxGivens;

  static Difficulty fromCode(String code) =>
      values.firstWhere((d) => d.code == code,
          orElse: () => throw ArgumentError.value(code, 'code'));
}

/// Thresholds (engine v3), calibrated on measured distributions; see
/// docs/architecture/DIFFICULTY_MODEL.md. Every level has a technique
/// requirement; singles-only levels also need a score band and a given band.
const int beginnerMinGivens = 40;
const int easyMaxGivens = 39;
const int mediumMaxGivens = 31;

/// Hidden-single steps required on the easiest solving path.
const int easyMinHiddenSingles = 1;
const int mediumMinHiddenSingles = 5;

/// Technique-weighted score bands for singles-only levels (non-overlapping:
/// Beginner < 175 <= Easy < 300 <= Medium).
const int beginnerMaxScore = 175; // exclusive
const int easyMaxScore = 300; // exclusive
const int mediumMinScore = 300;

/// Master puzzles need at least this many tier-3 steps ...
const int masterMinTier3Steps = 2;

/// ... or at least this total score.
const int masterMinScore = 1000;

/// Maps a grade to a level. Returns null for puzzles that the technique set
/// cannot solve (never shipped: "no guessing" guarantee) and for singles-only
/// puzzles that fit no level (the generator retries).
Difficulty? classify(Grade g, int givensCount) {
  if (!g.solved) return null;
  final t = g.maxTier;
  if (t <= 0) {
    final hs = g.counts[Technique.hiddenSingle] ?? 0;
    final sc = g.score;
    if (hs >= mediumMinHiddenSingles &&
        givensCount <= mediumMaxGivens &&
        sc >= mediumMinScore) {
      return Difficulty.medium;
    }
    if (hs >= easyMinHiddenSingles &&
        givensCount <= easyMaxGivens &&
        sc < easyMaxScore) {
      return Difficulty.easy;
    }
    if (hs == 0 && givensCount >= beginnerMinGivens && sc < beginnerMaxScore) {
      return Difficulty.beginner;
    }
    return null;
  }
  if (t <= 2) return Difficulty.hard;
  if (g.tierCount(3) >= masterMinTier3Steps || g.score >= masterMinScore) {
    return Difficulty.master;
  }
  return Difficulty.expert;
}
