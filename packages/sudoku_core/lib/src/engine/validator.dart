/// Validation of arbitrary (possibly hostile) input grids, e.g. puzzles typed
/// or imported by the player. Mirrors `validate_givens` in the QA oracle.
library;

import 'geometry.dart';
import 'solver.dart';

enum ValidationStatus {
  /// Not exactly 81 cells.
  wrongLength,

  /// A value outside 0..9.
  badValue,

  /// The same digit twice in a row, column or box.
  conflict,

  /// No solution exists.
  unsolvable,

  /// More than one solution (not a proper Sudoku).
  multiple,

  /// The search exceeded its node budget; treat as rejected.
  budgetExceeded,

  /// Exactly one solution.
  unique,
}

class ValidationResult {
  const ValidationResult(
    this.status, {
    this.conflictCells = const [],
    this.solution,
  });

  final ValidationStatus status;

  /// Cells involved in duplicate digits (only for [ValidationStatus.conflict]).
  final List<int> conflictCells;

  /// The unique solution (only for [ValidationStatus.unique]).
  final List<int>? solution;

  bool get isValidPuzzle => status == ValidationStatus.unique;

  @override
  String toString() => 'ValidationResult(${status.name})';
}

class PuzzleValidator {
  const PuzzleValidator({this.nodeLimit = 200000});

  /// Search budget for the uniqueness check.
  final int nodeLimit;

  ValidationResult validate(List<int> grid) {
    if (grid.length != cellCount) {
      return const ValidationResult(ValidationStatus.wrongLength);
    }
    for (final v in grid) {
      if (v < 0 || v > 9) {
        return const ValidationResult(ValidationStatus.badValue);
      }
    }
    final conflicts = <int>{};
    for (final u in units) {
      for (var a = 0; a < u.length; a++) {
        final va = grid[u[a]];
        if (va == 0) continue;
        for (var b = a + 1; b < u.length; b++) {
          if (grid[u[b]] == va) {
            conflicts
              ..add(u[a])
              ..add(u[b]);
          }
        }
      }
    }
    if (conflicts.isNotEmpty) {
      return ValidationResult(
        ValidationStatus.conflict,
        conflictCells: conflicts.toList()..sort(),
      );
    }
    final solver = Solver();
    try {
      final n = solver.countSolutions(grid, nodeLimit: nodeLimit);
      if (n == 0) return const ValidationResult(ValidationStatus.unsolvable);
      if (n > 1) return const ValidationResult(ValidationStatus.multiple);
      return ValidationResult(
        ValidationStatus.unique,
        solution: solver.solve(grid, nodeLimit: nodeLimit),
      );
    } on SolverBudgetExceeded {
      return const ValidationResult(ValidationStatus.budgetExceeded);
    }
  }
}
