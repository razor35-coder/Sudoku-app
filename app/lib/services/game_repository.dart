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

  static const _lastKey = 'game.last';
  final KeyValueStore _store;

  Future<void> save(GameSlot slot, GameSession s) async {
    await _store.setString(slot.key, jsonEncode(s.toJson()));
    await _store.setString(_lastKey, slot.key);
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

  /// The most recently saved unfinished game, if any.
  (GameSlot, GameSession)? lastUnfinished() {
    final key = _store.getString(_lastKey);
    if (key == null) return null;
    final slot = GameSlot.fromKey(key);
    if (slot == null) return null;
    final s = load(slot);
    if (s == null || s.isFinished) return null;
    return (slot, s);
  }

  /// Cheap check (no full verification): a save exists and is not finished.
  /// Opening the game still goes through the fully verified [load].
  bool hasUnfinished(GameSlot slot) {
    final raw = _store.getString(slot.key);
    if (raw == null) return false;
    try {
      final status = (jsonDecode(raw) as Map<String, dynamic>)['status'];
      return status == 'playing' || status == 'paused';
    } on Object {
      return false;
    }
  }
}
