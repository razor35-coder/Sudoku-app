import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sudoku_core/sudoku_core.dart';

import 'storage.dart';

/// Statistics for one difficulty level.
@immutable
class LevelStats {
  const LevelStats({
    this.played = 0,
    this.completed = 0,
    this.totalMs = 0,
    this.bestMs,
  });

  final int played;
  final int completed;

  /// Sum of completion times (completed games only).
  final int totalMs;
  final int? bestMs;

  int? get averageMs => completed == 0 ? null : totalMs ~/ completed;
  double? get winRate => played == 0 ? null : completed / played;

  LevelStats operator +(LevelStats o) => LevelStats(
    played: played + o.played,
    completed: completed + o.completed,
    totalMs: totalMs + o.totalMs,
    bestMs: bestMs == null
        ? o.bestMs
        : (o.bestMs == null
              ? bestMs
              : (bestMs! < o.bestMs! ? bestMs : o.bestMs)),
  );

  Map<String, Object?> toJson() => {
    'played': played,
    'completed': completed,
    'totalMs': totalMs,
    'bestMs': bestMs,
  };

  static LevelStats fromJson(Object? j) {
    if (j is! Map<dynamic, dynamic>) return const LevelStats();
    int n(Object? v) => v is int && v >= 0 ? v : 0;
    final best = j['bestMs'];
    return LevelStats(
      played: n(j['played']),
      completed: n(j['completed']),
      totalMs: n(j['totalMs']),
      bestMs: best is int && best > 0 ? best : null,
    );
  }
}

/// All statistics, stored on the device.
@immutable
class Stats {
  const Stats({this.levels = const {}, this.dailyDates = const {}});

  final Map<Difficulty, LevelStats> levels;

  /// Days (yyyy-mm-dd, local time) on which the daily puzzle was completed.
  final Set<String> dailyDates;

  LevelStats level(Difficulty d) => levels[d] ?? const LevelStats();

  LevelStats get total =>
      Difficulty.values.fold(const LevelStats(), (a, d) => a + level(d));

  /// Consecutive days up to today (or up to yesterday if today is not yet
  /// done) with a completed daily puzzle.
  int currentStreak(DateTime today) {
    var day = DateTime(today.year, today.month, today.day);
    if (!dailyDates.contains(dayKey(day))) {
      day = DateTime(day.year, day.month, day.day - 1); // DST-safe
    }
    var n = 0;
    while (dailyDates.contains(dayKey(day))) {
      n++;
      day = DateTime(day.year, day.month, day.day - 1);
    }
    return n;
  }

  int get bestStreak {
    final days = dailyDates.map(DateTime.parse).toList()..sort();
    var best = 0;
    var run = 0;
    DateTime? prev;
    for (final d in days) {
      run = (prev != null && DateTime(prev.year, prev.month, prev.day + 1) == d)
          ? run + 1
          : 1;
      if (run > best) best = run;
      prev = d;
    }
    return best;
  }

  Stats _withLevel(Difficulty d, LevelStats s) =>
      Stats(levels: {...levels, d: s}, dailyDates: dailyDates);

  Stats recordStarted(Difficulty d) {
    final s = level(d);
    return _withLevel(
      d,
      LevelStats(
        played: s.played + 1,
        completed: s.completed,
        totalMs: s.totalMs,
        bestMs: s.bestMs,
      ),
    );
  }

  Stats recordCompleted(Difficulty d, Duration time, {String? dailyDay}) {
    final s = level(d);
    final ms = time.inMilliseconds;
    final next = _withLevel(
      d,
      LevelStats(
        played: s.played,
        completed: s.completed + 1,
        totalMs: s.totalMs + ms,
        bestMs: s.bestMs == null || ms < s.bestMs! ? ms : s.bestMs,
      ),
    );
    if (dailyDay == null) return next;
    return Stats(levels: next.levels, dailyDates: {...dailyDates, dailyDay});
  }

  Map<String, Object?> toJson() => {
    'levels': {for (final e in levels.entries) e.key.name: e.value.toJson()},
    'daily': (dailyDates.toList()..sort()),
  };

  static Stats fromJson(Object? j) {
    if (j is! Map<dynamic, dynamic>) return const Stats();
    final lv = j['levels'];
    final daily = j['daily'];
    final dayRe = RegExp(r'^\d{4}-\d{2}-\d{2}$');
    return Stats(
      levels: {
        if (lv is Map<dynamic, dynamic>)
          for (final d in Difficulty.values)
            if (lv[d.name] != null) d: LevelStats.fromJson(lv[d.name]),
      },
      dailyDates: {
        if (daily is List<dynamic>)
          for (final x in daily)
            if (x is String && dayRe.hasMatch(x)) x,
      },
    );
  }
}

/// yyyy-mm-dd for a local date.
String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

class StatsRepository {
  StatsRepository(this._store);

  static const _key = 'stats.v1';
  final KeyValueStore _store;

  Stats load() {
    final raw = _store.getString(_key);
    if (raw == null) return const Stats();
    try {
      return Stats.fromJson(jsonDecode(raw));
    } on Object {
      return const Stats();
    }
  }

  Future<void> save(Stats s) => _store.setString(_key, jsonEncode(s.toJson()));
}
