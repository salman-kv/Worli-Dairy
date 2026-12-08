import 'package:equatable/equatable.dart';

import '../../../core/format.dart';
import '../../../core/ist_time.dart';
import '../../../core/order_rules.dart';
import '../../../models/delivery.dart';

/// Everything the rider's route screen shows. Immutable: the cubit makes a
/// new copy whenever something changes.
class RiderState extends Equatable {
  final String day; // today, IST day id
  final String tomorrow; // tomorrow, IST day id
  final DateTime now; // refreshed every 30 s so countdowns move
  final DairySettings settings;
  final List<Stop> stops; // today's stops in route order
  final List<Stop> tomorrowStops; // read-only preview
  final Set<String> unsyncedIds; // delivery ids with writes not yet on the server
  final Set<String> saving; // customer ids being saved (double tap guard)
  final bool loaded;
  final bool tomorrowLoaded;
  final bool showTomorrow;
  final String? error;
  final bool loadChecked;
  final bool reordering;
  final String? message; // one-off text for a SnackBar
  final int messageSeq;

  const RiderState({
    required this.day,
    required this.tomorrow,
    required this.now,
    this.settings = const DairySettings(),
    this.stops = const [],
    this.tomorrowStops = const [],
    this.unsyncedIds = const {},
    this.saving = const {},
    this.loaded = false,
    this.tomorrowLoaded = false,
    this.showTomorrow = false,
    this.error,
    this.loadChecked = false,
    this.reordering = false,
    this.message,
    this.messageSeq = 0,
  });

  RiderState copyWith({
    String? day,
    String? tomorrow,
    DateTime? now,
    DairySettings? settings,
    List<Stop>? stops,
    List<Stop>? tomorrowStops,
    Set<String>? unsyncedIds,
    Set<String>? saving,
    bool? loaded,
    bool? tomorrowLoaded,
    bool? showTomorrow,
    String? error,
    bool clearError = false,
    bool? loadChecked,
    bool? reordering,
    String? message,
  }) {
    return RiderState(
      day: day ?? this.day,
      tomorrow: tomorrow ?? this.tomorrow,
      now: now ?? this.now,
      settings: settings ?? this.settings,
      stops: stops ?? this.stops,
      tomorrowStops: tomorrowStops ?? this.tomorrowStops,
      unsyncedIds: unsyncedIds ?? this.unsyncedIds,
      saving: saving ?? this.saving,
      loaded: loaded ?? this.loaded,
      tomorrowLoaded: tomorrowLoaded ?? this.tomorrowLoaded,
      showTomorrow: showTomorrow ?? this.showTomorrow,
      error: clearError ? null : (error ?? this.error),
      loadChecked: loadChecked ?? this.loadChecked,
      reordering: reordering ?? this.reordering,
      message: message ?? this.message,
      messageSeq: message == null ? messageSeq : messageSeq + 1,
    );
  }

  // ---- lockout ----
  DateTime get lockout => OrderRules.lockoutInstant(IstTime.parseDay(day), settings);
  bool get windowOpen => OrderRules.canMarkDelivered(now, IstTime.parseDay(day), settings);
  int get minutesLeft => (lockout.difference(now).inSeconds / 60).ceil();
  bool get urgent => windowOpen && minutesLeft < 15;
  String get lockoutClock => clock(settings.lockoutHour, settings.lockoutMinute);

  /// Short time left, for the small chip: "45m left" or "1h 20m left".
  String get countdownText {
    if (!windowOpen) return 'Closed';
    final m = minutesLeft;
    return m >= 60 ? '${m ~/ 60}h ${m % 60}m left' : '${m}m left';
  }

  /// Short sentence, for screen readers.
  String get windowText {
    if (!windowOpen) return 'Window closed';
    final m = minutesLeft;
    final left = m >= 60 ? '${m ~/ 60} h ${m % 60} min' : '$m min';
    return 'Delivery window closes $lockoutClock, $left left';
  }

  /// Calm explanation shown once the window is closed. The time comes from settings.
  String get closedText => 'Delivery window closed at $lockoutClock. Open stops are marked '
      'Not delivered (missed window) and customers are not charged.';

  static const closedTip = 'Demo tip: admin can move the lockout time in Settings.';

  // ---- tomorrow ----
  bool get tomorrowEditable => OrderRules.canEditDay(now, IstTime.parseDay(tomorrow), settings);
  String get cutoffClock => clock(settings.cutoffHour, settings.cutoffMinute);
  String get tomorrowText => tomorrowEditable
      ? 'Planned, can still change until $cutoffClock'
      : 'Locked: orders for tomorrow closed at $cutoffClock';

  // ---- stops ----
  DeliveryStatus statusOf(Stop s) => effectiveStatus(s.record, day, now, settings);
  List<Stop> get openStops => [for (final s in stops) if (s.record == null) s];
  List<Stop> get doneStops => [for (final s in stops) if (s.record != null) s];
  int get pendingCount => openStops.where((s) => statusOf(s) == DeliveryStatus.pending).length;
  int get deliveredCount => stops.where((s) => statusOf(s) == DeliveryStatus.delivered).length;
  int get notDeliveredCount => stops.where((s) => statusOf(s) == DeliveryStatus.notDelivered).length;

  bool isUnsynced(Stop s) => unsyncedIds.contains(Delivery.makeId(day, s.customerId));

  /// When the last stop was finished, if every stop has been acted on.
  DateTime? get finishedAt {
    if (stops.isEmpty || openStops.isNotEmpty) return null;
    DateTime? last;
    for (final s in stops) {
      final at = s.record!.clientAt;
      if (at != null && (last == null || at.isAfter(last))) last = at;
    }
    return last;
  }

  /// Finished everything before the lockout: shown as a small performance chip.
  bool get finishedBeforeLockout {
    final at = finishedAt;
    return at != null && at.isBefore(lockout);
  }

  @override
  List<Object?> get props => [
        day, tomorrow, now, settings, stops, tomorrowStops, unsyncedIds, saving, loaded,
        tomorrowLoaded, showTomorrow, error, loadChecked, reordering, message, messageSeq,
      ];
}
