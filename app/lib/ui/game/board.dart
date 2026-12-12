import 'package:flutter/material.dart';
import 'package:sudoku_core/sudoku_core.dart';

import '../../app/theme.dart';
import '../../l10n/strings.dart';

/// Everything the board needs to draw one frame.
@immutable
class BoardView {
  const BoardView({
    required this.values,
    required this.givens,
    required this.notes,
    required this.solution,
    required this.selected,
    required this.conflicts,
    required this.hintCells,
    required this.hintTarget,
    required this.showWrong,
    required this.highlightRelated,
    required this.highlightSame,
    required this.hidden,
  });

  final List<int> values;
  final List<int> givens;
  final List<int> notes;
  final List<int> solution;
  final int? selected;
  final Set<int> conflicts;
  final Set<int> hintCells;
  final int? hintTarget;
  final bool showWrong;
  final bool highlightRelated;
  final bool highlightSame;

  /// Paused: digits are hidden so the timer cannot be cheated.
  final bool hidden;
}

class SudokuBoard extends StatelessWidget {
  const SudokuBoard({super.key, required this.view, required this.onTap});

  final BoardView view;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.boardColors;
    final s = S.of(context);
    final sel = view.selected;
    final label = sel == null
        ? s.boardLabel
        : '${s.cell(sel)}: ${view.values[sel] == 0 ? '-' : view.values[sel]}';
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, box) {
          final size = box.maxWidth;
          return Semantics(
            label: label,
            container: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) {
                final cellSize = size / 9;
                final c = (d.localPosition.dx / cellSize).floor().clamp(0, 8);
                final r = (d.localPosition.dy / cellSize).floor().clamp(0, 8);
                onTap(r * 9 + c);
              },
              child: RepaintBoundary(
                child: CustomPaint(
                  size: Size.square(size),
                  painter: _BoardPainter(view, colors),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _BoardPainter extends CustomPainter {
  _BoardPainter(this.v, this.c);

  final BoardView v;
  final BoardColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final cs = size.width / 9;
    final radius = Radius.circular(cs * 0.28);
    final outer = RRect.fromRectAndRadius(Offset.zero & size, radius);

    canvas.save();
    canvas.clipRRect(outer);
    canvas.drawRect(Offset.zero & size, Paint()..color = c.background);

    final sel = v.selected;
    final selValue = sel == null ? 0 : v.values[sel];
    final fill = Paint();

    // ---- cell backgrounds (lowest to highest priority)
    for (var i = 0; i < 81; i++) {
      Color? bg;
      if (!v.hidden && sel != null) {
        if (v.highlightRelated && sees(sel, i)) bg = c.related;
        if (v.highlightSame && selValue != 0 && v.values[i] == selValue) {
          bg = c.sameDigit;
        }
      }
      if (!v.hidden && v.hintCells.contains(i)) bg = c.hint;
      if (!v.hidden && v.conflicts.contains(i)) bg = c.conflict;
      if (i == sel) bg = c.selected;
      if (!v.hidden && i == v.hintTarget) {
        bg = Color.alphaBlend(c.hint, c.selected);
      }
      if (bg != null) {
        fill.color = bg;
        canvas.drawRect(
          Rect.fromLTWH((i % 9) * cs, (i ~/ 9) * cs, cs, cs),
          fill,
        );
      }
    }

    // ---- thin lines
    final thin = Paint()
      ..color = c.thinLine
      ..strokeWidth = 1;
    for (var k = 1; k < 9; k++) {
      if (k % 3 == 0) continue;
      final p = k * cs;
      canvas.drawLine(Offset(p, 0), Offset(p, size.height), thin);
      canvas.drawLine(Offset(0, p), Offset(size.width, p), thin);
    }

    // ---- digits and notes
    if (!v.hidden) {
      TextStyle digitStyle(Color color, FontWeight w) => TextStyle(
        color: color,
        fontSize: cs * 0.56,
        fontWeight: w,
        height: 1,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
      final noteSize = cs * 0.24;
      for (var i = 0; i < 81; i++) {
        final x = (i % 9) * cs;
        final y = (i ~/ 9) * cs;
        final value = v.values[i];
        if (value != 0) {
          final given = v.givens[i] != 0;
          final wrong =
              !given &&
              ((v.showWrong && value != v.solution[i]) ||
                  v.conflicts.contains(i));
          final color = given ? c.given : (wrong ? c.wrong : c.entered);
          _drawCentered(
            canvas,
            '$value',
            digitStyle(color, given ? FontWeight.w600 : FontWeight.w500),
            Rect.fromLTWH(x, y, cs, cs),
          );
          if (wrong) {
            // Non-colour cue for wrong digits (colour-blind safe).
            final u = Paint()
              ..color = c.wrong
              ..strokeWidth = 2
              ..strokeCap = StrokeCap.round;
            canvas.drawLine(
              Offset(x + cs * 0.32, y + cs * 0.84),
              Offset(x + cs * 0.68, y + cs * 0.84),
              u,
            );
          }
        } else if (v.notes[i] != 0) {
          for (var d = 1; d <= 9; d++) {
            if ((v.notes[i] >> (d - 1)) & 1 == 0) continue;
            final nx = x + ((d - 1) % 3) * cs / 3;
            final ny = y + ((d - 1) ~/ 3) * cs / 3;
            final match = v.highlightSame && selValue == d;
            _drawCentered(
              canvas,
              '$d',
              TextStyle(
                color: match ? c.entered : c.note,
                fontSize: noteSize,
                fontWeight: match ? FontWeight.w700 : FontWeight.w500,
                height: 1,
              ),
              Rect.fromLTWH(nx, ny, cs / 3, cs / 3),
            );
          }
        }
      }
    }

    // ---- thick box lines
    final thick = Paint()
      ..color = c.thickLine
      ..strokeWidth = 2;
    for (var k = 3; k < 9; k += 3) {
      final p = k * cs;
      canvas.drawLine(Offset(p, 0), Offset(p, size.height), thick);
      canvas.drawLine(Offset(0, p), Offset(size.width, p), thick);
    }
    canvas.restore();
    canvas.drawRRect(
      outer.deflate(1),
      Paint()
        ..color = c.thickLine
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  void _drawCentered(Canvas canvas, String text, TextStyle style, Rect r) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset(
        r.left + (r.width - tp.width) / 2,
        r.top + (r.height - tp.height) / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(_BoardPainter old) => old.v != v || old.c != c;
}
