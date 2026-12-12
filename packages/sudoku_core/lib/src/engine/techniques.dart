/// Finders for human solving techniques. Each finder returns the first
/// applicable deduction in a fixed, deterministic scan order, or null.
///
/// Scan orders mirror qa_reference/sudoku_ref.py exactly; changing them
/// changes generated puzzles and breaks golden-vector tests.
library;

import 'candidate_board.dart';
import 'geometry.dart';
import 'technique.dart';

typedef Finder = SolveStep? Function(CandidateBoard b);

/// Finders in evaluation order, each tagged with its tier.
final List<(int, Finder)> finders = <(int, Finder)>[
  (0, findFullHouse),
  (0, findNakedSingle),
  (0, findHiddenSingle),
  (1, findLockedCandidates),
  (1, (b) => findNakedSubset(b, 2)),
  (1, (b) => findHiddenSubset(b, 2)),
  (2, (b) => findNakedSubset(b, 3)),
  (2, (b) => findFish(b, 2)),
  (2, (b) => findHiddenSubset(b, 3)),
  (2, (b) => findNakedSubset(b, 4)),
  (2, (b) => findHiddenSubset(b, 4)),
  (3, findSkyscraper),
  (3, findTwoStringKite),
  (3, findXyWing),
  (3, (b) => findFish(b, 3)),
  (3, findXyzWing),
  (3, (b) => findFish(b, 4)),
];

/// Lexicographic k-combinations of [items] (by index), matching Python's
/// recursive `_combos`.
Iterable<List<T>> combinations<T>(List<T> items, int k, [int start = 0]) sync* {
  if (k == 0) {
    yield <T>[];
    return;
  }
  for (var i = start; i <= items.length - k; i++) {
    for (final rest in combinations(items, k - 1, i + 1)) {
      yield <T>[items[i], ...rest];
    }
  }
}

List<int> _positions(CandidateBoard b, List<int> unit, int bit) => <int>[
  for (final i in unit)
    if (b.has(i, bit)) i,
];

// ------------------------------------------------------------------ singles

SolveStep? findFullHouse(CandidateBoard b) {
  for (final u in units) {
    var empty = -1;
    var count = 0;
    for (final i in u) {
      if (b.values[i] == 0) {
        count++;
        empty = i;
      }
    }
    if (count == 1 && popcount(b.cands[empty]) == 1) {
      return SolveStep.place(
        Technique.fullHouse,
        CellDigit(empty, digitsOf(b.cands[empty]).first),
        pattern: u,
        unit: units.indexOf(u),
      );
    }
  }
  return null;
}

SolveStep? findNakedSingle(CandidateBoard b) {
  for (var i = 0; i < cellCount; i++) {
    if (b.values[i] == 0 && popcount(b.cands[i]) == 1) {
      return SolveStep.place(
        Technique.nakedSingle,
        CellDigit(i, digitsOf(b.cands[i]).first),
        pattern: [i],
      );
    }
  }
  return null;
}

SolveStep? findHiddenSingle(CandidateBoard b) {
  for (final u in units) {
    for (var d = 0; d < 9; d++) {
      final pos = _positions(b, u, 1 << d);
      if (pos.length == 1) {
        return SolveStep.place(
          Technique.hiddenSingle,
          CellDigit(pos.first, d + 1),
          pattern: u,
          unit: units.indexOf(u),
        );
      }
    }
  }
  return null;
}

// ------------------------------------------------------------ intersections

SolveStep? findLockedCandidates(CandidateBoard b) {
  // Pointing: candidates of a digit in a box confined to one row/column.
  for (var bx = 0; bx < 9; bx++) {
    final u = units[18 + bx];
    for (var d = 0; d < 9; d++) {
      final bit = 1 << d;
      final pos = _positions(b, u, bit);
      if (pos.length < 2) continue;
      for (final orient in const [0, 1]) {
        final lineOf = orient == 0 ? rowOf : colOf;
        final first = lineOf[pos.first];
        if (!pos.every((p) => lineOf[p] == first)) continue;
        final line = units[(orient == 0 ? 0 : 9) + first];
        final el = <CellDigit>[
          for (final i in line)
            if (boxOf[i] != bx && b.has(i, bit)) CellDigit(i, d + 1),
        ];
        if (el.isNotEmpty) {
          return SolveStep.eliminate(
            Technique.lockedPointing,
            el,
            pattern: pos,
            unit: 18 + bx,
          );
        }
      }
    }
  }
  // Claiming: candidates of a digit in a line confined to one box.
  for (var ui = 0; ui < 18; ui++) {
    final u = units[ui];
    for (var d = 0; d < 9; d++) {
      final bit = 1 << d;
      final pos = _positions(b, u, bit);
      if (pos.length < 2) continue;
      final bx = boxOf[pos.first];
      if (!pos.every((p) => boxOf[p] == bx)) continue;
      final inLine = u.toSet();
      final el = <CellDigit>[
        for (final i in units[18 + bx])
          if (!inLine.contains(i) && b.has(i, bit)) CellDigit(i, d + 1),
      ];
      if (el.isNotEmpty) {
        return SolveStep.eliminate(
          Technique.lockedClaiming,
          el,
          pattern: pos,
          unit: ui,
        );
      }
    }
  }
  return null;
}

// ------------------------------------------------------------------ subsets

const _nakedNames = {
  2: Technique.nakedPair,
  3: Technique.nakedTriple,
  4: Technique.nakedQuad,
};
const _hiddenNames = {
  2: Technique.hiddenPair,
  3: Technique.hiddenTriple,
  4: Technique.hiddenQuad,
};

SolveStep? findNakedSubset(CandidateBoard b, int k) {
  for (final u in units) {
    final cells = <int>[
      for (final i in u)
        if (b.values[i] == 0 &&
            popcount(b.cands[i]) >= 2 &&
            popcount(b.cands[i]) <= k)
          i,
    ];
    if (cells.length < k) continue;
    for (final combo in combinations(cells, k)) {
      var m = 0;
      for (final i in combo) {
        m |= b.cands[i];
      }
      if (popcount(m) != k) continue;
      final el = <CellDigit>[];
      for (final i in u) {
        if (combo.contains(i) || b.values[i] != 0) continue;
        final hit = b.cands[i] & m;
        if (hit == 0) continue;
        for (final d in digitsOf(hit)) {
          el.add(CellDigit(i, d));
        }
      }
      if (el.isNotEmpty) {
        return SolveStep.eliminate(
          _nakedNames[k]!,
          el,
          pattern: combo,
          unit: units.indexOf(u),
        );
      }
    }
  }
  return null;
}

SolveStep? findHiddenSubset(CandidateBoard b, int k) {
  for (final u in units) {
    final empties = <int>[
      for (final i in u)
        if (b.values[i] == 0) i,
    ];
    if (empties.length <= k) continue;
    final pos = <int, List<int>>{};
    for (var d = 0; d < 9; d++) {
      final bit = 1 << d;
      final p = <int>[
        for (final i in empties)
          if ((b.cands[i] & bit) != 0) i,
      ];
      if (p.length >= 2 && p.length <= k) pos[d] = p;
    }
    final ds = pos.keys.toList()..sort();
    if (ds.length < k) continue;
    for (final combo in combinations(ds, k)) {
      final cellSet = <int>{for (final d in combo) ...pos[d]!};
      if (cellSet.length != k) continue;
      final cells = cellSet.toList()..sort();
      var keep = 0;
      for (final d in combo) {
        keep |= 1 << d;
      }
      final el = <CellDigit>[];
      for (final i in cells) {
        final extra = b.cands[i] & ~keep;
        for (final d in digitsOf(extra)) {
          el.add(CellDigit(i, d));
        }
      }
      if (el.isNotEmpty) {
        return SolveStep.eliminate(
          _hiddenNames[k]!,
          el,
          pattern: cells,
          unit: units.indexOf(u),
        );
      }
    }
  }
  return null;
}

// --------------------------------------------------------------------- fish

const _fishNames = {
  2: Technique.xWing,
  3: Technique.swordfish,
  4: Technique.jellyfish,
};

SolveStep? findFish(CandidateBoard b, int n) {
  for (var d = 0; d < 9; d++) {
    final bit = 1 << d;
    for (final orient in const [0, 1]) {
      // orient 0: base = rows, cover = columns; orient 1: the transpose.
      final lines = <(int, int)>[];
      for (var li = 0; li < 9; li++) {
        final u = units[orient == 0 ? li : 9 + li];
        final pos = _positions(b, u, bit);
        if (pos.length >= 2 && pos.length <= n) {
          var covers = 0;
          for (final i in pos) {
            covers |= 1 << (orient == 0 ? colOf[i] : rowOf[i]);
          }
          lines.add((li, covers));
        }
      }
      if (lines.length < n) continue;
      for (final combo in combinations(lines, n)) {
        var cov = 0;
        for (final l in combo) {
          cov |= l.$2;
        }
        if (popcount(cov) != n) continue;
        final base = <int>{for (final l in combo) l.$1};
        final el = <CellDigit>[];
        final pattern = <int>[];
        for (var x = 0; x < 9; x++) {
          if ((cov >> x) & 1 == 0) continue;
          final u = orient == 0 ? units[9 + x] : units[x];
          for (final i in u) {
            final line = orient == 0 ? rowOf[i] : colOf[i];
            if (!b.has(i, bit)) continue;
            if (base.contains(line)) {
              pattern.add(i);
            } else {
              el.add(CellDigit(i, d + 1));
            }
          }
        }
        if (el.isNotEmpty) {
          return SolveStep.eliminate(_fishNames[n]!, el, pattern: pattern);
        }
      }
    }
  }
  return null;
}

// ------------------------------------------------------ single-digit chains

List<int> _commonPeerTargets(CandidateBoard b, List<int> ends, int bit) {
  final out = <int>[];
  for (var i = 0; i < cellCount; i++) {
    if (!b.has(i, bit) || ends.contains(i)) continue;
    var all = true;
    for (final e in ends) {
      if (!sees(i, e)) {
        all = false;
        break;
      }
    }
    if (all) out.add(i);
  }
  return out;
}

SolveStep? findSkyscraper(CandidateBoard b) {
  for (var d = 0; d < 9; d++) {
    final bit = 1 << d;
    for (final orient in const [0, 1]) {
      final pairs = <List<int>>[];
      for (var li = 0; li < 9; li++) {
        final pos = _positions(b, units[orient == 0 ? li : 9 + li], bit);
        if (pos.length == 2) pairs.add(pos);
      }
      final cross = orient == 0 ? colOf : rowOf;
      for (var a = 0; a < pairs.length; a++) {
        for (var c = a + 1; c < pairs.length; c++) {
          final p = pairs[a];
          final q = pairs[c];
          for (var x = 0; x < 2; x++) {
            for (var y = 0; y < 2; y++) {
              if (cross[p[x]] == cross[q[y]] &&
                  cross[p[1 - x]] != cross[q[1 - y]]) {
                final ends = [p[1 - x], q[1 - y]];
                final el = _commonPeerTargets(b, ends, bit);
                if (el.isNotEmpty) {
                  return SolveStep.eliminate(
                    Technique.skyscraper,
                    [for (final i in el) CellDigit(i, d + 1)],
                    pattern: [...p, ...q],
                  );
                }
              }
            }
          }
        }
      }
    }
  }
  return null;
}

SolveStep? findTwoStringKite(CandidateBoard b) {
  for (var d = 0; d < 9; d++) {
    final bit = 1 << d;
    final rows = <List<int>>[];
    final cols = <List<int>>[];
    for (var li = 0; li < 9; li++) {
      final pr = _positions(b, units[li], bit);
      if (pr.length == 2) rows.add(pr);
      final pc = _positions(b, units[9 + li], bit);
      if (pc.length == 2) cols.add(pc);
    }
    for (final r in rows) {
      for (final c in cols) {
        if (r.contains(c[0]) || r.contains(c[1])) continue;
        for (var x = 0; x < 2; x++) {
          for (var y = 0; y < 2; y++) {
            if (boxOf[r[x]] != boxOf[c[y]]) continue;
            final ends = [r[1 - x], c[1 - y]];
            final el = _commonPeerTargets(b, ends, bit);
            if (el.isNotEmpty) {
              return SolveStep.eliminate(
                Technique.twoStringKite,
                [for (final i in el) CellDigit(i, d + 1)],
                pattern: [...r, ...c],
              );
            }
          }
        }
      }
    }
  }
  return null;
}

// -------------------------------------------------------------------- wings

SolveStep? findXyWing(CandidateBoard b) {
  final bivalue = <int>[
    for (var i = 0; i < cellCount; i++)
      if (b.values[i] == 0 && popcount(b.cands[i]) == 2) i,
  ];
  for (final pv in bivalue) {
    final pm = b.cands[pv];
    final wings = <int>[
      for (final w in bivalue)
        if (w != pv && sees(pv, w) && popcount(b.cands[w] & pm) == 1) w,
    ];
    for (var a = 0; a < wings.length; a++) {
      for (var c = a + 1; c < wings.length; c++) {
        final w1 = wings[a];
        final w2 = wings[c];
        final m1 = b.cands[w1];
        final m2 = b.cands[w2];
        if (m1 == m2) continue;
        final z = m1 & m2 & ~pm & allDigits;
        if (popcount(z) != 1) continue;
        if ((m1 & pm) == (m2 & pm)) continue;
        final el = _commonPeerTargets(b, [w1, w2], z)..remove(pv);
        if (el.isNotEmpty) {
          final dz = digitsOf(z).first;
          return SolveStep.eliminate(
            Technique.xyWing,
            [for (final i in el) CellDigit(i, dz)],
            pattern: [pv, w1, w2],
          );
        }
      }
    }
  }
  return null;
}

SolveStep? findXyzWing(CandidateBoard b) {
  for (var pv = 0; pv < cellCount; pv++) {
    if (b.values[pv] != 0 || popcount(b.cands[pv]) != 3) continue;
    final pm = b.cands[pv];
    final wings = <int>[
      for (final w in peers[pv])
        if (b.values[w] == 0 &&
            popcount(b.cands[w]) == 2 &&
            (b.cands[w] & ~pm & allDigits) == 0)
          w,
    ];
    for (var a = 0; a < wings.length; a++) {
      for (var c = a + 1; c < wings.length; c++) {
        final w1 = wings[a];
        final w2 = wings[c];
        if (b.cands[w1] == b.cands[w2]) continue;
        final z = b.cands[w1] & b.cands[w2];
        if (popcount(z) != 1) continue;
        final el = _commonPeerTargets(b, [pv, w1, w2], z);
        if (el.isNotEmpty) {
          final dz = digitsOf(z).first;
          return SolveStep.eliminate(
            Technique.xyzWing,
            [for (final i in el) CellDigit(i, dz)],
            pattern: [pv, w1, w2],
          );
        }
      }
    }
  }
  return null;
}
