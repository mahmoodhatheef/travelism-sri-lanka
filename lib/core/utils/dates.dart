import 'package:intl/intl.dart';

/// Date helpers. Trips and expenses store calendar dates only
/// (no time), written as "yyyy-MM-dd" text so they sort correctly and
/// look the same in SQLite and Firestore.
class Dates {
  Dates._();

  static final DateFormat _iso = DateFormat('yyyy-MM-dd');
  static final DateFormat _display = DateFormat('d MMM yyyy');
  static final DateFormat _short = DateFormat('d MMM');

  /// Removes the time part: 3 Dec 2026 14:35 -> 3 Dec 2026 00:00.
  static DateTime dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static DateTime today() => dateOnly(DateTime.now());

  static String toIso(DateTime value) => _iso.format(value);

  /// Parses "2026-12-03". Falls back to today if the text is invalid.
  static DateTime parseIso(String? text) {
    if (text == null || text.isEmpty) return today();
    final parsed = DateTime.tryParse(text);
    return parsed == null ? today() : dateOnly(parsed);
  }

  static String display(DateTime value) => _display.format(value);

  /// "3 Dec - 6 Dec 2026"
  static String range(DateTime start, DateTime end) =>
      '${_short.format(start)} - ${_display.format(end)}';

  /// Whole days from [start] to [end]. Uses UTC so daylight-saving
  /// changes can never produce an off-by-one error.
  static int daysBetween(DateTime start, DateTime end) {
    final a = DateTime.utc(start.year, start.month, start.day);
    final b = DateTime.utc(end.year, end.month, end.day);
    return b.difference(a).inDays;
  }

  /// "Just now", "5 min ago", "2 h ago" or a date.
  static String relative(DateTime? value) {
    if (value == null) return 'Never';
    final diff = DateTime.now().difference(value);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} h ago';
    return display(value);
  }
}
