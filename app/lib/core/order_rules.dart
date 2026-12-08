import 'ist_time.dart';

/// Admin-configurable times. Defaults come from the brief.
class DairySettings {
  final int cutoffHour; // order cutoff, IST (8 PM)
  final int cutoffMinute;
  final int lockoutHour; // rider lockout, IST (7 AM)
  final int lockoutMinute;

  /// How long after the lockout a phone may still sync an action it took
  /// before the lockout while offline.
  final int offlineGraceMinutes;

  const DairySettings({
    this.cutoffHour = 20,
    this.cutoffMinute = 0,
    this.lockoutHour = 7,
    this.lockoutMinute = 0,
    this.offlineGraceMinutes = 60,
  });

  factory DairySettings.fromMap(Map<String, dynamic> m) => DairySettings(
        cutoffHour: (m['cutoffHour'] ?? 20) as int,
        cutoffMinute: (m['cutoffMinute'] ?? 0) as int,
        lockoutHour: (m['lockoutHour'] ?? 7) as int,
        lockoutMinute: (m['lockoutMinute'] ?? 0) as int,
        offlineGraceMinutes: (m['offlineGraceMinutes'] ?? 60) as int,
      );

  Map<String, dynamic> toMap() => {
        'cutoffHour': cutoffHour,
        'cutoffMinute': cutoffMinute,
        'lockoutHour': lockoutHour,
        'lockoutMinute': lockoutMinute,
        'offlineGraceMinutes': offlineGraceMinutes,
      };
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

  /// Should the server accept a Delivered action that reached it late?
  ///
  /// The phone's clock is not trusted on its own. The action is accepted only
  /// if ALL of these hold:
  ///  1. the phone says it happened before the lockout,
  ///  2. it reached the server within the grace window after the lockout,
  ///  3. the phone's time is not in the future compared with the server, and
  ///  4. the phone's time is not earlier than the last time the server saw
  ///     this rider online (so the clock was not wound back).
  static bool acceptLateAction({
    required DateTime phoneTime,
    required DateTime serverNow,
    required DateTime day,
    required DateTime lastServerSeen,
    required DairySettings s,
  }) {
    final lockout = lockoutInstant(day, s);
    final deadline = lockout.add(Duration(minutes: s.offlineGraceMinutes));
    return phoneTime.isBefore(lockout) &&
        serverNow.isBefore(deadline) &&
        !phoneTime.isAfter(serverNow) &&
        !phoneTime.isBefore(lastServerSeen);
  }
}
