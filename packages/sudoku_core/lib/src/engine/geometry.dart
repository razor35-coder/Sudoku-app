/// Static 9x9 Sudoku geometry: rows, columns, boxes, units, peers and
/// candidate bitmask helpers.
///
/// Cells are indexed 0..80 in row-major order. Candidate sets are 9-bit masks
/// where bit (d - 1) represents digit d.
library;

/// Mask with all nine digits set.
const int allDigits = 0x1FF;

/// Number of cells on the board.
const int cellCount = 81;

/// Row index (0..8) of each cell.
final List<int> rowOf = List<int>.unmodifiable(
  List<int>.generate(cellCount, (i) => i ~/ 9),
);

/// Column index (0..8) of each cell.
final List<int> colOf = List<int>.unmodifiable(
  List<int>.generate(cellCount, (i) => i % 9),
);

/// Box index (0..8) of each cell.
final List<int> boxOf = List<int>.unmodifiable(
  List<int>.generate(cellCount, (i) => (i ~/ 27) * 3 + (i % 9) ~/ 3),
);

/// 27 units: indices 0..8 rows, 9..17 columns, 18..26 boxes.
/// Each unit lists its cells in ascending order.
final List<List<int>> units = List<List<int>>.unmodifiable(_buildUnits());

/// The 20 peers of each cell, ascending.
final List<List<int>> peers = List<List<int>>.unmodifiable(_buildPeers());

List<List<int>> _buildUnits() {
  final result = <List<int>>[];
  for (var r = 0; r < 9; r++) {
    result.add(List<int>.unmodifiable([for (var c = 0; c < 9; c++) r * 9 + c]));
  }
  for (var c = 0; c < 9; c++) {
    result.add(List<int>.unmodifiable([for (var r = 0; r < 9; r++) r * 9 + c]));
  }
  for (var b = 0; b < 9; b++) {
    final br = (b ~/ 3) * 3;
    final bc = (b % 3) * 3;
    result.add(
      List<int>.unmodifiable([
        for (var i = 0; i < 3; i++)
          for (var j = 0; j < 3; j++) (br + i) * 9 + bc + j,
      ]),
    );
  }
  return result;
}

List<List<int>> _buildPeers() {
  final rows = _buildUnits();
  return List<List<int>>.generate(cellCount, (i) {
    final set = <int>{
      ...rows[rowOf[i]],
      ...rows[9 + colOf[i]],
      ...rows[18 + boxOf[i]],
    }..remove(i);
    final list = set.toList()..sort();
    return List<int>.unmodifiable(list);
  });
}

final List<int> _popTable = List<int>.unmodifiable(
  List<int>.generate(512, (m) {
    var c = 0;
    var x = m;
    while (x != 0) {
      c += x & 1;
      x >>= 1;
    }
    return c;
  }),
);

/// Number of digits in a 9-bit candidate mask.
int popcount(int mask) => _popTable[mask & allDigits];

/// Digits (1..9, ascending) contained in [mask].
List<int> digitsOf(int mask) => <int>[
  for (var d = 0; d < 9; d++)
    if ((mask >> d) & 1 == 1) d + 1,
];

/// Bit for digit [d] (1..9).
int bitOf(int d) => 1 << (d - 1);

/// Whether two distinct cells share a row, column or box.
bool sees(int a, int b) =>
    a != b &&
    (rowOf[a] == rowOf[b] || colOf[a] == colOf[b] || boxOf[a] == boxOf[b]);
