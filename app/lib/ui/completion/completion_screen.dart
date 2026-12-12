import 'package:flutter/material.dart';
import 'package:sudoku_core/sudoku_core.dart';

import '../../app/theme.dart';
import '../../l10n/strings.dart';
import '../../services/game_repository.dart';
import '../../state/app_controller.dart';
import '../common/format.dart';
import '../common/navigation.dart';

class CompletionScreen extends StatelessWidget {
  const CompletionScreen({
    super.key,
    required this.app,
    required this.slot,
    required this.session,
    required this.status,
  });

  final AppController app;
  final GameSlot slot;
  final GameSession session;
  final GameStatus status;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = context.boardColors;
    final won = status == GameStatus.completed;
    final level = app.stats.level(session.puzzle.difficulty);
    final ms = session.elapsed.inMilliseconds;
    final record = won && level.bestMs == ms && level.completed > 1;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.6, end: 1),
                    duration: const Duration(milliseconds: 420),
                    curve: Curves.easeOutBack,
                    builder: (context, v, child) =>
                        Transform.scale(scale: v, child: child),
                    child: Icon(
                      won
                          ? Icons.emoji_events_outlined
                          : Icons.sentiment_dissatisfied_outlined,
                      size: 72,
                      color: won ? theme.colorScheme.primary : colors.wrong,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    won ? s.solved : s.failed,
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    won ? s.solvedSub : s.failedSub,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: colors.note,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        children: [
                          _Row(
                            s.difficulty(session.puzzle.difficulty),
                            session.puzzle.displayId,
                          ),
                          _Row(s.time, formatDuration(session.elapsed)),
                          if (session.settings.countMistakes)
                            _Row(s.mistakes, '${session.mistakes}'),
                          _Row(s.hints, '${session.hintsUsed}'),
                          if (won) _Row(s.bestTime, formatMs(level.bestMs)),
                        ],
                      ),
                    ),
                  ),
                  if (record) ...[
                    const SizedBox(height: 12),
                    Text(
                      s.newRecord,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 28),
                  if (!won)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: FilledButton(
                        onPressed: () async {
                          final retry = GameSession(
                            session.puzzle,
                            settings: session.settings,
                          );
                          await app.games.save(slot, retry);
                          if (!context.mounted) return;
                          await openGame(
                            context,
                            app,
                            slot,
                            retry,
                            replace: true,
                          );
                        },
                        child: Text(s.retry),
                      ),
                    ),
                  if (!slot.isDaily)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: won
                          ? FilledButton(
                              onPressed: () => startNewGame(
                                context,
                                app,
                                slot,
                                replace: true,
                              ),
                              child: Text(s.playAgain),
                            )
                          : OutlinedButton(
                              onPressed: () => startNewGame(
                                context,
                                app,
                                slot,
                                replace: true,
                              ),
                              child: Text(s.playAgain),
                            ),
                    ),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(s.home),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        children: [
          Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
          Text(
            value,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
