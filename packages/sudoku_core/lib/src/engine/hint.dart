/// Hint engine: produces the next helpful, logically valid hint for the
/// current board state. Mirrors `hint()` in the QA oracle.
///
/// Priority:
///   1. incorrectEntry – a placed value disagrees with the solution;
///   2. incorrectNotes – a cell's notes exclude its solution digit;
///   3. placement / elimination – the easiest logical step on the board built
///      from the current values (eliminations also report the first placement
///      they lead to);
///   4. reveal – when no implemented technique leads to a placement from the
///      current values (never for generated puzzles; possible for imported
///      ones). Guarantees every hint makes progress.
library;

import 'candidate_board.dart';
import 'geometry.dart';
import 'grader.dart';
import 'technique.dart';

enum HintKind { incorrectEntry, incorrectNotes, placement, elimination, reveal }

class Hint {
  const Hint({
    required this.kind,
    required this.cell,
    this.digit,
    this.technique,
    this.eliminations = const [],
    this.pattern = const [],
    this.leadsTo,
    this.stepsToPlacement = 0,
    this.unit,
    required this.explanation,
  });

  final HintKind kind;

  /// Primary cell to highlight (the wrong cell, the placement cell, or for
  /// eliminations the cell the deduction chain leads to).
  final int cell;

  /// Digit to place (placement/reveal) or the leads-to digit (elimination).
  final int? digit;

  final Technique? technique;

  /// Candidates removed by an elimination step.
  final List<CellDigit> eliminations;

  /// Cells forming the pattern (for highlighting).
  final List<int> pattern;

  /// First placement reached by following the logical path from this step.
  final CellDigit? leadsTo;

  /// Elimination steps applied before [leadsTo] became available.
  final int stepsToPlacement;

  /// Unit (0-8 rows, 9-17 columns, 18-26 boxes) the step is based on, for
  /// single-unit techniques; null otherwise. Lets apps localise explanations.
  final int? unit;

  /// Plain-English explanation (localisation keys: kind + technique + fields).
  final String explanation;

  @override
  String toString() =>
      'Hint(${kind.name}, ${technique?.name}, '
      '${cellName(cell)}${digit == null ? '' : '=$digit'})';
}

/// "R3C5" style name of a cell (1-based).
String cellName(int cell) => 'R${cell ~/ 9 + 1}C${cell % 9 + 1}';

/// "row 3" / "column 5" / "box 4" (1-based) for a unit index 0..26.
String unitName(int unit) {
  if (unit < 9) return 'row ${unit + 1}';
  if (unit < 18) return 'column ${unit - 8}';
  return 'box ${unit - 17}';
}

/// First unit (rows, then columns, then boxes) containing all [cells].
int? unitContaining(Iterable<int> cells) {
  final list = cells.toList();
  if (list.isEmpty) return null;
  for (var u = 0; u < 27; u++) {
    final unit = units[u];
    if (list.every(unit.contains)) return u;
  }
  return null;
}

String _cells(Iterable<int> cells) =>
    (cells.toSet().toList()..sort()).map(cellName).join(', ');

String _digits(Iterable<int> digits) =>
    (digits.toSet().toList()..sort()).join(', ');

class HintEngine {
  const HintEngine();

  /// Returns the next hint, or null when the board is completely and
  /// correctly filled. [values] are the current entries (givens included);
  /// [notes] are optional 9-bit masks per cell.
  Hint? next({
    required List<int> solution,
    required List<int> values,
    List<int>? notes,
  }) {
    if (solution.length != cellCount ||
        values.length != cellCount ||
        (notes != null && notes.length != cellCount)) {
      throw ArgumentError('solution, values and notes must have 81 cells');
    }
    for (var i = 0; i < cellCount; i++) {
      final v = values[i];
      if (v != 0 && v != solution[i]) {
        return Hint(
          kind: HintKind.incorrectEntry,
          cell: i,
          explanation:
              'The $v in ${cellName(i)} is not correct. '
              'Remove it before continuing.',
        );
      }
    }
    if (notes != null) {
      for (var i = 0; i < cellCount; i++) {
        final n = notes[i];
        if (values[i] == 0 && n != 0 && (n >> (solution[i] - 1)) & 1 == 0) {
          return Hint(
            kind: HintKind.incorrectNotes,
            cell: i,
            explanation:
                'The notes in ${cellName(i)} are missing a digit '
                'that belongs there. Review or refill the notes for this cell.',
          );
        }
      }
    }
    if (!values.contains(0)) return null;

    final board = CandidateBoard(values);
    Hint reveal() {
      var best = -1;
      var bestN = 10;
      for (var i = 0; i < cellCount; i++) {
        if (values[i] == 0 && popcount(board.cands[i]) < bestN) {
          best = i;
          bestN = popcount(board.cands[i]);
        }
      }
      return Hint(
        kind: HintKind.reveal,
        cell: best,
        digit: solution[best],
        explanation:
            'No standard technique leads to a placement from here. '
            'Revealing ${cellName(best)} = ${solution[best]}.',
      );
    }

    final step = nextStep(board);
    if (step == null) return reveal();

    final p = step.placement;
    if (p != null) {
      return Hint(
        kind: HintKind.placement,
        cell: p.cell,
        digit: p.digit,
        technique: step.technique,
        pattern: step.pattern,
        unit: step.unit,
        leadsTo: p,
        explanation: _explain(step, board),
      );
    }

    // Elimination: follow the path to the first placement.
    final explanation = _explain(step, board);
    final work = CandidateBoard(values);
    var cur = step;
    var steps = 0;
    CellDigit? target;
    while (true) {
      work.apply(cur);
      steps++;
      final n = nextStep(work);
      if (n == null) break;
      if (n.placement != null) {
        target = n.placement;
        break;
      }
      cur = n;
    }
    // Never return a hint that cannot lead to progress (it would repeat
    // forever, because hints are computed from values only).
    if (target == null) return reveal();
    return Hint(
      kind: HintKind.elimination,
      cell: target.cell,
      digit: target.digit,
      technique: step.technique,
      eliminations: step.eliminations,
      pattern: step.pattern,
      unit: step.unit,
      leadsTo: target,
      stepsToPlacement: steps,
      explanation:
          '$explanation This leads to ${target.digit} in '
          '${cellName(target.cell)}.',
    );
  }

  /// Plain-English explanation of any [step] found on [board] (public so
  /// every technique can be audited independently of play).
  String explainStep(SolveStep step, CandidateBoard board) =>
      _explain(step, board);

  String _explain(SolveStep s, CandidateBoard b) {
    final el = s.eliminations;
    final elDigits = el.map((e) => e.digit);
    final elCells = el.map((e) => e.cell);
    switch (s.technique) {
      case Technique.fullHouse:
        final p = s.placement!;
        final u = s.unit ?? unitContaining(s.pattern) ?? 0;
        return 'Full house: ${cellName(p.cell)} is the last empty cell in '
            '${unitName(u)}, so it must be ${p.digit}.';
      case Technique.nakedSingle:
        final p = s.placement!;
        return 'Naked single: every digit except ${p.digit} already appears in '
            'the row, column or box of ${cellName(p.cell)}.';
      case Technique.hiddenSingle:
        final p = s.placement!;
        final u = s.unit ?? unitContaining(s.pattern) ?? 0;
        return 'Hidden single: in ${unitName(u)}, ${p.digit} fits only in '
            '${cellName(p.cell)}.';
      case Technique.lockedPointing:
        final d = el.first.digit;
        final box = boxOf[s.pattern.first];
        final line = unitContaining(s.pattern.followedBy(elCells))!;
        return 'Locked candidates (pointing): in box ${box + 1}, $d can only go '
            'in ${_cells(s.pattern)}, all in ${unitName(line)}. Remove $d from '
            'the rest of that ${line < 9 ? 'row' : 'column'}: ${_cells(elCells)}.';
      case Technique.lockedClaiming:
        final d = el.first.digit;
        final line = s.unit ?? unitContaining(s.pattern)!;
        final box = boxOf[s.pattern.first];
        return 'Locked candidates (claiming): in ${unitName(line)}, $d can only '
            'go in box ${box + 1}. Remove $d from the other cells of that box: '
            '${_cells(elCells)}.';
      case Technique.nakedPair:
      case Technique.nakedTriple:
      case Technique.nakedQuad:
        var m = 0;
        for (final c in s.pattern) {
          m |= b.cands[c];
        }
        final u = s.unit ?? unitContaining(s.pattern.followedBy(elCells))!;
        final size = s.pattern.length;
        final name = const {2: 'pair', 3: 'triple', 4: 'quad'}[size];
        return 'Naked $name: ${_cells(s.pattern)} in ${unitName(u)} together '
            'hold only ${_digits(digitsOf(m))}. Those digits can be removed from '
            'the other cells of ${unitName(u)}: ${_cells(elCells)}.';
      case Technique.hiddenPair:
      case Technique.hiddenTriple:
      case Technique.hiddenQuad:
        var keep = 0;
        for (final c in s.pattern) {
          var removed = 0;
          for (final e in el) {
            if (e.cell == c) removed |= 1 << (e.digit - 1);
          }
          keep |= b.cands[c] & ~removed;
        }
        final u = s.unit ?? unitContaining(s.pattern)!;
        final size = s.pattern.length;
        final name = const {2: 'pair', 3: 'triple', 4: 'quad'}[size];
        return 'Hidden $name: in ${unitName(u)}, ${_digits(digitsOf(keep))} '
            'fit only in ${_cells(s.pattern)}. Other candidates can be removed '
            'from those cells (${_digits(elDigits)}).';
      case Technique.xWing:
      case Technique.swordfish:
      case Technique.jellyfish:
        final d = el.first.digit;
        final rows = s.pattern.map((c) => rowOf[c]).toSet();
        final cols = s.pattern.map((c) => colOf[c]).toSet();
        final baseIsRows = el.every((e) => cols.contains(colOf[e.cell]));
        final base = baseIsRows ? rows : cols;
        final cover = baseIsRows ? cols : rows;
        final baseName = baseIsRows ? 'rows' : 'columns';
        final coverName = baseIsRows ? 'columns' : 'rows';
        final title = s.technique == Technique.xWing
            ? 'X-Wing'
            : s.technique == Technique.swordfish
            ? 'Swordfish'
            : 'Jellyfish';
        return '$title: in $baseName ${_digits(base.map((x) => x + 1))}, $d '
            'appears only in $coverName ${_digits(cover.map((x) => x + 1))}. '
            'So $d can be removed from those $coverName elsewhere: '
            '${_cells(elCells)}.';
      case Technique.skyscraper:
        final d = el.first.digit;
        return 'Skyscraper on $d: two lines each have exactly two places for $d '
            '(${_cells(s.pattern)}) and share one end. One of the two free ends '
            'must be $d, so cells seeing both cannot be $d: ${_cells(elCells)}.';
      case Technique.twoStringKite:
        final d = el.first.digit;
        return '2-String Kite on $d: a row and a column each have exactly two '
            'places for $d (${_cells(s.pattern)}), linked inside one box. One of '
            'the far ends must be $d, so cells seeing both cannot be $d: '
            '${_cells(elCells)}.';
      case Technique.xyWing:
        final d = el.first.digit;
        final pivot = s.pattern.first;
        return 'XY-Wing: pivot ${cellName(pivot)} with wings '
            '${_cells(s.pattern.skip(1))}. Whatever the pivot is, one wing must '
            'be $d, so cells seeing both wings cannot be $d: ${_cells(elCells)}.';
      case Technique.xyzWing:
        final d = el.first.digit;
        final pivot = s.pattern.first;
        return 'XYZ-Wing: pivot ${cellName(pivot)} with wings '
            '${_cells(s.pattern.skip(1))}. One of these three cells must be $d, '
            'so cells seeing all three cannot be $d: ${_cells(elCells)}.';
    }
  }
}
