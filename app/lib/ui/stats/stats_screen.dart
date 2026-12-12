import 'package:flutter/material.dart';
import 'package:sudoku_core/sudoku_core.dart';

import '../../app/scope.dart';
import '../../app/theme.dart';
import '../../l10n/strings.dart';
import '../../services/stats.dart';
import '../common/format.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  /// null = all levels.
  Difficulty? _level;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = S.of(context);
    final stats = app.stats;
    final shown = _level == null ? stats.total : stats.level(_level!);
    final today = app.clock();

    return Scaffold(
      appBar: AppBar(
        title: Text(s.statistics),
        actions: [
          IconButton(
            tooltip: s.resetStats,
            icon: const Icon(Icons.restart_alt_rounded),
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: Text(s.resetStats),
                  content: Text(s.resetStatsConfirm),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: Text(s.cancel),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: Text(s.reset),
                    ),
                  ],
                ),
              );
              if (ok == true) await app.resetStats();
            },
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _Chip(
                      label: s.allLevels,
                      selected: _level == null,
                      onTap: () => setState(() => _level = null),
                    ),
                    for (final d in Difficulty.values)
                      _Chip(
                        label: s.difficulty(d),
                        selected: _level == d,
                        onTap: () => setState(() => _level = d),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.6,
                children: [
                  _Tile(s.played, '${shown.played}'),
                  _Tile(s.completed, '${shown.completed}'),
                  _Tile(
                    s.winRate,
                    shown.winRate == null
                        ? s.noData
                        : '${(shown.winRate! * 100).round()}%',
                  ),
                  _Tile(s.bestTime, formatMs(shown.bestMs)),
                  _Tile(s.average, formatMs(shown.averageMs)),
                  _Tile(
                    s.dailyStreak,
                    '${stats.currentStreak(today)} ${s.days}',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _Tile(s.bestStreak, '${stats.bestStreak} ${s.days}'),
              const SizedBox(height: 24),
              if (_level == null) _LevelTable(stats: stats),
            ],
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    ),
  );
}

class _Tile extends StatelessWidget {
  const _Tile(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: theme.textTheme.labelLarge?.copyWith(
                color: context.boardColors.note,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LevelTable extends StatelessWidget {
  const _LevelTable({required this.stats});

  final Stats stats;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final head = theme.textTheme.labelMedium?.copyWith(
      color: context.boardColors.note,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Table(
          columnWidths: const {0: FlexColumnWidth(1.6)},
          children: [
            TableRow(
              children: [
                const SizedBox(),
                Text(s.played, style: head, textAlign: TextAlign.end),
                Text(s.completed, style: head, textAlign: TextAlign.end),
                Text(s.bestTime, style: head, textAlign: TextAlign.end),
              ],
            ),
            for (final d in Difficulty.values)
              TableRow(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Text(s.difficulty(d)),
                  ),
                  _cell('${stats.level(d).played}'),
                  _cell('${stats.level(d).completed}'),
                  _cell(formatMs(stats.level(d).bestMs)),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _cell(String t) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Text(t, textAlign: TextAlign.end),
  );
}
