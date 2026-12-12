import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:sudoku_core/sudoku_core.dart';

import '../app/config.dart';
import '../services/game_repository.dart';
import 'app_controller.dart';

enum HintRequestResult { shown, limitReached, none }

/// Drives one game: forwards player actions to [GameSession], autosaves,
/// ticks the clock for the UI and reports completion exactly once.
class GameController extends ChangeNotifier {
  GameController({
    required this.app,
    required this.slot,
    required GameSession session,
    Duration autosaveDelay = const Duration(milliseconds: 300),
  }) : _session = session,
       _autosaveDelay = autosaveDelay {
    _wasFinished = session.isFinished;
    // Opening a game resumes it; time while the app was closed never counts.
    if (session.status == GameStatus.paused) session.resume();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _onTimer());
    elapsed.value = session.elapsed;
  }

  final AppController app;
  final GameSlot slot;
  final Duration _autosaveDelay;
  final GameSession _session;
  late bool _wasFinished;

  Timer? _ticker;
  Timer? _saveTimer;

  /// Hint currently displayed (its cells are highlighted on the board).
  Hint? activeHint;

  /// Elapsed play time for the timer widget (updated every second).
  final ValueNotifier<Duration> elapsed = ValueNotifier(Duration.zero);

  GameSession get session => _session;
  Puzzle get puzzle => _session.puzzle;

  bool get hintsUnlimited => app.premium.isPremium;
  int get hintsLeft => hintsUnlimited
      ? -1
      : (AppConfig.freeHintsPerGame - _session.hintsUsed).clamp(0, 99);

  /// Called once when the game reaches completed or failed.
  void Function(GameStatus status)? onFinished;

  // ---------------------------------------------------------------- actions

  void select(int cell) {
    _session.select(cell);
    _changed(save: false);
  }

  void input(int digit) {
    final cell = _session.selectedCell;
    if (cell == null || !_session.isActive) return;
    _session.input(digit);
    activeHint = null;
    _changed();
  }

  void erase() {
    if (_session.erase()) {
      activeHint = null;
      _changed();
    }
  }

  void toggleNotesMode() {
    _session.toggleInputMode();
    _changed(save: false);
  }

  void autoNotes() {
    if (_session.fillAutoNotes()) {
      activeHint = null;
      _changed();
    }
  }

  void undo() {
    if (_session.undo()) {
      activeHint = null;
      _changed();
    }
  }

  void redo() {
    if (_session.redo()) {
      activeHint = null;
      _changed();
    }
  }

  HintRequestResult requestHint() {
    if (!_session.isActive) return HintRequestResult.none;
    // The hint on screen is still valid (the board has not changed since):
    // showing it again must not spend another hint.
    if (activeHint != null) return HintRequestResult.shown;
    if (!hintsUnlimited && _session.hintsUsed >= AppConfig.freeHintsPerGame) {
      return HintRequestResult.limitReached;
    }
    final h = _session.requestHint();
    activeHint = h;
    if (h != null) _session.select(h.cell);
    _changed();
    return h == null ? HintRequestResult.none : HintRequestResult.shown;
  }

  /// Performs the action the active hint suggests.
  void applyHint() {
    final h = activeHint;
    if (h == null || !_session.isActive) return;
    switch (h.kind) {
      case HintKind.incorrectEntry:
        _session.erase(h.cell);
      case HintKind.incorrectNotes:
        _session.erase(h.cell);
      case HintKind.placement:
      case HintKind.reveal:
        _session.enterValue(h.cell, h.digit!);
      case HintKind.elimination:
        final t = h.leadsTo;
        if (t != null) _session.enterValue(t.cell, t.digit);
    }
    activeHint = null;
    _changed();
  }

  void dismissHint() {
    if (activeHint == null) return;
    activeHint = null;
    _changed(save: false);
  }

  void pause() {
    if (_session.status != GameStatus.playing) return;
    _session.pause();
    _changed();
    unawaited(saveNow());
  }

  void resume() {
    if (_session.status != GameStatus.paused) return;
    _session.resume();
    _changed(save: false);
  }

  // --------------------------------------------------------------- internals

  void _tick() {
    final e = _session.elapsed;
    if (e != elapsed.value) elapsed.value = e;
  }

  int _ticksSinceSave = 0;

  void _onTimer() {
    _tick();
    // Periodic checkpoint so the clock survives a process kill (the OS may
    // kill the app without a lifecycle callback). Cheap: one small JSON write.
    if (_session.status == GameStatus.playing && ++_ticksSinceSave >= 15) {
      _ticksSinceSave = 0;
      unawaited(saveNow());
    }
  }

  void _changed({bool save = true}) {
    _tick();
    if (!_wasFinished && _session.isFinished) {
      _wasFinished = true;
      unawaited(_finish());
    } else if (save) {
      _saveTimer?.cancel();
      _saveTimer = Timer(_autosaveDelay, () => unawaited(saveNow()));
    }
    notifyListeners();
  }

  Future<void> _finish() async {
    _saveTimer?.cancel();
    await saveNow();
    if (_session.status == GameStatus.completed) {
      await app.recordCompleted(slot, _session);
    }
    onFinished?.call(_session.status);
  }

  Future<void> saveNow() async {
    _saveTimer?.cancel();
    _ticksSinceSave = 0;
    await app.games.save(slot, _session);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _saveTimer?.cancel();
    elapsed.dispose();
    super.dispose();
  }
}
