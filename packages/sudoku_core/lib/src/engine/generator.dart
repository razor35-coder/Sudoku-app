/// Puzzle generator: random complete grid → symmetric clue removal under
/// uniqueness and technique-tier constraints → grading → level check.
library;

import 'budget.dart';
import 'difficulty.dart';
import 'geometry.dart';
import 'grader.dart';
import 'puzzle.dart';
import 'rng.dart';
import 'solver.dart';

/// Metrics for one `generate` call.
class GenerationMetrics {
  const GenerationMetrics({
    required this.difficulty,
    required this.seed,
    required this.attempts,
    required this.elapsed,
    required this.solverNodes,
    required this.gradeCalls,
    required this.success,
    this.timedOut = false,
  });

  final Difficulty difficulty;
  final int seed;
  final int attempts;
  final Duration elapsed;
  final int solverNodes;
  final int gradeCalls;
  final bool success;

  /// True when the call was aborted by [Generator.timeLimit].
  final bool timedOut;

  Map<String, Object> toJson() => {
        'timedOut': timedOut,
        'difficulty': difficulty.name,
        'seed': seed,
        'attempts': attempts,
        'elapsedUs': elapsed.inMicroseconds,
        'solverNodes': solverNodes,
        'gradeCalls': gradeCalls,
        'success': success,
      };
}

/// Receives metrics for every generation (performance monitoring hook).
abstract interface class GenerationMonitor {
  void record(GenerationMetrics metrics);
}

/// Aggregates metrics in memory; summary is cheap to log or export.
class InMemoryGenerationMonitor implements GenerationMonitor {
  final Map<Difficulty, List<GenerationMetrics>> _byLevel = {};

  @override
  void record(GenerationMetrics metrics) =>
      (_byLevel[metrics.difficulty] ??= <GenerationMetrics>[]).add(metrics);

  List<GenerationMetrics> samples(Difficulty d) =>
      List<GenerationMetrics>.unmodifiable(_byLevel[d] ?? const []);

  /// Per-level summary: count, failures, mean attempts, p50/p95/max ms.
  Map<String, Map<String, num>> summary() {
    final out = <String, Map<String, num>>{};
    for (final entry in _byLevel.entries) {
      final list = entry.value;
      final ms = list.map((m) => m.elapsed.inMicroseconds / 1000).toList()
        ..sort();
      num pct(double p) => ms.isEmpty
          ? 0
          : ms[((ms.length - 1) * p).round().clamp(0, ms.length - 1)];
      out[entry.key.name] = {
        'count': list.length,
        'failures': list.where((m) => !m.success).length,
        'timeouts': list.where((m) => m.timedOut).length,
        'meanAttempts': list.isEmpty
            ? 0
            : list.map((m) => m.attempts).reduce((a, b) => a + b) / list.length,
        'p50Ms': pct(0.5),
        'p95Ms': pct(0.95),
        'maxMs': ms.isEmpty ? 0 : ms.last,
      };
    }
    return out;
  }
}

/// Thrown when no puzzle of the requested level was found within the attempt
/// budget. Callers should fall back to a bundled puzzle pack.
class GenerationFailure implements Exception {
  GenerationFailure(this.metrics);
  final GenerationMetrics metrics;
  @override
  String toString() => 'GenerationFailure(${metrics.toJson()})';
}

class GenerationResult {
  const GenerationResult(this.puzzle, this.metrics);
  final Puzzle puzzle;
  final GenerationMetrics metrics;
}

class Generator {
  Generator({this.maxAttempts = 400, this.timeLimit, this.monitor});

  /// Upper bound on full-grid attempts per call.
  final int maxAttempts;

  /// Optional wall-clock budget per call. It is propagated into the solver
  /// (polled every [solverCancelPollInterval] nodes) and the grader (polled
  /// before every technique finder), and also checked between attempts and
  /// clue removals. On expiry [GenerationFailure] is thrown with
  /// `metrics.timedOut == true`.
  ///
  /// This is a cooperative budget, not a hard real-time deadline: the call can
  /// overrun the limit by at most one uninterruptible unit (one technique
  /// finder call or [solverCancelPollInterval] solver nodes) plus building the
  /// result. Measured overruns: docs/architecture/PERFORMANCE_REPORT.md.
  /// The budget never changes the output of calls that finish in time.
  final Duration? timeLimit;

  final GenerationMonitor? monitor;

  /// Deterministic: the same (seed, difficulty, engineVersion) always yields
  /// the same puzzle. Throws [GenerationFailure] when the budget runs out.
  GenerationResult generate({required int seed, required Difficulty difficulty}) {
    final s = seed & 0xFFFFFFFF;
    final sw = Stopwatch()..start();
    final solver = Solver();
    var gradeCalls = 0;
    var attempts = 0;
    final limit = timeLimit;

    GenerationMetrics metrics(bool ok, {bool timedOut = false}) =>
        GenerationMetrics(
          difficulty: difficulty,
          seed: s,
          attempts: attempts,
          elapsed: sw.elapsed,
          solverNodes: solver.nodes,
          gradeCalls: gradeCalls,
          success: ok,
          timedOut: timedOut,
        );

    bool expired() => limit != null && sw.elapsed > limit;
    if (limit != null) solver.cancel = expired;

    Never fail({required bool timedOut}) {
      sw.stop();
      final m = metrics(false, timedOut: timedOut);
      monitor?.record(m);
      throw GenerationFailure(m);
    }

    try {
      return _run(
        s: s,
        difficulty: difficulty,
        solver: solver,
        expired: expired,
        limited: limit != null,
        onGrade: () => gradeCalls++,
        onAttempt: () => attempts++,
        onSuccess: (puzzle) {
          sw.stop();
          final m = metrics(true);
          monitor?.record(m);
          return GenerationResult(puzzle, m);
        },
        onExhausted: () => fail(timedOut: false),
      );
    } on OperationCancelled {
      fail(timedOut: true);
    }
  }

  GenerationResult _run({
    required int s,
    required Difficulty difficulty,
    required Solver solver,
    required bool Function() expired,
    required bool limited,
    required void Function() onGrade,
    required void Function() onAttempt,
    required GenerationResult Function(Puzzle) onSuccess,
    required Never Function() onExhausted,
  }) {
    final lo = difficulty.minGivens;
    final hi = difficulty.maxGivens;
    final digTier = difficulty.digTier;
    final cancel = limited ? expired : null;
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      if (limited && expired()) throw const OperationCancelled();
      onAttempt();
      final rng = Rng.forAttempt(s, attempt);
      final solution = solver.randomSolution(rng);
      final target = hi != 0 ? rng.nextInt(hi - lo + 1) + lo : 0;
      final g = List<int>.of(solution);
      final order = List<int>.generate(41, (i) => i);
      rng.shuffle(order);
      var givens = cellCount;

      for (final i in order) {
        if (givens <= target) break;
        if (limited && expired()) throw const OperationCancelled();
        final j = 80 - i;
        final removed = i == j ? [i] : [i, j];
        if (givens - removed.length < lo) continue;
        final saved = [for (final k in removed) g[k]];
        for (final k in removed) {
          g[k] = 0;
        }
        var ok = solver.countSolutions(g) == 1;
        if (ok) {
          onGrade();
          final gr = grade(g, maxTier: digTier, cancel: cancel);
          ok = gr.solved && gr.maxTier <= digTier;
        }
        if (ok) {
          givens -= removed.length;
        } else {
          for (var k = 0; k < removed.length; k++) {
            g[removed[k]] = saved[k];
          }
        }
      }

      onGrade();
      final gr = grade(g, maxTier: digTier, cancel: cancel);
      if (classify(gr, givens) == difficulty) {
        return onSuccess(
          Puzzle(
            givens: g,
            solution: solution,
            difficulty: difficulty,
            score: gr.score,
            hardest: gr.hardest,
            seed: s,
          ),
        );
      }
    }
    onExhausted();
  }
}
