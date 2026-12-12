// Offline puzzle-pack generator and engine benchmark.
//
// Usage (from packages/sudoku_core):
//   dart run tool/generate_packs.dart --count 200 --out ../../app/assets/puzzles
//   dart run tool/generate_packs.dart --bench 50
//   dart run tool/generate_packs.dart --bench 5 --max-p95-ms 5000   # CI smoke
//
// Bench exits with code 1 when any generation fails/times out or a level's
// p95 exceeds --max-p95-ms. It also prints peak RSS (memory).
//
// Packs are a fallback for low-end devices and the source for daily
// challenges. Every puzzle is re-validated (uniqueness + no-guess grade)
// before it is written. Output is deterministic for a given --base-seed.
import 'dart:convert';
import 'dart:io';

import 'package:sudoku_core/sudoku_core.dart';

void main(List<String> args) {
  final opts = _parse(args);
  final monitor = InMemoryGenerationMonitor();
  final gen = Generator(monitor: monitor);
  final solver = Solver();
  final baseSeed = int.tryParse(opts['base-seed'] ?? '') ?? 20261211;

  if (opts.containsKey('bench')) {
    final n = int.tryParse(opts['bench']!) ?? 50;
    final maxP95 = double.tryParse(opts['max-p95-ms'] ?? '');
    final timed = Generator(
      monitor: monitor,
      timeLimit: const Duration(seconds: 60),
    );
    var failed = false;
    for (final level in Difficulty.values) {
      for (var k = 0; k < n; k++) {
        try {
          timed.generate(seed: deriveSeed(baseSeed, k), difficulty: level);
        } on GenerationFailure catch (e) {
          failed = true;
          stderr.writeln('FAILED ${level.name} k=$k ${e.metrics.toJson()}');
        }
      }
    }
    final summary = monitor.summary();
    stdout.writeln(
      const JsonEncoder.withIndent('  ').convert({
        'levels': summary,
        'peakRssMb': (ProcessInfo.maxRss / (1024 * 1024)).toStringAsFixed(1),
      }),
    );
    if (maxP95 != null) {
      summary.forEach((level, s) {
        if ((s['p95Ms'] ?? 0) > maxP95) {
          failed = true;
          stderr.writeln('BUDGET $level p95 ${s['p95Ms']} ms > $maxP95 ms');
        }
      });
    }
    if (failed) exitCode = 1;
    return;
  }

  final count = int.tryParse(opts['count'] ?? '') ?? 200;
  final outDir = Directory(opts['out'] ?? 'build/puzzles')
    ..createSync(recursive: true);

  for (final level in Difficulty.values) {
    final seen = <String>{};
    final entries = <Map<String, Object?>>[];
    var k = 0;
    while (entries.length < count) {
      final seed = deriveSeed(baseSeed + level.index * 1000003, k++);
      final p = gen.generate(seed: seed, difficulty: level).puzzle;
      if (!seen.add(p.id)) continue;
      if (solver.countSolutions(p.givens) != 1) {
        throw StateError('non-unique puzzle ${p.id}');
      }
      final g = grade(p.givens, solution: p.solution);
      if (classify(g, p.givensCount) != level) {
        throw StateError('misclassified puzzle ${p.id}');
      }
      entries.add({
        'id': p.id,
        'g': formatGrid(p.givens),
        's': formatGrid(p.solution),
        'score': p.score,
        'hardest': p.hardest?.name,
        'seed': p.seed,
      });
    }
    final file = File('${outDir.path}/${level.name}.json');
    file.writeAsStringSync(
      jsonEncode({
        'engineVersion': engineVersion,
        'difficulty': level.code,
        'puzzles': entries,
      }),
    );
    stdout.writeln('${level.name}: ${entries.length} -> ${file.path}');
  }
  stdout.writeln(const JsonEncoder.withIndent('  ').convert(monitor.summary()));
}

Map<String, String> _parse(List<String> args) {
  final out = <String, String>{};
  for (var i = 0; i < args.length; i++) {
    final a = args[i];
    if (!a.startsWith('--')) continue;
    final key = a.substring(2);
    final hasValue = i + 1 < args.length && !args[i + 1].startsWith('--');
    out[key] = hasValue ? args[++i] : 'true';
  }
  return out;
}
