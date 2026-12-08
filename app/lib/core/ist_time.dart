/// All business time in this app is IST (UTC+5:30), whatever the phone's
/// time zone is. India has no daylight saving, so a fixed offset is enough.
///
/// A "day" is represented as a DateTime.utc(year, month, day) so it never
/// shifts with the device's local time zone.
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

  static DateTime addDays(DateTime day, int days) => day.add(Duration(days: days));
}
