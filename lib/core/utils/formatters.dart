import 'package:intl/intl.dart';

/// Consistent numerical and date formatting helpers for AkademikFC.
class AppFormatters {
  const AppFormatters._();

  static String formatGpa(double? value) {
    if (value == null) return '-';
    return value.toStringAsFixed(2);
  }

  static String formatAttendance(double? value) {
    if (value == null) return '-';
    return '${value.toStringAsFixed(1)}%';
  }

  static String formatSelfEfficacy(double? value) {
    if (value == null) return '-';
    return value.toStringAsFixed(2);
  }

  static String formatDateTime(DateTime dt) {
    return DateFormat('dd MMM yyyy, HH:mm').format(dt.toLocal());
  }

  /// Converts internal `UPPER_SNAKE_CASE` codes into readable Title Case text
  /// when no catalog display name is available.
  static String humanizeCode(String code) {
    final words = code
        .split('_')
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase());
    return words.join(' ');
  }
}
