/// Immutable puzzle model with stable identity, integrity validation and
/// strict JSON serialization.
library;

import 'difficulty.dart';
import 'geometry.dart';
import 'grader.dart';
import 'rng.dart';
import 'solver.dart';
import 'technique.dart';

/// Bump whenever generation output for a given (seed, difficulty) changes.
/// Stored with every puzzle so saved games stay reproducible across updates.
const int engineVersion = 3;

/// Engine versions whose serialized puzzles this build accepts. Versions 1
/// and 2 were never released, so no migration path exists for them. Any other
/// version is rejected explicitly with [UnsupportedEngineVersion].
const Set<int> supportedEngineVersions = {3};

/// Thrown when serialized data was produced by an engine version this build
/// does not support (older unreleased versions or a newer app).
class UnsupportedEngineVersion extends FormatException {
  UnsupportedEngineVersion(this.version)
      : super('unsupported engine version $version '
            '(supported: ${supportedEngineVersions.join(', ')})');

  final Object? version;
}

int _fnv1a32(String s, int basis) {
  var h = basis;
  for (final unit in s.codeUnits) {
    h ^= unit & 0xFF;
    h = imul32(h, 0x01000193);
  }
  return h;
}

/// Stable 64-bit (16 hex chars) identifier derived only from the givens.
/// Two FNV-1a-32 hashes with different offset bases are concatenated so the
/// computation stays 32-bit and portable.
String puzzleIdFor(List<int> givens) {
  final s = givens.join();
  final a = _fnv1a32(s, 0x811C9DC5).toRadixString(16).padLeft(8, '0');
  final b = _fnv1a32(s, 0x050C5D1F).toRadixString(16).padLeft(8, '0');
  return '$a$b';
}

/// Strict parser for serialized data (saves, packs, fixtures).
///
/// Accepts exactly 81 characters, each `1`–`9` or `.` (the canonical form
/// written by [formatGrid]). Anything else — `0`, whitespace, separators,
/// other characters, wrong length — throws [FormatException]. Corrupted data
/// is never normalized.
List<int> parseGridStrict(String s) {
  if (s.length != cellCount) {
    throw FormatException('expected exactly 81 characters, got ${s.length}', s);
  }
  final out = List<int>.filled(cellCount, 0);
  for (var i = 0; i < cellCount; i++) {
    final c = s.codeUnitAt(i);
    if (c == 0x2E) continue; // '.'
    if (c >= 0x31 && c <= 0x39) {
      out[i] = c - 0x30;
      continue;
    }
    throw FormatException('invalid character at position $i', s, i);
  }
  return out;
}

/// Lenient parser for user-facing imports only (pasted or typed puzzles).
///
/// Empty cells: `.`, `0`, `_`. Ignored layout characters: whitespace, `|`,
/// `+`, `-`. Any other character throws [FormatException]. Exactly 81 cells
/// are required after removing layout characters.
List<int> parseGridLenient(String s) {
  final out = <int>[];
  for (var i = 0; i < s.length; i++) {
    final ch = s[i];
    if (ch == '.' || ch == '0' || ch == '_') {
      out.add(0);
    } else if ('123456789'.contains(ch)) {
      out.add(ch.codeUnitAt(0) - 0x30);
    } else if (ch.trim().isEmpty || ch == '|' || ch == '+' || ch == '-') {
      continue;
    } else {
      throw FormatException('invalid character "$ch"', s, i);
    }
  }
  if (out.length != cellCount) {
    throw FormatException('expected 81 cells, got ${out.length}', s);
  }
  return out;
}

/// Formats a grid as 81 chars with '.' for empty cells.
String formatGrid(List<int> g) => g.map((v) => v == 0 ? '.' : '$v').join();

/// True when [g] is a complete grid where every row, column and box contains
/// 1..9 exactly once.
bool isCompleteValidSolution(List<int> g) {
  if (g.length != cellCount) return false;
  for (final u in units) {
    var seen = 0;
    for (final i in u) {
      final v = g[i];
      if (v < 1 || v > 9) return false;
      seen |= 1 << (v - 1);
    }
    if (seen != allDigits) return false;
  }
  return true;
}

class Puzzle {
  /// Creates a puzzle after validating its integrity. Throws [ArgumentError]
  /// for programming errors (invalid grids or metadata).
  Puzzle({
    required List<int> givens,
    required List<int> solution,
    required this.difficulty,
    required this.score,
    required this.hardest,
    required this.seed,
    this.version = engineVersion,
  })  : givens = List<int>.unmodifiable(givens),
        solution = List<int>.unmodifiable(solution),
        id = puzzleIdFor(givens) {
    final problem = integrityProblem(
      givens: this.givens,
      solution: this.solution,
      score: score,
      seed: seed,
      version: version,
    );
    if (problem != null) throw ArgumentError(problem);
  }

  /// Returns a description of the first integrity problem, or null when the
  /// data is consistent. Does not check uniqueness or grading (see
  /// [Puzzle.fromJson]).
  static String? integrityProblem({
    required List<int> givens,
    required List<int> solution,
    required int score,
    required int seed,
    required int version,
  }) {
    if (givens.length != cellCount) return 'givens must have 81 cells';
    if (solution.length != cellCount) return 'solution must have 81 cells';
    for (var i = 0; i < cellCount; i++) {
      if (givens[i] < 0 || givens[i] > 9) return 'given out of range at $i';
    }
    if (!isCompleteValidSolution(solution)) {
      return 'solution is not a complete valid Sudoku';
    }
    for (var i = 0; i < cellCount; i++) {
      if (givens[i] != 0 && givens[i] != solution[i]) {
        return 'given at $i contradicts the solution';
      }
    }
    if (score < 0) return 'score must be >= 0';
    if (seed < 0 || seed > 0xFFFFFFFF) return 'seed must be a 32-bit value';
    if (!supportedEngineVersions.contains(version)) {
      return 'unsupported engine version $version';
    }
    return null;
  }

  /// 16-hex-char content hash of the givens.
  final String id;
  final List<int> givens;
  final List<int> solution;
  final Difficulty difficulty;

  /// Grader score (sum of technique weights).
  final int score;

  /// Hardest technique required.
  final Technique? hardest;

  /// 32-bit seed that produced this puzzle with [version] of the engine.
  /// Range-checked on load but NOT re-generated (that would cost a full
  /// generation); seed reproduction is verified by tests and QA tooling.
  final int seed;

  /// Engine version that produced the puzzle.
  final int version;

  int get givensCount => givens.where((v) => v != 0).length;

  /// Short, human-friendly ID, e.g. `H-3FA92C1D`.
  String get displayId =>
      '${difficulty.code}-${id.substring(0, 8).toUpperCase()}';

  bool isGiven(int cell) => givens[cell] != 0;

  Map<String, Object?> toJson() => {
        'id': id,
        'givens': formatGrid(givens),
        'solution': formatGrid(solution),
        'difficulty': difficulty.code,
        'score': score,
        'hardest': hardest?.name,
        'seed': seed,
        'version': version,
      };

  /// Restores a serialized puzzle. Every field is required and validated:
  /// strict grids, integrity ([integrityProblem]), stored ID == computed ID,
  /// explicit engine-version policy ([UnsupportedEngineVersion]), and — when
  /// [verify] is true (default) — uniqueness plus a full re-grade that must
  /// reproduce the stored difficulty, score and hardest technique, so
  /// tampered metadata is detected. All failures throw [FormatException].
  factory Puzzle.fromJson(Map<String, Object?> json, {bool verify = true}) {
    final rawVersion = json['version'];
    if (rawVersion is! int) {
      throw const FormatException('missing or invalid engine version');
    }
    if (!supportedEngineVersions.contains(rawVersion)) {
      throw UnsupportedEngineVersion(rawVersion);
    }
    T field<T>(String key) {
      final v = json[key];
      if (v is! T) throw FormatException('missing or invalid "$key"');
      return v;
    }

    final givens = parseGridStrict(field<String>('givens'));
    final solution = parseGridStrict(field<String>('solution'));
    final code = field<String>('difficulty');
    final difficulty = Difficulty.values.where((d) => d.code == code);
    if (difficulty.isEmpty) throw FormatException('unknown difficulty "$code"');
    final score = field<int>('score');
    final seed = field<int>('seed');
    if (!json.containsKey('hardest')) {
      throw const FormatException('missing "hardest" (use null for none)');
    }
    final hardestName = json['hardest'];
    Technique? hardest;
    if (hardestName != null) {
      if (hardestName is! String) {
        throw const FormatException('invalid "hardest"');
      }
      final t = Technique.values.where((x) => x.name == hardestName);
      if (t.isEmpty) throw FormatException('unknown technique "$hardestName"');
      hardest = t.first;
    }
    final problem = integrityProblem(
      givens: givens,
      solution: solution,
      score: score,
      seed: seed,
      version: rawVersion,
    );
    if (problem != null) throw FormatException(problem);

    final p = Puzzle(
      givens: givens,
      solution: solution,
      difficulty: difficulty.first,
      score: score,
      hardest: hardest,
      seed: seed,
      version: rawVersion,
    );
    final storedId = field<String>('id');
    if (storedId != p.id) {
      throw FormatException('puzzle id mismatch: $storedId != ${p.id}');
    }
    if (verify) p._verifyAgainstEngine();
    return p;
  }

  void _verifyAgainstEngine() {
    try {
      if (Solver().countSolutions(givens, nodeLimit: 200000) != 1) {
        throw const FormatException('givens do not have a unique solution');
      }
      final g = grade(givens, solution: solution);
      if (!g.solved) {
        throw const FormatException('puzzle is not solvable by the engine');
      }
      if (classify(g, givensCount) != difficulty) {
        throw const FormatException('stored difficulty does not match grade');
      }
      if (g.score != score) {
        throw const FormatException('stored score does not match grade');
      }
      if (g.hardest != hardest) {
        throw const FormatException('stored hardest technique does not match');
      }
    } on SolverBudgetExceeded {
      throw const FormatException('puzzle verification exceeded its budget');
    } on GraderInvariantError catch (e) {
      throw FormatException('solution contradicts logical solving: $e');
    }
  }

  @override
  bool operator ==(Object other) => other is Puzzle && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Puzzle($displayId, ${difficulty.name}, '
      'givens: $givensCount, score: $score, hardest: ${hardest?.name})';
}
