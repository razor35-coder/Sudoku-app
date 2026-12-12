import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sudoku_core/sudoku_core.dart';

import '../../l10n/strings.dart';
import '../../services/game_repository.dart';
import '../../state/app_controller.dart';
import '../../state/game_controller.dart';
import '../game/game_screen.dart';

/// Opens [session] in a new game screen. [replace] swaps the current route.
Future<void> openGame(
  BuildContext context,
  AppController app,
  GameSlot slot,
  GameSession session, {
  bool replace = false,
}) {
  final route = MaterialPageRoute<void>(
    builder: (_) => GameScreen(
      createController: () =>
          GameController(app: app, slot: slot, session: session),
    ),
  );
  final nav = Navigator.of(context);
  return replace ? nav.pushReplacement(route) : nav.push(route);
}

/// Shows a blocking progress dialog while [work] runs. Returns null and
/// shows a message on failure.
Future<T?> withProgress<T>(
  BuildContext context,
  Future<T> Function() work,
) async {
  final s = S.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final nav = Navigator.of(context, rootNavigator: true);
  unawaited(
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(
            children: [
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
              const SizedBox(width: 20),
              Expanded(child: Text(s.generating)),
            ],
          ),
        ),
      ),
    ),
  );
  try {
    return await work();
  } on Object catch (e) {
    debugPrint('Generation failed: $e');
    messenger.showSnackBar(SnackBar(content: Text(s.generationFailed)));
    return null;
  } finally {
    nav.pop();
  }
}

/// Generates and opens a new game in [slot].
Future<void> startNewGame(
  BuildContext context,
  AppController app,
  GameSlot slot, {
  bool replace = false,
}) async {
  final session = await withProgress(context, () => app.newGame(slot));
  if (session == null || !context.mounted) return;
  await openGame(context, app, slot, session, replace: replace);
}
