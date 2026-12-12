import 'package:flutter/material.dart';
import 'package:sudoku_core/sudoku_core.dart';

import '../../app/config.dart';
import '../../app/scope.dart';
import '../../app/theme.dart';
import '../../l10n/strings.dart';
import '../../services/game_repository.dart';
import '../../services/puzzle_service.dart';
import '../../services/stats.dart';
import '../../state/app_controller.dart';
import '../common/format.dart';
import '../common/navigation.dart';
import '../premium/premium_screen.dart';
import '../settings/settings_screen.dart';
import '../stats/stats_screen.dart';

/// Route observer so the home screen refreshes when the player comes back.
final RouteObserver<ModalRoute<void>> routeObserver =
    RouteObserver<ModalRoute<void>>();

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with RouteAware {
  (GameSlot, GameSession)? _last;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) routeObserver.subscribe(this, route);
    if (!_loaded) {
      _loaded = true;
      _last = AppScope.read(context).games.lastUnfinished();
    }
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPopNext() => _refresh();

  void _refresh() {
    setState(() => _last = AppScope.read(context).games.lastUnfinished());
  }

  Future<void> _newGame(AppController app) async {
    final s = S.of(context);
    final d = await showModalBottomSheet<Difficulty>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                s.chooseDifficulty,
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              for (final level in Difficulty.values)
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  title: Text(s.difficulty(level)),
                  trailing: app.games.hasUnfinished(GameSlot.level(level))
                      ? Icon(Icons.history_rounded, color: ctx.boardColors.note)
                      : null,
                  onTap: () => Navigator.pop(ctx, level),
                ),
            ],
          ),
        ),
      ),
    );
    if (d == null || !mounted) return;
    final slot = GameSlot.level(d);
    if (app.games.hasUnfinished(slot)) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          content: Text(s.confirmNewGame),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(s.start),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    if (!mounted) return;
    await startNewGame(context, app, slot);
  }

  Future<void> _daily(AppController app) async {
    final r = await withProgress(context, app.dailyGame);
    if (r == null || !mounted) return;
    await openGame(context, app, r.$1, r.$2);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = context.boardColors;
    final last = _last;
    final today = app.clock();
    final dailyLevel = PuzzleService.dailyDifficulty(today);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
              children: [
                Text(
                  AppConfig.appName,
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  s.tagline,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: colors.note,
                  ),
                ),
                const SizedBox(height: 32),
                if (last != null) ...[
                  _ContinueCard(
                    title: last.$1.isDaily
                        ? '${s.daily} · ${s.difficulty(last.$2.puzzle.difficulty)}'
                        : s.difficulty(last.$2.puzzle.difficulty),
                    subtitle: formatDuration(last.$2.elapsed),
                    progress: last.$2.progress,
                    label: s.continueGame,
                    onTap: () => openGame(context, app, last.$1, last.$2),
                  ),
                  const SizedBox(height: 12),
                ],
                FilledButton(
                  onPressed: () => _newGame(app),
                  child: Text(s.newGame),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => _daily(app),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(s.daily),
                      const SizedBox(width: 8),
                      if (app.dailyDoneToday)
                        Icon(
                          Icons.check_circle_rounded,
                          size: 18,
                          color: theme.colorScheme.primary,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  app.dailyDoneToday
                      ? s.dailyDone
                      : s.dailyFor(
                          '${dayKey(today)} · ${s.difficulty(dailyLevel)}',
                        ),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.note,
                  ),
                ),
                const SizedBox(height: 28),
                _MenuTile(
                  icon: Icons.insights_outlined,
                  label: s.statistics,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const StatsScreen(),
                    ),
                  ),
                ),
                _MenuTile(
                  icon: Icons.tune_rounded,
                  label: s.settings,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SettingsScreen(),
                    ),
                  ),
                ),
                _MenuTile(
                  icon: Icons.workspace_premium_outlined,
                  label: s.premium,
                  trailing: app.premium.isPremium
                      ? Icon(
                          Icons.check_rounded,
                          color: theme.colorScheme.primary,
                        )
                      : null,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const PremiumScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ContinueCard extends StatelessWidget {
  const _ContinueCard({
    required this.title,
    required this.subtitle,
    required this.progress,
    required this.label,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final double progress;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(label, style: theme.textTheme.titleMedium),
                  ),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: theme.colorScheme.primary,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '$title · $subtitle',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: context.boardColors.note,
                ),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(value: progress, minHeight: 6),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      leading: Icon(icon),
      title: Text(label),
      trailing: trailing ?? const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}
