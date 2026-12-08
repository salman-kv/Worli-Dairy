/// All business time in this app is IST (UTC+5:30), whatever the phone's
/// time zone is. India has no daylight saving, so a fixed offset is enough.
///
/// A "day" is a DateTime.utc(year, month, day) so it never shifts with the
/// device's time zone. In Firestore a day is stored as text, "2026-12-09".
class IstTime {
  static const Duration offset = Duration(hours: 5, minutes: 30);

  /// Wall-clock time in IST for a real instant. Read it with the
  /// year/month/day/hour/minute getters.
  static DateTime toIst(DateTime instant) => instant.toUtc().add(offset);

  /// The IST calendar day (midnight, UTC-flagged) that the instant falls on.
  static DateTime dayOf(DateTime instant) {
    final ist = toIst(instant);
    return DateTime.utc(ist.year, ist.month, ist.day);
  }

  /// The real instant at which [hour]:[minute] IST happens on [day].
  static DateTime instantAt(DateTime day, int hour, int minute) {
    return DateTime.utc(day.year, day.month, day.day, hour, minute).subtract(offset);
  }

  /// Day id used in Firestore, e.g. "2026-12-09".
  static String dayId(DateTime day) {
    final m = day.month.toString().padLeft(2, '0');
    final d = day.day.toString().padLeft(2, '0');
    return '${day.year}-$m-$d';
  }

  /// Turns "2026-12-09" back into a day.
  static DateTime parseDay(String id) {
    final p = id.split('-').map(int.parse).toList();
    return DateTime.utc(p[0], p[1], p[2]);
  }

  static DateTime addDays(DateTime day, int days) => day.add(Duration(days: days));

  /// Today's day id in IST.
  static String todayId(DateTime now) => dayId(dayOf(now));

  /// Tomorrow's day id in IST.
  static String tomorrowId(DateTime now) => dayId(addDays(dayOf(now), 1));
}
