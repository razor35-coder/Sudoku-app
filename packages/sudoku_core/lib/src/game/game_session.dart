/// Game domain: a single play-through of a [Puzzle].
///
/// UI-agnostic and synchronous. The Flutter layer wraps it (e.g. in a
/// Riverpod Notifier) and listens to [revision]. Every mutating action is
/// recorded as an undoable [GameCommand] made of per-cell before/after
/// snapshots, which keeps undo/redo exact and trivially serializable.
library;

import '../engine/geometry.dart';
import '../engine/hint.dart';
import '../engine/puzzle.dart';

typedef Clock = DateTime Function();

enum GameStatus { playing, paused, completed, failed }

enum InputMode { value, notes }

/// Snapshot of one cell before and after a command.
class CellChange {
  const CellChange(
    this.cell,
    this.beforeValue,
    this.beforeNotes,
    this.afterValue,
    this.afterNotes,
  );

  final int cell;
  final int beforeValue;
  final int beforeNotes;
  final int afterValue;
  final int afterNotes;

  List<int> toJson() => [cell, beforeValue, beforeNotes, afterValue, afterNotes];

  factory CellChange.fromJson(List<dynamic> j) => CellChange(
        j[0] as int,
        j[1] as int,
        j[2] as int,
        j[3] as int,
        j[4] as int,
      );
}

enum CommandKind { setValue, toggleNote, erase, autoNotes, clearNotes }

class GameCommand {
  const GameCommand(this.kind, this.changes,
      {this.selectedBefore, this.selectedAfter});
  final CommandKind kind;
  final List<CellChange> changes;

  /// Selection before/after the command; restored by undo/redo.
  final int? selectedBefore;
  final int? selectedAfter;

  Map<String, Object?> toJson() => {
        'k': kind.name,
        'c': [for (final c in changes) c.toJson()],
        'sb': selectedBefore,
        'sa': selectedAfter,
      };

  factory GameCommand.fromJson(Map<String, dynamic> j) => GameCommand(
        CommandKind.values.byName(j['k'] as String),
        [
          for (final c in j['c'] as List<dynamic>)
            CellChange.fromJson(c as List<dynamic>),
        ],
        selectedBefore: j['sb'] as int?,
        selectedAfter: j['sa'] as int?,
      );
}

/// Immutable, comparable view of the complete restorable game state.
class GameSnapshot {
  GameSnapshot({
    required List<int> values,
    required List<int> notes,
    required this.selected,
    required this.mistakes,
    required this.hintsUsed,
    required this.status,
  })  : values = List<int>.unmodifiable(values),
        notes = List<int>.unmodifiable(notes);

  final List<int> values;
  final List<int> notes;
  final int? selected;
  final int mistakes;
  final int hintsUsed;
  final GameStatus status;

  /// Board part only (values, notes, selection, status) — what undo/redo
  /// restores. Counters are monotonic session statistics.
  bool sameBoard(GameSnapshot o) =>
      _eq(values, o.values) &&
      _eq(notes, o.notes) &&
      selected == o.selected &&
      status == o.status;

  static bool _eq(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  bool operator ==(Object other) =>
      other is GameSnapshot &&
      sameBoard(other) &&
      mistakes == other.mistakes &&
      hintsUsed == other.hintsUsed;

  @override
  int get hashCode => Object.hash(Object.hashAll(values), Object.hashAll(notes),
      selected, mistakes, hintsUsed, status);
}

/// Result of a value entry, for UI feedback (haptics, animation, sound).
enum EntryResult { ignored, placed, mistake, cleared, completed, failed }

class GameSettings {
  const GameSettings({
    this.autoRemoveNotes = true,
    this.mistakeLimit = 3,
    this.countMistakes = true,
  });

  /// Remove a placed digit from notes in the same row, column and box.
  final bool autoRemoveNotes;

  /// Game ends after this many mistakes; null = unlimited.
  final int? mistakeLimit;

  /// When false, wrong entries are accepted silently (no counter).
  final bool countMistakes;

  Map<String, Object?> toJson() => {
        'autoRemoveNotes': autoRemoveNotes,
        'mistakeLimit': mistakeLimit,
        'countMistakes': countMistakes,
      };

  /// Strict: all keys required with correct types; `mistakeLimit` is null
  /// or >= 1. Throws [FormatException] otherwise.
  factory GameSettings.fromJson(Map<String, dynamic> j) {
    final auto = j['autoRemoveNotes'];
    final limit = j['mistakeLimit'];
    final count = j['countMistakes'];
    if (auto is! bool || count is! bool) {
      throw const FormatException('invalid settings flags');
    }
    if (!j.containsKey('mistakeLimit') ||
        (limit != null && (limit is! int || limit < 1))) {
      throw const FormatException('invalid mistakeLimit');
    }
    return GameSettings(
      autoRemoveNotes: auto,
      mistakeLimit: limit as int?,
      countMistakes: count,
    );
  }
}

class GameSession {
  GameSession(
    this.puzzle, {
    this.settings = const GameSettings(),
    Clock? clock,
  })  : _clock = clock ?? DateTime.now,
        _values = List<int>.of(puzzle.givens),
        _notes = List<int>.filled(cellCount, 0) {
    _resumedAt = _clock();
  }

  /// Maximum undo history kept (and persisted).
  static const int historyLimit = 500;

  /// Persistence schema version.
  static const int schemaVersion = 1;

  final Puzzle puzzle;
  final GameSettings settings;
  final Clock _clock;

  final List<int> _values;
  final List<int> _notes;
  final List<GameCommand> _undo = <GameCommand>[];
  final List<GameCommand> _redo = <GameCommand>[];

  GameStatus _status = GameStatus.playing;
  int _mistakes = 0;
  int _hintsUsed = 0;
  Duration _accumulated = Duration.zero;
  DateTime? _resumedAt;
  int? _selected;
  InputMode inputMode = InputMode.value;
  int _revision = 0;

  // ---------------------------------------------------------------- queries

  GameStatus get status => _status;
  bool get isActive => _status == GameStatus.playing;
  bool get isFinished =>
      _status == GameStatus.completed || _status == GameStatus.failed;
  int get mistakes => _mistakes;

  /// Number of hints requested in this session (monotonic).
  int get hintsUsed => _hintsUsed;

  /// Complete restorable state, for tests, debugging and analytics.
  GameSnapshot snapshot() => GameSnapshot(
        values: _values,
        notes: _notes,
        selected: _selected,
        mistakes: _mistakes,
        hintsUsed: _hintsUsed,
        status: _status,
      );

  /// Increments on every state change; UI can use it for cheap rebuilds.
  int get revision => _revision;

  int? get selectedCell => _selected;
  int value(int cell) => _values[cell];
  List<int> get values => List<int>.unmodifiable(_values);
  bool isGiven(int cell) => puzzle.isGiven(cell);

  /// Notes of [cell] as a 9-bit mask.
  int notesMask(int cell) => _notes[cell];
  bool hasNote(int cell, int digit) => (_notes[cell] >> (digit - 1)) & 1 == 1;
  List<int> notes(int cell) => digitsOf(_notes[cell]);

  bool get canUndo => _undo.isNotEmpty && isActive;
  bool get canRedo => _redo.isNotEmpty && isActive;

  /// Whether the entered value at [cell] differs from the solution.
  bool isWrong(int cell) =>
      _values[cell] != 0 && _values[cell] != puzzle.solution[cell];

  /// Cells whose value duplicates a peer's value (rule conflicts).
  Set<int> conflicts() {
    final out = <int>{};
    for (var i = 0; i < cellCount; i++) {
      final v = _values[i];
      if (v == 0) continue;
      for (final p in peers[i]) {
        if (_values[p] == v) {
          out.add(i);
          break;
        }
      }
    }
    return out;
  }

  /// Cells containing [digit] (for same-number highlighting).
  List<int> cellsWithDigit(int digit) =>
      [for (var i = 0; i < cellCount; i++) if (_values[i] == digit) i];

  /// Cells sharing a row, column or box with [cell] (for area highlighting).
  List<int> relatedCells(int cell) => peers[cell];

  /// How many more correct placements of each digit remain (index 1..9).
  /// Index 0 is unused. Counts only cells equal to the solution.
  List<int> remainingPerDigit() {
    final left = List<int>.filled(10, 9);
    left[0] = 0;
    for (var i = 0; i < cellCount; i++) {
      final v = _values[i];
      if (v != 0 && v == puzzle.solution[i]) left[v]--;
    }
    return left;
  }

  int get filledCount => _values.where((v) => v != 0).length;

  double get progress {
    final open = cellCount - puzzle.givensCount;
    if (open == 0) return 1;
    var correct = 0;
    for (var i = 0; i < cellCount; i++) {
      if (!puzzle.isGiven(i) && _values[i] == puzzle.solution[i]) correct++;
    }
    return correct / open;
  }

  /// Elapsed play time (excludes paused periods).
  Duration get elapsed {
    final r = _resumedAt;
    if (_status == GameStatus.playing && r != null) {
      final delta = _clock().difference(r);
      return _accumulated + (delta.isNegative ? Duration.zero : delta);
    }
    return _accumulated;
  }

  // ---------------------------------------------------------------- selection

  void select(int? cell) {
    if (cell != null && (cell < 0 || cell >= cellCount)) {
      throw RangeError.range(cell, 0, cellCount - 1, 'cell');
    }
    if (_selected == cell) return;
    _selected = cell;
    _touch();
  }

  void toggleInputMode() {
    inputMode =
        inputMode == InputMode.value ? InputMode.notes : InputMode.value;
    _touch();
  }

  // ---------------------------------------------------------------- actions

  /// Routes a number-pad press according to [inputMode].
  EntryResult input(int digit) {
    final cell = _selected;
    if (cell == null) return EntryResult.ignored;
    return inputMode == InputMode.notes
        ? (toggleNote(cell, digit) ? EntryResult.placed : EntryResult.ignored)
        : enterValue(cell, digit);
  }

  /// Places [digit] at [cell]. Re-entering the same digit clears the cell.
  EntryResult enterValue(int cell, int digit) {
    _checkDigit(digit);
    if (!isActive || isGiven(cell)) return EntryResult.ignored;
    if (_values[cell] == digit) {
      _commit(CommandKind.erase, {cell: (0, _notes[cell])});
      return EntryResult.cleared;
    }
    final after = <int, (int, int)>{cell: (digit, 0)};
    if (settings.autoRemoveNotes) {
      final bit = 1 << (digit - 1);
      for (final p in peers[cell]) {
        if (_values[p] == 0 && (_notes[p] & bit) != 0) {
          after[p] = (0, _notes[p] & ~bit);
        }
      }
    }
    _commit(CommandKind.setValue, after);

    if (digit != puzzle.solution[cell] && settings.countMistakes) {
      _mistakes++;
      final limit = settings.mistakeLimit;
      if (limit != null && _mistakes >= limit) {
        _finish(GameStatus.failed);
        return EntryResult.failed;
      }
      _touch();
      return EntryResult.mistake;
    }
    if (_isSolved()) {
      _finish(GameStatus.completed);
      return EntryResult.completed;
    }
    return EntryResult.placed;
  }

  /// Toggles a pencil mark. Returns false when not applicable.
  bool toggleNote(int cell, int digit) {
    _checkDigit(digit);
    if (!isActive || isGiven(cell) || _values[cell] != 0) return false;
    _commit(CommandKind.toggleNote, {
      cell: (0, _notes[cell] ^ (1 << (digit - 1))),
    });
    return true;
  }

  /// Clears value and notes of [cell] (or the selected cell).
  bool erase([int? cell]) {
    final c = cell ?? _selected;
    if (c == null || !isActive || isGiven(c)) return false;
    if (_values[c] == 0 && _notes[c] == 0) return false;
    _commit(CommandKind.erase, {c: (0, 0)});
    return true;
  }

  /// Fills notes of every empty cell with candidates consistent with the
  /// currently placed values (one undoable step).
  bool fillAutoNotes() {
    if (!isActive) return false;
    final after = <int, (int, int)>{};
    for (var i = 0; i < cellCount; i++) {
      if (_values[i] != 0) continue;
      var used = 0;
      for (final p in peers[i]) {
        final v = _values[p];
        if (v != 0) used |= 1 << (v - 1);
      }
      final m = ~used & allDigits;
      if (m != _notes[i]) after[i] = (0, m);
    }
    if (after.isEmpty) return false;
    _commit(CommandKind.autoNotes, after);
    return true;
  }

  /// Removes all notes (one undoable step).
  bool clearAllNotes() {
    if (!isActive) return false;
    final after = <int, (int, int)>{
      for (var i = 0; i < cellCount; i++)
        if (_notes[i] != 0) i: (_values[i], 0),
    };
    if (after.isEmpty) return false;
    _commit(CommandKind.clearNotes, after);
    return true;
  }

  /// Next hint for the current board (see [HintEngine]); null when solved or
  /// not playing. Counts toward [hintsUsed]. Does not modify the board.
  Hint? requestHint() {
    if (!isActive) return null;
    final h = const HintEngine().next(
      solution: puzzle.solution,
      values: _values,
      notes: _notes,
    );
    if (h != null) {
      _hintsUsed++;
      _touch();
    }
    return h;
  }

  /// Undo restores the complete board state before the last command: values
  /// and notes of every affected cell (including notes removed automatically
  /// by a placement) and the selection. The mistake and hint counters are
  /// intentionally monotonic (otherwise the mistake limit could be bypassed
  /// by undoing); see docs/architecture/ENGINE_SPECIFICATION.md.
  bool undo() {
    if (!canUndo) return false;
    final cmd = _undo.removeLast();
    for (final c in cmd.changes.reversed) {
      _values[c.cell] = c.beforeValue;
      _notes[c.cell] = c.beforeNotes;
    }
    _selected = cmd.selectedBefore;
    _redo.add(cmd);
    _touch();
    return true;
  }

  bool redo() {
    if (!canRedo) return false;
    final cmd = _redo.removeLast();
    for (final c in cmd.changes) {
      _values[c.cell] = c.afterValue;
      _notes[c.cell] = c.afterNotes;
    }
    _selected = cmd.selectedAfter;
    _undo.add(cmd);
    if (_isSolved()) {
      _finish(GameStatus.completed);
    } else {
      _touch();
    }
    return true;
  }

  // ---------------------------------------------------------------- timer

  void pause() {
    if (_status != GameStatus.playing) return;
    _accumulated = elapsed;
    _resumedAt = null;
    _status = GameStatus.paused;
    _touch();
  }

  void resume() {
    if (_status != GameStatus.paused) return;
    _resumedAt = _clock();
    _status = GameStatus.playing;
    _touch();
  }

  // ---------------------------------------------------------------- internals

  void _checkDigit(int d) {
    if (d < 1 || d > 9) throw RangeError.range(d, 1, 9, 'digit');
  }

  void _commit(CommandKind kind, Map<int, (int, int)> after) {
    final keys = after.keys.toList()..sort();
    final changes = <CellChange>[
      for (final cell in keys)
        CellChange(cell, _values[cell], _notes[cell], after[cell]!.$1,
            after[cell]!.$2),
    ];
    for (final c in changes) {
      _values[c.cell] = c.afterValue;
      _notes[c.cell] = c.afterNotes;
    }
    _undo.add(GameCommand(kind, changes,
        selectedBefore: _selected, selectedAfter: _selected));
    if (_undo.length > historyLimit) _undo.removeAt(0);
    _redo.clear();
    _touch();
  }

  bool _hasWrongEntry() {
    for (var i = 0; i < cellCount; i++) {
      if (_values[i] != 0 && _values[i] != puzzle.solution[i]) return true;
    }
    return false;
  }

  bool _isSolved() {
    for (var i = 0; i < cellCount; i++) {
      if (_values[i] != puzzle.solution[i]) return false;
    }
    return true;
  }

  void _finish(GameStatus s) {
    _accumulated = elapsed;
    _resumedAt = null;
    _status = s;
    _redo.clear();
    _touch();
  }

  void _touch() => _revision++;

  // ---------------------------------------------------------------- persistence

  /// Serializes the full session. A playing session is stored as paused so
  /// time spent outside the app is never counted.
  Map<String, Object?> toJson() => {
        'schema': schemaVersion,
        'puzzle': puzzle.toJson(),
        'settings': settings.toJson(),
        'values': formatGrid(_values),
        'notes': List<int>.of(_notes),
        'mistakes': _mistakes,
        'hintsUsed': _hintsUsed,
        'elapsedMs': elapsed.inMilliseconds,
        'status': (_status == GameStatus.playing ? GameStatus.paused : _status)
            .name,
        'selected': _selected,
        'inputMode': inputMode.name,
        'undo': [for (final c in _undo) c.toJson()],
        'redo': [for (final c in _redo) c.toJson()],
      };

  /// Restores a saved session. Any malformed, inconsistent or tampered input
  /// is rejected with a [FormatException] (never a TypeError/RangeError).
  factory GameSession.fromJson(Map<String, dynamic> j, {Clock? clock}) {
    try {
      return _fromJson(j, clock);
    } on FormatException {
      rethrow;
    } on Object catch (e) {
      throw FormatException('corrupt session: $e');
    }
  }

  /// Longest elapsed time accepted from a save (sanity bound).
  static const Duration maxElapsed = Duration(days: 3650);

  static GameSession _fromJson(Map<String, dynamic> j, Clock? clock) {
    final schema = j['schema'];
    if (schema is! int || schema < 1) {
      throw const FormatException('missing or invalid session schema');
    }
    if (schema > schemaVersion) {
      throw FormatException('unsupported session schema $schema');
    }
    T req<T>(String key) {
      final v = j[key];
      if (v is! T) throw FormatException('missing or invalid "$key"');
      return v;
    }

    final puzzle = Puzzle.fromJson(
      Map<String, Object?>.from(req<Map<dynamic, dynamic>>('puzzle')),
    );
    final settings = GameSettings.fromJson(
      Map<String, dynamic>.from(req<Map<dynamic, dynamic>>('settings')),
    );
    final s = GameSession(puzzle, settings: settings, clock: clock);

    // Board: strict grid, givens intact, notes in range and only on empties.
    final values = parseGridStrict(req<String>('values'));
    final rawNotes = req<List<dynamic>>('notes');
    if (rawNotes.length != cellCount) {
      throw const FormatException('saved notes must have 81 entries');
    }
    for (var i = 0; i < cellCount; i++) {
      final n = rawNotes[i];
      if (n is! int || n < 0 || n > allDigits) {
        throw FormatException('invalid notes mask at cell $i');
      }
      if (puzzle.isGiven(i) && values[i] != puzzle.givens[i]) {
        throw const FormatException('saved values contradict givens');
      }
      if (values[i] != 0 && n != 0) {
        throw FormatException('notes on a filled cell at $i');
      }
      s._values[i] = values[i];
      s._notes[i] = n;
    }

    // Counters and duration: integers in range.
    final mistakes = req<int>('mistakes');
    final hints = req<int>('hintsUsed');
    final elapsedMs = req<int>('elapsedMs');
    if (mistakes < 0 || hints < 0) {
      throw const FormatException('counters must be >= 0');
    }
    if (elapsedMs < 0 || elapsedMs > maxElapsed.inMilliseconds) {
      throw const FormatException('elapsed time out of range');
    }
    s._mistakes = mistakes;
    s._hintsUsed = hints;
    s._accumulated = Duration(milliseconds: elapsedMs);

    final sel = j['selected'];
    if (sel != null && (sel is! int || sel < 0 || sel >= cellCount)) {
      throw const FormatException('selected cell out of range');
    }
    s._selected = sel as int?;
    final mode = InputMode.values.where((m) => m.name == j['inputMode']);
    if (mode.isEmpty) throw const FormatException('invalid inputMode');
    s.inputMode = mode.first;

    // Status must be consistent with the board and the counters.
    final st = GameStatus.values.where((x) => x.name == j['status']);
    if (st.isEmpty) throw const FormatException('invalid status');
    final status = st.first;
    final solved = s._isSolved();
    final limit = settings.mistakeLimit;
    final limitReached = limit != null && mistakes >= limit;
    switch (status) {
      case GameStatus.completed:
        if (!solved) {
          throw const FormatException('completed status on unsolved board');
        }
        if (limitReached) {
          throw const FormatException('completed status at the mistake limit');
        }
      case GameStatus.failed:
        if (!limitReached) {
          throw const FormatException('failed status below mistake limit');
        }
        if (solved || !s._hasWrongEntry()) {
          throw const FormatException('failed status without a wrong entry');
        }
      case GameStatus.playing:
      case GameStatus.paused:
        if (solved) throw const FormatException('solved board not completed');
        if (limitReached) {
          throw const FormatException('mistake limit reached but not failed');
        }
    }
    // A session is never restored running: time while closed must not count.
    s._status = status == GameStatus.playing ? GameStatus.paused : status;
    s._resumedAt = null;

    // History: entries valid and chained consistently with the board.
    for (final key in const ['undo', 'redo']) {
      final target = key == 'undo' ? s._undo : s._redo;
      for (final c in req<List<dynamic>>(key)) {
        if (c is! Map<dynamic, dynamic>) {
          throw const FormatException('invalid history entry');
        }
        final cmd = GameCommand.fromJson(Map<String, dynamic>.from(c));
        _checkCommand(cmd, puzzle);
        target.add(cmd);
      }
    }
    if (s._undo.length > historyLimit) {
      throw const FormatException('undo history longer than the limit');
    }
    s._verifyHistoryChain();
    return s;
  }

  /// Verifies that undoing the whole undo stack and redoing the whole redo
  /// stack are consistent with the current board, cell by cell. A history
  /// that does not chain (tampered or corrupted) is rejected, so undo/redo can
  /// never write unexpected values.
  void _verifyHistoryChain() {
    final v = List<int>.of(_values);
    final n = List<int>.of(_notes);
    for (final cmd in _undo.reversed) {
      for (final c in cmd.changes.reversed) {
        if (v[c.cell] != c.afterValue || n[c.cell] != c.afterNotes) {
          throw const FormatException('undo history does not match board');
        }
        v[c.cell] = c.beforeValue;
        n[c.cell] = c.beforeNotes;
        if (v[c.cell] != 0 && n[c.cell] != 0) {
          throw const FormatException('undo history puts notes on a value');
        }
      }
    }
    v.setAll(0, _values);
    n.setAll(0, _notes);
    for (final cmd in _redo.reversed) {
      for (final c in cmd.changes) {
        if (v[c.cell] != c.beforeValue || n[c.cell] != c.beforeNotes) {
          throw const FormatException('redo history does not match board');
        }
        v[c.cell] = c.afterValue;
        n[c.cell] = c.afterNotes;
        if (v[c.cell] != 0 && n[c.cell] != 0) {
          throw const FormatException('redo history puts notes on a value');
        }
      }
    }
  }

  static void _checkCommand(GameCommand cmd, Puzzle puzzle) {
    bool okCell(int? c) => c == null || (c >= 0 && c < cellCount);
    if (!okCell(cmd.selectedBefore) || !okCell(cmd.selectedAfter)) {
      throw const FormatException('history selection out of range');
    }
    for (final c in cmd.changes) {
      final valid = c.cell >= 0 &&
          c.cell < cellCount &&
          !puzzle.isGiven(c.cell) &&
          c.beforeValue >= 0 &&
          c.beforeValue <= 9 &&
          c.afterValue >= 0 &&
          c.afterValue <= 9 &&
          c.beforeNotes & ~allDigits == 0 &&
          c.afterNotes & ~allDigits == 0;
      if (!valid) throw const FormatException('invalid history entry');
    }
  }
}
