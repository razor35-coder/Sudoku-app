/// mm:ss, or h:mm:ss from one hour.
String formatDuration(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
  final sec = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return h > 0 ? '$h:$m:$sec' : '$m:$sec';
}

/// Formats milliseconds or a dash.
String formatMs(int? ms) =>
    ms == null ? '—' : formatDuration(Duration(milliseconds: ms));
