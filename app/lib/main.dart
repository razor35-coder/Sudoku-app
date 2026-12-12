import 'dart:async';

import 'package:flutter/material.dart';

import 'app/app.dart';
import 'services/storage.dart';
import 'state/app_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await PrefsStore.open();
  final controller = AppController(store: store);
  try {
    await controller.init();
  } on Object catch (e) {
    // Housekeeping only; never block the app from starting.
    debugPrint('Startup housekeeping failed: $e');
  }
  runApp(SudokuApp(controller: controller));
  // Connect to the store after the first frame; works offline from cache.
  WidgetsBinding.instance.addPostFrameCallback(
    (_) => unawaited(controller.premium.connect()),
  );
}
