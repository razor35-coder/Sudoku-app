import 'package:flutter/material.dart';

/// Board-specific colours, available through `Theme.of(context).extension`.
@immutable
class BoardColors extends ThemeExtension<BoardColors> {
  const BoardColors({
    required this.background,
    required this.thinLine,
    required this.thickLine,
    required this.given,
    required this.entered,
    required this.wrong,
    required this.note,
    required this.selected,
    required this.related,
    required this.sameDigit,
    required this.conflict,
    required this.hint,
  });

  final Color background;
  final Color thinLine;
  final Color thickLine;
  final Color given;
  final Color entered;
  final Color wrong;
  final Color note;
  final Color selected;
  final Color related;
  final Color sameDigit;
  final Color conflict;
  final Color hint;

  static const light = BoardColors(
    background: Color(0xFFFFFFFF),
    thinLine: Color(0xFFDADDE4),
    thickLine: Color(0xFF2A2E37),
    given: Color(0xFF16181D),
    entered: Color(0xFF3355CC),
    wrong: Color(0xFFD03A3A),
    note: Color(0xFF6B7180),
    selected: Color(0xFFCAD6FF),
    related: Color(0xFFEFF1F6),
    sameDigit: Color(0xFFDDE5FF),
    conflict: Color(0xFFFBE3E3),
    hint: Color(0xFFFFF1C7),
  );

  static const dark = BoardColors(
    background: Color(0xFF171A20),
    thinLine: Color(0xFF2C313B),
    thickLine: Color(0xFFA6ADBD),
    given: Color(0xFFE9ECF2),
    entered: Color(0xFF8FA6FF),
    wrong: Color(0xFFFF7A7A),
    note: Color(0xFF9AA1B2),
    selected: Color(0xFF2E3B66),
    related: Color(0xFF1F232B),
    sameDigit: Color(0xFF283252),
    conflict: Color(0xFF4A2326),
    hint: Color(0xFF4A3F1D),
  );

  @override
  BoardColors copyWith({
    Color? background,
    Color? thinLine,
    Color? thickLine,
    Color? given,
    Color? entered,
    Color? wrong,
    Color? note,
    Color? selected,
    Color? related,
    Color? sameDigit,
    Color? conflict,
    Color? hint,
  }) {
    return BoardColors(
      background: background ?? this.background,
      thinLine: thinLine ?? this.thinLine,
      thickLine: thickLine ?? this.thickLine,
      given: given ?? this.given,
      entered: entered ?? this.entered,
      wrong: wrong ?? this.wrong,
      note: note ?? this.note,
      selected: selected ?? this.selected,
      related: related ?? this.related,
      sameDigit: sameDigit ?? this.sameDigit,
      conflict: conflict ?? this.conflict,
      hint: hint ?? this.hint,
    );
  }

  @override
  BoardColors lerp(ThemeExtension<BoardColors>? other, double t) {
    if (other is! BoardColors) return this;
    return BoardColors(
      background: Color.lerp(background, other.background, t)!,
      thinLine: Color.lerp(thinLine, other.thinLine, t)!,
      thickLine: Color.lerp(thickLine, other.thickLine, t)!,
      given: Color.lerp(given, other.given, t)!,
      entered: Color.lerp(entered, other.entered, t)!,
      wrong: Color.lerp(wrong, other.wrong, t)!,
      note: Color.lerp(note, other.note, t)!,
      selected: Color.lerp(selected, other.selected, t)!,
      related: Color.lerp(related, other.related, t)!,
      sameDigit: Color.lerp(sameDigit, other.sameDigit, t)!,
      conflict: Color.lerp(conflict, other.conflict, t)!,
      hint: Color.lerp(hint, other.hint, t)!,
    );
  }
}

class AppTheme {
  const AppTheme._();

  static const Color _seedLight = Color(0xFF3355CC);
  static const Color _seedDark = Color(0xFF8FA6FF);

  static ThemeData light() => _build(
    brightness: Brightness.light,
    seed: _seedLight,
    background: const Color(0xFFF6F5F2),
    surface: const Color(0xFFFFFFFF),
    board: BoardColors.light,
  );

  static ThemeData dark() => _build(
    brightness: Brightness.dark,
    seed: _seedDark,
    background: const Color(0xFF0F1115),
    surface: const Color(0xFF171A20),
    board: BoardColors.dark,
  );

  static ThemeData _build({
    required Brightness brightness,
    required Color seed,
    required Color background,
    required Color surface,
    required BoardColors board,
  }) {
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
      surface: surface,
    );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      brightness: brightness,
    );
    final text = base.textTheme.apply(
      bodyColor: board.given,
      displayColor: board.given,
    );
    return base.copyWith(
      extensions: [board],
      textTheme: text.copyWith(
        headlineMedium: text.headlineMedium?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: -0.5,
        ),
        titleLarge: text.titleLarge?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        foregroundColor: board.given,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
      ),
      dividerTheme: DividerThemeData(color: board.thinLine, space: 1),
    );
  }
}

extension BoardColorsContext on BuildContext {
  BoardColors get boardColors =>
      Theme.of(this).extension<BoardColors>() ?? BoardColors.light;
}
