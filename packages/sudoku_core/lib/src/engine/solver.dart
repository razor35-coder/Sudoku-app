/// Exact backtracking solver with bitmask constraint tracking and the
/// Minimum Remaining Values (MRV) heuristic.
library;

import 'budget.dart';
import 'geometry.dart';
import 'rng.dart';

/// Thrown when one search exceeds its node budget (protects against
/// pathological or hostile input, e.g. imported puzzles).
class SolverBudgetExceeded implements Exception {
  SolverBudgetExceeded(this.nodeLimit);
  final int nodeLimit;
  @override
  String toString() => 'SolverBudgetExceeded(nodeLimit: $nodeLimit)';
}

/// Exact solver. Not thread-safe; create one per isolate.
class Solver {
  /// Search nodes visited since construction (performance monitoring).
  int nodes = 0;

  /// Optional cooperative cancellation, polled every
  /// [solverCancelPollInterval] nodes; throws [OperationCancelled].
  CancellationCheck? cancel;

  void _poll() {
    final c = cancel;
    if (c != null && (nodes & (solverCancelPollInterval - 1)) == 0 && c()) {
      throw const OperationCancelled();
    }
  }

  final List<int> _rows = List<int>.filled(9, 0);
  final List<int> _cols = List<int>.filled(9, 0);
  final List<int> _boxes = List<int>.filled(9, 0);
  late List<int> _g;

  bool _setup(List<int> grid) {
    if (grid.length != cellCount) {
      throw ArgumentError.value(grid.length, 'grid.length', 'must be 81');
    }
    _rows.fillRange(0, 9, 0);
    _cols.fillRange(0, 9, 0);
    _boxes.fillRange(0, 9, 0);
    _g = List<int>.of(grid);
    for (var i = 0; i < cellCount; i++) {
      final v = _g[i];
      if (v == 0) continue;
      if (v < 1 || v > 9) {
        throw ArgumentError.value(v, 'grid[$i]', 'must be 0..9');
      }
      final bit = 1 << (v - 1);
      if ((_rows[rowOf[i]] & bit) != 0 ||
          (_cols[colOf[i]] & bit) != 0 ||
          (_boxes[boxOf[i]] & bit) != 0) {
        return false;
      }
      _rows[rowOf[i]] |= bit;
      _cols[colOf[i]] |= bit;
      _boxes[boxOf[i]] |= bit;
    }
    return true;
  }

  /// Picks the empty cell with the fewest candidates. Returns -1 when the grid
  /// is full, -2 when a dead end (cell with no candidates) exists. The chosen
  /// cell's mask is stored in [_pickMask].
  int _pickMask = 0;

  int _pick() {
    var best = -1;
    var bestN = 10;
    for (var i = 0; i < cellCount; i++) {
      if (_g[i] != 0) continue;
      final m = ~(_rows[rowOf[i]] | _cols[colOf[i]] | _boxes[boxOf[i]]) &
          allDigits;
      final n = popcount(m);
      if (n < bestN) {
        best = i;
        bestN = n;
        _pickMask = m;
        if (n == 0) return -2;
        if (n == 1) break;
      }
    }
    return best;
  }

  void _set(int i, int d) {
    final bit = 1 << (d - 1);
    _g[i] = d;
    _rows[rowOf[i]] |= bit;
    _cols[colOf[i]] |= bit;
    _boxes[boxOf[i]] |= bit;
  }

  void _unset(int i, int d) {
    final bit = ~(1 << (d - 1));
    _g[i] = 0;
    _rows[rowOf[i]] &= bit;
    _cols[colOf[i]] &= bit;
    _boxes[boxOf[i]] &= bit;
  }

  int _count = 0;
  int _limit = 2;
  int? _nodeLimit;
  int _startNodes = 0;
  List<int>? _first;

  /// Counts solutions of [grid] up to [limit]. Returns 0 for contradictory
  /// grids. Uniqueness check: `countSolutions(g, limit: 2) == 1`.
  /// With [nodeLimit], throws [SolverBudgetExceeded] when the search visits
  /// more nodes than allowed.
  int countSolutions(List<int> grid, {int limit = 2, int? nodeLimit}) {
    _first = null;
    if (!_setup(grid)) return 0;
    _count = 0;
    _limit = limit;
    _nodeLimit = nodeLimit;
    _startNodes = nodes;
    try {
      _countRec();
    } finally {
      _nodeLimit = null;
    }
    return _count;
  }

  bool _countRec() {
    nodes++;
    _poll();
    final budget = _nodeLimit;
    if (budget != null && nodes - _startNodes > budget) {
      throw SolverBudgetExceeded(budget);
    }
    final cell = _pick();
    if (cell == -2) return false;
    if (cell == -1) {
      _count++;
      if (_count == 1) _first = List<int>.of(_g);
      return _count >= _limit;
    }
    final mask = _pickMask;
    for (var d = 1; d <= 9; d++) {
      if ((mask >> (d - 1)) & 1 == 0) continue;
      _set(cell, d);
      final stop = _countRec();
      _unset(cell, d);
      if (stop) return true;
    }
    return false;
  }

  /// Returns the first solution in ascending-digit search order, or null.
  List<int>? solve(List<int> grid, {int? nodeLimit}) {
    final n = countSolutions(grid, limit: 1, nodeLimit: nodeLimit);
    return n >= 1 ? _first : null;
  }

  /// Whether [grid] has exactly one solution.
  bool hasUniqueSolution(List<int> grid) => countSolutions(grid) == 1;

  /// Produces a uniformly-shuffled complete valid grid driven by [rng].
  List<int> randomSolution(Rng rng) {
    _setup(List<int>.filled(cellCount, 0));
    final ok = _randomRec(rng);
    assert(ok, 'empty grid always has a solution');
    return List<int>.of(_g);
  }

  bool _randomRec(Rng rng) {
    nodes++;
    _poll();
    final cell = _pick();
    if (cell == -2) return false;
    if (cell == -1) return true;
    final ds = digitsOf(_pickMask);
    rng.shuffle(ds);
    for (final d in ds) {
      _set(cell, d);
      if (_randomRec(rng)) return true;
      _unset(cell, d);
    }
    return false;
  }
}
