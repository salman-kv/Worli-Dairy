import 'ist_time.dart';

/// Admin-configurable times. Defaults come from the brief.
class DairySettings {
  final int cutoffHour; // order cutoff, IST (8 PM)
  final int cutoffMinute;
  final int lockoutHour; // rider lockout, IST (7 AM)
  final int lockoutMinute;

  const DairySettings({
    this.cutoffHour = 20,
    this.cutoffMinute = 0,
    this.lockoutHour = 7,
    this.lockoutMinute = 0,
  });
}

/// Pure functions for the two time rules. No Flutter, no Firebase, so they
/// are easy to read and unit test.
class OrderRules {
  /// The first delivery day a customer can still change.
  ///
  /// Before the cutoff, tomorrow is still open. After the cutoff, tomorrow is
  /// locked, so changes apply from the day after tomorrow.
  static DateTime firstEditableDay(DateTime now, DairySettings s) {
    final today = IstTime.dayOf(now);
    final cutoffToday = IstTime.instantAt(today, s.cutoffHour, s.cutoffMinute);
    final beforeCutoff = now.isBefore(cutoffToday);
    return IstTime.addDays(today, beforeCutoff ? 1 : 2);
  }

  /// Can the customer still change the delivery on [day]?
  static bool canEditDay(DateTime now, DateTime day, DairySettings s) {
    return !day.isBefore(firstEditableDay(now, s));
  }

  /// The moment the rider is locked out for deliveries on [day].
  static DateTime lockoutInstant(DateTime day, DairySettings s) {
    return IstTime.instantAt(day, s.lockoutHour, s.lockoutMinute);
  }

  /// Can a rider still mark a stop Delivered on [day]?
  ///
  /// [serverNow] must be the server's time, never the phone's.
  static bool canMarkDelivered(DateTime serverNow, DateTime day, DairySettings s) {
    final isToday = IstTime.dayOf(serverNow) == day;
    return isToday && serverNow.isBefore(lockoutInstant(day, s));
  }
}
