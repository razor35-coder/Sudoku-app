import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:sudoku_core/sudoku_core.dart';

import 'storage.dart';

/// User preferences. Gameplay switches apply to new games (they are stored
/// inside each saved session), display switches apply immediately.
@immutable
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.languageCode,
    this.mistakeCheck = true,
    this.mistakeLimit = true,
    this.autoRemoveNotes = true,
    this.highlightRelated = true,
    this.highlightSame = true,
    this.showTimer = true,
  });

  final ThemeMode themeMode;

  /// null = follow the system language.
  final String? languageCode;
  final bool mistakeCheck;
  final bool mistakeLimit;
  final bool autoRemoveNotes;
  final bool highlightRelated;
  final bool highlightSame;
  final bool showTimer;

  /// Session rules for a new game.
  GameSettings toGameSettings() => GameSettings(
        autoRemoveNotes: autoRemoveNotes,
        countMistakes: mistakeCheck,
        mistakeLimit: mistakeCheck && mistakeLimit ? 3 : null,
      );

  AppSettings copyWith({
    ThemeMode? themeMode,
    String? Function()? languageCode,
    bool? mistakeCheck,
    bool? mistakeLimit,
    bool? autoRemoveNotes,
    bool? highlightRelated,
    bool? highlightSame,
    bool? showTimer,
  }) =>
      AppSettings(
        themeMode: themeMode ?? this.themeMode,
        languageCode: languageCode != null ? languageCode() : this.languageCode,
        mistakeCheck: mistakeCheck ?? this.mistakeCheck,
        mistakeLimit: mistakeLimit ?? this.mistakeLimit,
        autoRemoveNotes: autoRemoveNotes ?? this.autoRemoveNotes,
        highlightRelated: highlightRelated ?? this.highlightRelated,
        highlightSame: highlightSame ?? this.highlightSame,
        showTimer: showTimer ?? this.showTimer,
      );

  Map<String, Object?> toJson() => {
        'themeMode': themeMode.name,
        'languageCode': languageCode,
        'mistakeCheck': mistakeCheck,
        'mistakeLimit': mistakeLimit,
        'autoRemoveNotes': autoRemoveNotes,
        'highlightRelated': highlightRelated,
        'highlightSame': highlightSame,
        'showTimer': showTimer,
      };

  /// Unknown or malformed values fall back to defaults individually, so a
  /// partially broken settings blob never blocks the app.
  factory AppSettings.fromJson(Map<String, Object?> j) {
    const d = AppSettings();
    bool b(String k, bool fallback) {
      final v = j[k];
      return v is bool ? v : fallback;
    }

    final mode = ThemeMode.values.where((m) => m.name == j['themeMode']);
    final lang = j['languageCode'];
    return AppSettings(
      themeMode: mode.isEmpty ? d.themeMode : mode.first,
      languageCode: lang is String && (lang == 'tr' || lang == 'en') ? lang : null,
      mistakeCheck: b('mistakeCheck', d.mistakeCheck),
      mistakeLimit: b('mistakeLimit', d.mistakeLimit),
      autoRemoveNotes: b('autoRemoveNotes', d.autoRemoveNotes),
      highlightRelated: b('highlightRelated', d.highlightRelated),
      highlightSame: b('highlightSame', d.highlightSame),
      showTimer: b('showTimer', d.showTimer),
    );
  }
}

class SettingsRepository {
  SettingsRepository(this._store);

  static const _key = 'settings.v1';
  final KeyValueStore _store;

  AppSettings load() {
    final raw = _store.getString(_key);
    if (raw == null) return const AppSettings();
    try {
      return AppSettings.fromJson(
          Map<String, Object?>.from(jsonDecode(raw) as Map<String, dynamic>));
    } on Object {
      return const AppSettings();
    }
  }

  Future<void> save(AppSettings s) => _store.setString(_key, jsonEncode(s.toJson()));
}
