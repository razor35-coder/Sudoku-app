import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sudoku_core/sudoku_core.dart';

import '../../app/config.dart';
import '../../app/theme.dart';
import '../../l10n/strings.dart';
import '../../state/game_controller.dart';
import '../common/format.dart';
import '../completion/completion_screen.dart';
import '../premium/premium_screen.dart';
import 'board.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.createController});

  /// Called exactly once (in initState): route builders may run again when
  /// the app rebuilds, and must never create a second controller.
  final GameController Function() createController;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  late final GameController c;

  @override
  void initState() {
    super.initState();
    c = widget.createController();
    WidgetsBinding.instance.addObserver(this);
    c.onFinished = _onFinished;
    if (c.session.isFinished) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _onFinished(c.session.status),
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // A finished game was already saved by the controller; saving it again
    // could overwrite a new game started from the completion screen.
    if (!c.session.isFinished) unawaited(c.saveNow());
    c.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      c.pause(); // also saves
    }
  }

  void _onFinished(GameStatus status) {
    if (!mounted) return;
    unawaited(
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => CompletionScreen(
            app: c.app,
            slot: c.slot,
            session: c.session,
            status: status,
          ),
        ),
      ),
    );
  }

  Future<void> _hint() async {
    final r = c.requestHint();
    if (r == HintRequestResult.limitReached && mounted) {
      final s = S.of(context);
      final go = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(s.hintLimitTitle),
          content: Text(s.hintLimitBody(AppConfig.freeHintsPerGame)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(s.close),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(s.seePremium),
            ),
          ],
        ),
      );
      if (go == true && mounted) {
        await Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const PremiumScreen()));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final session = c.session;
        final paused = session.status == GameStatus.paused;
        return PopScope<void>(
          onPopInvokedWithResult: (didPop, _) {
            // Save before the home screen refreshes its "Continue" card.
            if (didPop && !session.isFinished) unawaited(c.saveNow());
          },
          child: Scaffold(
            appBar: AppBar(
              title: Text(
                c.slot.isDaily
                    ? '${s.daily} · ${s.difficulty(c.puzzle.difficulty)}'
                    : s.difficulty(c.puzzle.difficulty),
              ),
              actions: [
                IconButton(
                  tooltip: paused ? s.resume : s.pause,
                  icon: Icon(
                    paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                  ),
                  onPressed: paused ? c.resume : c.pause,
                ),
              ],
            ),
            body: SafeArea(
              child: LayoutBuilder(
                builder: (context, box) {
                  final wide = box.maxWidth > box.maxHeight * 1.1;
                  final board = _BoardArea(controller: c, paused: paused);
                  final controls = _Controls(controller: c, onHint: _hint);
                  if (wide) {
                    return Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(child: Center(child: board)),
                          const SizedBox(width: 24),
                          SizedBox(
                            width: (box.maxWidth * 0.4).clamp(280.0, 440.0),
                            child: Center(
                              child: SingleChildScrollView(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _InfoRow(controller: c),
                                    const SizedBox(height: 12),
                                    controls,
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: Column(
                      children: [
                        _InfoRow(controller: c),
                        const SizedBox(height: 10),
                        Flexible(child: Center(child: board)),
                        const SizedBox(height: 12),
                        controls,
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final session = controller.session;
    final settings = controller.app.settings;
    final muted = Theme.of(context).textTheme.labelLarge?.copyWith(
      color: context.boardColors.note,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Row(
      children: [
        Expanded(
          child: session.settings.countMistakes
              ? Text(
                  '${s.mistakes} ${s.mistakesOf(session.mistakes, session.settings.mistakeLimit)}',
                  style: muted,
                )
              : const SizedBox.shrink(),
        ),
        if (settings.showTimer)
          ValueListenableBuilder<Duration>(
            valueListenable: controller.elapsed,
            builder: (context, e, _) => Text(formatDuration(e), style: muted),
          ),
        Expanded(
          child: Text(
            controller.hintsUnlimited
                ? '${s.hints} ∞'
                : '${s.hints} ${controller.hintsLeft}',
            textAlign: TextAlign.end,
            style: muted,
          ),
        ),
      ],
    );
  }
}

class _BoardArea extends StatelessWidget {
  const _BoardArea({required this.controller, required this.paused});

  final GameController controller;
  final bool paused;

  @override
  Widget build(BuildContext context) {
    final session = controller.session;
    final settings = controller.app.settings;
    final hint = controller.activeHint;
    final hintCells = <int>{
      if (hint != null) ...hint.pattern,
      if (hint != null) ...hint.eliminations.map((e) => e.cell),
    };
    final view = BoardView(
      values: session.values,
      givens: session.puzzle.givens,
      notes: [for (var i = 0; i < 81; i++) session.notesMask(i)],
      solution: session.puzzle.solution,
      selected: session.selectedCell,
      conflicts: session.conflicts(),
      hintCells: hintCells,
      hintTarget: hint?.cell,
      showWrong: session.settings.countMistakes,
      highlightRelated: settings.highlightRelated,
      highlightSame: settings.highlightSame,
      hidden: paused,
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Stack(
        children: [
          SudokuBoard(
            view: view,
            onTap: (cell) {
              HapticFeedback.selectionClick();
              controller.select(cell);
            },
          ),
          if (paused)
            Positioned.fill(
              child: Center(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(180, 52),
                  ),
                  onPressed: controller.resume,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(S.of(context).resume),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.controller, required this.onHint});

  final GameController controller;
  final VoidCallback onHint;

  @override
  Widget build(BuildContext context) {
    final hint = controller.activeHint;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          child: hint == null
              ? const SizedBox(width: double.infinity)
              : _HintCard(controller: controller, hint: hint),
        ),
        _ActionBar(controller: controller, onHint: onHint),
        const SizedBox(height: 12),
        _NumberPad(controller: controller),
      ],
    );
  }
}

class _HintCard extends StatelessWidget {
  const _HintCard({required this.controller, required this.hint});

  final GameController controller;
  final Hint hint;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.lightbulb_outline_rounded,
                    size: 20,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s.hintTitle(hint),
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  s.hintBody(hint, controller.session.values),
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: controller.dismissHint,
                    child: Text(s.close),
                  ),
                  TextButton(
                    key: const ValueKey('hint-apply'),
                    onPressed: controller.applyHint,
                    child: Text(s.apply),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionBar extends StatelessWidget {
  const _ActionBar({required this.controller, required this.onHint});

  final GameController controller;
  final VoidCallback onHint;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final session = controller.session;
    final active = session.isActive;
    final notesOn = session.inputMode == InputMode.notes;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _ActionButton(
          key: const ValueKey('action-undo'),
          icon: Icons.undo_rounded,
          label: s.undo,
          onTap: session.canUndo ? controller.undo : null,
        ),
        _ActionButton(
          key: const ValueKey('action-redo'),
          icon: Icons.redo_rounded,
          label: s.redo,
          onTap: session.canRedo ? controller.redo : null,
        ),
        _ActionButton(
          key: const ValueKey('action-erase'),
          icon: Icons.backspace_outlined,
          label: s.erase,
          onTap: active ? controller.erase : null,
        ),
        _ActionButton(
          key: const ValueKey('action-notes'),
          icon: Icons.edit_outlined,
          label: '${s.notes} ${notesOn ? s.on : s.off}',
          selected: notesOn,
          onTap: active ? controller.toggleNotesMode : null,
        ),
        _ActionButton(
          key: const ValueKey('action-autonotes'),
          icon: Icons.auto_fix_high_outlined,
          label: s.autoNotes,
          onTap: active ? controller.autoNotes : null,
        ),
        _ActionButton(
          key: const ValueKey('action-hint'),
          icon: Icons.lightbulb_outline_rounded,
          label: s.hint,
          onTap: active ? onHint : null,
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enabled = onTap != null;
    final color = !enabled
        ? theme.disabledColor
        : (selected ? theme.colorScheme.primary : context.boardColors.given);
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: selected
                        ? theme.colorScheme.primaryContainer
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                const SizedBox(height: 2),
                ExcludeSemantics(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(color: color),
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

class _NumberPad extends StatelessWidget {
  const _NumberPad({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final session = controller.session;
    final remaining = session.remainingPerDigit();
    final notesMode = session.inputMode == InputMode.notes;
    final theme = Theme.of(context);
    final colors = context.boardColors;
    return Row(
      children: [
        for (var d = 1; d <= 9; d++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: AspectRatio(
                aspectRatio: 0.78,
                child: Material(
                  color: theme.cardTheme.color ?? theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    key: ValueKey('pad-$d'),
                    borderRadius: BorderRadius.circular(12),
                    onTap: session.isActive && (notesMode || remaining[d] > 0)
                        ? () {
                            HapticFeedback.lightImpact();
                            controller.input(d);
                          }
                        : null,
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$d',
                              style: TextStyle(
                                fontSize: 28,
                                height: 1.1,
                                fontWeight: FontWeight.w500,
                                color: remaining[d] == 0 && !notesMode
                                    ? theme.disabledColor
                                    : (notesMode
                                          ? colors.note
                                          : colors.entered),
                              ),
                            ),
                            Text(
                              remaining[d] == 0 ? ' ' : '${remaining[d]}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colors.note,
                                height: 1.1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
