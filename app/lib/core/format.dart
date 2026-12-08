import 'package:intl/intl.dart';

import 'ist_time.dart';

/// Small text formatters shared by every screen.

/// 60 -> "₹60", -1250 -> "-₹1,250"
String rupees(int amount) {
  final text = NumberFormat.decimalPattern('en_IN').format(amount.abs());
  return '${amount < 0 ? '-' : ''}₹$text';
}

/// "2026-12-09" -> "Wed, 9 Dec"
String prettyDay(String dayId) => DateFormat('EEE, d MMM').format(IstTime.parseDay(dayId));

/// "2026-12-09" -> "9 Dec 2026"
String longDay(String dayId) => DateFormat('d MMM yyyy').format(IstTime.parseDay(dayId));

/// A real instant -> "9 Dec, 6:42 AM" in IST.
String prettyTime(DateTime instant) => DateFormat('d MMM, h:mm a').format(IstTime.toIst(instant));

/// 7, 0 -> "7:00 AM"
String clock(int hour, int minute) {
  final h = hour % 12 == 0 ? 12 : hour % 12;
  final m = minute.toString().padLeft(2, '0');
  return '$h:$m ${hour < 12 ? 'AM' : 'PM'}';
}
