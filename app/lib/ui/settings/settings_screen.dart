import 'package:flutter/material.dart';

import '../../app/scope.dart';
import '../../app/theme.dart';
import '../../l10n/strings.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = S.of(context);
    final st = app.settings;
    final theme = Theme.of(context);

    Widget header(String t) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Text(
        t,
        style: theme.textTheme.labelLarge?.copyWith(
          color: context.boardColors.note,
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(s.settings)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            children: [
              header(s.appearance),
              ListTile(
                title: Text(s.theme),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: SegmentedButton<ThemeMode>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text(s.themeSystem),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text(s.themeLight),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text(s.themeDark),
                      ),
                    ],
                    selected: {st.themeMode},
                    onSelectionChanged: (v) =>
                        app.updateSettings(st.copyWith(themeMode: v.first)),
                  ),
                ),
              ),
              ListTile(
                title: Text(s.language),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                        value: 'system',
                        label: Text(s.languageSystem),
                      ),
                      const ButtonSegment(value: 'tr', label: Text('Türkçe')),
                      const ButtonSegment(value: 'en', label: Text('English')),
                    ],
                    selected: {st.languageCode ?? 'system'},
                    onSelectionChanged: (v) => app.updateSettings(
                      st.copyWith(
                        languageCode: () =>
                            v.first == 'system' ? null : v.first,
                      ),
                    ),
                  ),
                ),
              ),
              header(s.gameplay),
              SwitchListTile(
                title: Text(s.mistakeCheck),
                subtitle: Text(s.mistakeCheckSub),
                value: st.mistakeCheck,
                onChanged: (v) =>
                    app.updateSettings(st.copyWith(mistakeCheck: v)),
              ),
              SwitchListTile(
                title: Text(s.mistakeLimit),
                subtitle: Text(s.mistakeLimitSub),
                value: st.mistakeCheck && st.mistakeLimit,
                onChanged: st.mistakeCheck
                    ? (v) => app.updateSettings(st.copyWith(mistakeLimit: v))
                    : null,
              ),
              SwitchListTile(
                title: Text(s.autoRemoveNotes),
                subtitle: Text(s.autoRemoveNotesSub),
                value: st.autoRemoveNotes,
                onChanged: (v) =>
                    app.updateSettings(st.copyWith(autoRemoveNotes: v)),
              ),
              SwitchListTile(
                title: Text(s.highlightRelated),
                value: st.highlightRelated,
                onChanged: (v) =>
                    app.updateSettings(st.copyWith(highlightRelated: v)),
              ),
              SwitchListTile(
                title: Text(s.highlightSame),
                value: st.highlightSame,
                onChanged: (v) =>
                    app.updateSettings(st.copyWith(highlightSame: v)),
              ),
              SwitchListTile(
                title: Text(s.showTimer),
                value: st.showTimer,
                onChanged: (v) => app.updateSettings(st.copyWith(showTimer: v)),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
