import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sudoku_core/sudoku_core.dart';

import 'storage.dart';

/// Where a game lives: one slot per difficulty, plus one per daily puzzle.
@immutable
class GameSlot {
  const GameSlot.level(Difficulty this.difficulty) : dailyDay = null;
  const GameSlot.daily(String this.dailyDay) : difficulty = null;

  final Difficulty? difficulty;

  /// yyyy-mm-dd for daily puzzles.
  final String? dailyDay;

  bool get isDaily => dailyDay != null;

  String get key =>
      isDaily ? 'game.daily.$dailyDay' : 'game.level.${difficulty!.name}';

  static GameSlot? fromKey(String key) {
    if (key.startsWith('game.daily.')) {
      return GameSlot.daily(key.substring('game.daily.'.length));
    }
    if (key.startsWith('game.level.')) {
      final name = key.substring('game.level.'.length);
      final d = Difficulty.values.where((x) => x.name == name);
      return d.isEmpty ? null : GameSlot.level(d.first);
    }
    return null;
  }

  @override
  bool operator ==(Object other) => other is GameSlot && other.key == key;

  @override
  int get hashCode => key.hashCode;
}

/// Persists sessions as JSON. Corrupted saves are discarded (never repaired),
/// because GameSession.fromJson rejects anything inconsistent.
class GameRepository {
  GameRepository(this._store);

  /// Legacy single "last game" pointer (read for migration only).
  static const _lastKey = 'game.last';

  /// Slot keys, most recently saved first.
  static const _recentKey = 'game.recent';
  final KeyValueStore _store;

  Future<void> save(GameSlot slot, GameSession s) async {
    await _store.setString(slot.key, jsonEncode(s.toJson()));
    final recent = _recent()..remove(slot.key);
    recent.insert(0, slot.key);
    await _store.setString(_recentKey, jsonEncode(recent));
  }

  List<String> _recent() {
    final raw = _store.getString(_recentKey);
    if (raw != null) {
      try {
        final l = jsonDecode(raw);
        if (l is List<dynamic>) {
          return [for (final x in l) if (x is String && GameSlot.fromKey(x) != null) x];
        }
      } on FormatException {
        // fall through to the legacy pointer
      }
    }
    final last = _store.getString(_lastKey);
    return [if (last != null && GameSlot.fromKey(last) != null) last];
  }

  GameSession? load(GameSlot slot) {
    final raw = _store.getString(slot.key);
    if (raw == null) return null;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      return GameSession.fromJson(j);
    } on Object catch (e) {
      debugPrint('Discarding unreadable save ${slot.key}: $e');
      unawaited(_store.remove(slot.key));
      return null;
    }
  }

  Future<void> delete(GameSlot slot) => _store.remove(slot.key);

  /// The most recently played game that is still unfinished, if any.
  ///
  /// Every level and every daily puzzle has its own save, so finishing one
  /// game never hides another unfinished one.
  (GameSlot, GameSession)? lastUnfinished() {
    for (final key in _recent()) {
      if (!_isUnfinishedRaw(_store.getString(key))) continue;
      final slot = GameSlot.fromKey(key)!;
      final s = load(slot);
      if (s != null && !s.isFinished) return (slot, s);
    }
    return null;
  }

  /// Removes daily saves of past days that are finished (completed or
  /// failed); they can never be played again and would only grow storage.
  /// Unfinished past dailies stay playable.
  Future<void> pruneDailies(String todayKey) async {
    final recent = _recent();
    var changed = false;
    for (final key in _store.keys().toList()) {
      final slot = GameSlot.fromKey(key);
      if (slot == null || !slot.isDaily || slot.dailyDay == todayKey) continue;
      if (_isUnfinishedRaw(_store.getString(key))) continue;
      await _store.remove(key);
      changed |= recent.remove(key);
    }
    if (changed) await _store.setString(_recentKey, jsonEncode(recent));
  }

  /// Cheap check (no full verification): a save exists and is not finished.
  /// Opening the game still goes through the fully verified [load].
  bool hasUnfinished(GameSlot slot) => _isUnfinishedRaw(_store.getString(slot.key));

  static bool _isUnfinishedRaw(String? raw) {
    if (raw == null) return false;
    try {
      final status = (jsonDecode(raw) as Map<String, dynamic>)['status'];
      return status == 'playing' || status == 'paused';
    } on Object {
      return false;
    }
  }
}
