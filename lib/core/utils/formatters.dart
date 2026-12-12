import 'package:intl/intl.dart';

/// Helpers that turn raw values into user-friendly text.
class Formatters {
  Formatters._();

  static final NumberFormat _thousands = NumberFormat.decimalPattern('en_US');

  /// 12500 -> "LKR 12,500"
  static String lkr(num amount) => 'LKR ${_thousands.format(amount.round())}';

  /// 7.957, 80.7603 -> "7.9570° N, 80.7603° E"
  static String coordinates(double lat, double lng) {
    final latText = '${lat.abs().toStringAsFixed(4)}° ${lat >= 0 ? 'N' : 'S'}';
    final lngText = '${lng.abs().toStringAsFixed(4)}° ${lng >= 0 ? 'E' : 'W'}';
    return '$latText, $lngText';
  }
}
