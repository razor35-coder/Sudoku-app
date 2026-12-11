import 'dart:isolate';

import 'package:sudoku_core/sudoku_core.dart';

import '../app/config.dart';
import 'stats.dart';

/// Produces puzzles off the UI thread.
///
/// Generation runs in a background isolate. The first try uses a time budget;
/// if it times out (slow device) or exhausts its attempts, the service keeps
/// trying with fresh seeds without a budget, still in the background, so the
/// player always gets a valid, unique, correctly graded puzzle.
class PuzzleService {
  PuzzleService({Future<Puzzle> Function(int seed, Difficulty d)? generator})
      : _generator = generator ?? _generateInIsolate;

  final Future<Puzzle> Function(int seed, Difficulty d) _generator;

  Future<Puzzle> create(Difficulty d, {int? seed}) =>
      _generator(seed ?? _randomSeed(), d);

  /// Daily puzzle: same for every player on a calendar day, offline.
  /// Difficulty rotates through the week (Mon easy … Sun master).
  static Difficulty dailyDifficulty(DateTime day) => const [
        Difficulty.easy, // Monday
        Difficulty.medium,
        Difficulty.medium,
        Difficulty.hard,
        Difficulty.hard,
        Difficulty.expert,
        Difficulty.master, // Sunday
      ][day.weekday - 1];

  static int dailySeed(DateTime day) =>
      deriveSeed(int.parse(dayKey(day).replaceAll('-', '')), 0xDA11);

  Future<Puzzle> daily(DateTime day) =>
      _generator(dailySeed(day), dailyDifficulty(day));

  static int _randomSeed() {
    final now = DateTime.now().microsecondsSinceEpoch;
    return deriveSeed(now & 0xFFFFFFFF, (now >> 32) & 0xFFFFFFFF);
  }

  static Future<Puzzle> _generateInIsolate(int seed, Difficulty d) {
    return Isolate.run(() => generateWithFallback(seed, d));
  }

  /// Synchronous core used inside the isolate (and directly in tests).
  static Puzzle generateWithFallback(int seed, Difficulty d) {
    try {
      return Generator(timeLimit: AppConfig.generationBudget)
          .generate(seed: seed, difficulty: d)
          .puzzle;
    } on GenerationFailure {
      // Deterministic for daily puzzles: retry the same seed without budget
      // first, then derived seeds.
      for (var salt = 0; salt < 8; salt++) {
        final s = salt == 0 ? seed : deriveSeed(seed, salt);
        try {
          return Generator().generate(seed: s, difficulty: d).puzzle;
        } on GenerationFailure {
          continue;
        }
      }
      rethrow;
    }
  }
}
