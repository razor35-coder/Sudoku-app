import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../l10n/strings.dart';
import '../state/app_controller.dart';
import '../ui/home/home_screen.dart';
import 'config.dart';
import 'scope.dart';
import 'theme.dart';

class SudokuApp extends StatelessWidget {
  const SudokuApp({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      controller: controller,
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => MaterialApp(
          title: AppConfig.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: controller.settings.themeMode,
          locale: controller.locale,
          supportedLocales: S.supportedLocales,
          localizationsDelegates: const [
            SDelegate(),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          localeResolutionCallback: (locale, supported) {
            if (locale != null &&
                supported.any((l) => l.languageCode == locale.languageCode)) {
              return Locale(locale.languageCode);
            }
            return const Locale('en');
          },
          navigatorObservers: [routeObserver],
          home: const HomeScreen(),
        ),
      ),
    );
  }
}
