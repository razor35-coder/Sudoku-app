import 'package:flutter/material.dart';
import 'package:sudoku_core/sudoku_core.dart';

import '../services/game_repository.dart';
import '../services/premium.dart';
import '../services/puzzle_service.dart';
import '../services/settings.dart';
import '../services/stats.dart';
import '../services/storage.dart';

/// App-wide state: settings, statistics, Premium, persistence.
class AppController extends ChangeNotifier {
  AppController({
    required KeyValueStore store,
    PuzzleService? puzzles,
    PremiumService? premium,
    DateTime Function()? clock,
  }) : games = GameRepository(store),
       _settingsRepo = SettingsRepository(store),
       _statsRepo = StatsRepository(store),
       puzzles = puzzles ?? PuzzleService(),
       premium = premium ?? PremiumService(store),
       clock = clock ?? DateTime.now {
    _settings = _settingsRepo.load();
    _stats = _statsRepo.load();
    this.premium.loadCached();
    this.premium.addListener(notifyListeners);
  }

  /// Housekeeping at startup (removes finished daily saves of past days).
  Future<void> init() => games.pruneDailies(todayKey);

  final GameRepository games;
  final SettingsRepository _settingsRepo;
  final StatsRepository _statsRepo;
  final PuzzleService puzzles;
  final PremiumService premium;
  final DateTime Function() clock;

  late AppSettings _settings;
  late Stats _stats;

  AppSettings get settings => _settings;
  Stats get stats => _stats;

  Locale? get locale =>
      _settings.languageCode == null ? null : Locale(_settings.languageCode!);

  String get todayKey => dayKey(clock());

  Future<void> updateSettings(AppSettings s) async {
    _settings = s;
    notifyListeners();
    await _settingsRepo.save(s);
  }

  /// Creates, saves and counts a new game for [slot].
  Future<GameSession> newGame(GameSlot slot) async {
    final today = clock();
    final puzzle = slot.isDaily
        ? await puzzles.daily(today)
        : await puzzles.create(slot.difficulty!);
    final session = GameSession(puzzle, settings: _settings.toGameSettings());
    await games.save(slot, session);
    _stats = _stats.recordStarted(puzzle.difficulty);
    notifyListeners();
    await _statsRepo.save(_stats);
    return session;
  }

  /// Today's daily game: the saved one or a new one. A failed daily
  /// (mistake limit) restarts the same puzzle so the player is never stuck
  /// on a board they cannot play; a completed daily opens read-only.
  Future<(GameSlot, GameSession)> dailyGame() async {
    final slot = GameSlot.daily(todayKey);
    final saved = games.load(slot);
    if (saved != null && saved.status == GameStatus.failed) {
      final retry = GameSession(saved.puzzle, settings: saved.settings);
      await games.save(slot, retry);
      return (slot, retry);
    }
    if (saved != null) return (slot, saved);
    return (slot, await newGame(slot));
  }

  bool get dailyDoneToday => _stats.dailyDates.contains(todayKey);

  Future<void> recordCompleted(GameSlot slot, GameSession s) async {
    _stats = _stats.recordCompleted(
      s.puzzle.difficulty,
      s.elapsed,
      dailyDay: slot.dailyDay,
    );
    notifyListeners();
    await _statsRepo.save(_stats);
  }

  Future<void> resetStats() async {
    _stats = const Stats();
    notifyListeners();
    await _statsRepo.save(_stats);
  }

  @override
  void dispose() {
    premium.removeListener(notifyListeners);
    super.dispose();
  }
}
