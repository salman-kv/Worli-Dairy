import 'package:intl/intl.dart';

import '../../core/ist_time.dart';

/// Small text helpers used by several consumer screens.

/// A real instant as a clock time in IST, e.g. "6:42 AM".
String timeOnly(DateTime instant) => DateFormat('h:mm a').format(IstTime.toIst(instant));

/// Heading above a group of statement lines: "Today", "Yesterday", "5 Dec".
String dayHeader(String dayId, String todayId) {
  if (dayId == todayId) return 'Today';
  final yesterday = IstTime.dayId(IstTime.addDays(IstTime.parseDay(todayId), -1));
  if (dayId == yesterday) return 'Yesterday';
  final day = IstTime.parseDay(dayId);
  final sameYear = day.year == IstTime.parseDay(todayId).year;
  return DateFormat(sameYear ? 'd MMM' : 'd MMM yyyy').format(day);
}
