import 'package:intl/intl.dart';

final _inr = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

/// Paise -> "₹500" (or "Free" for zero / missing fees).
String formatFee(int? paise) {
  if (paise == null || paise == 0) return 'Free';
  return _inr.format(paise / 100);
}

/// "23 Jan" or "23–24 Jan" or "31 Jan – 2 Feb".
String formatDateRange(DateTime start, DateTime end) {
  final day = DateFormat('d');
  final dayMonth = DateFormat('d MMM');
  if (start == end) return dayMonth.format(start);
  if (start.month == end.month && start.year == end.year) {
    return '${day.format(start)}–${dayMonth.format(end)}';
  }
  return '${dayMonth.format(start)} – ${dayMonth.format(end)}';
}
