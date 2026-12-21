import 'package:intl/intl.dart';

class AppFormatters {
  AppFormatters._();

  static String formatShortDate(DateTime date) {
    return DateFormat('MMM d, yyyy').format(date);
  }

  static String formatDays(int days) {
    if (days <= 0) return 'Same day';
    if (days == 1) return '1 day';
    return '$days days';
  }

  static String formatHourRange(int openHour, int closeHour) {
    String fmt(int hour) {
      final period = hour >= 12 ? 'PM' : 'AM';
      final h = hour % 12 == 0 ? 12 : hour % 12;
      return '$h:00 $period';
    }

    return '${fmt(openHour)} – ${fmt(closeHour)}';
  }

  static String normalize(String input) => input.trim().toLowerCase();
}
