import 'dart:async';

import 'package:flutter/material.dart';

import 'app/app.dart';
import 'services/storage.dart';
import 'state/app_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await PrefsStore.open();
  final controller = AppController(store: store);
  runApp(SudokuApp(controller: controller));
  // Connect to the store after the first frame; works offline from cache.
  WidgetsBinding.instance.addPostFrameCallback(
    (_) => unawaited(controller.premium.connect()),
  );
}
