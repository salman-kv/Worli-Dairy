import '../../../core/order_rules.dart';
import '../../../core/schedule_rules.dart';
import '../../../models/delivery.dart';
import '../../../models/product.dart';
import '../../../models/subscription.dart';

enum DayKind { none, delivered, skipped, notDelivered, upcoming }

/// What the calendar shows for one day.
class DayInfo {
  final DayKind kind;
  final String note; // reason or short explanation, shown on tap
  final List<OrderLine> lines;
  final Delivery? record; // the rider's record, when there is one (amount, offer saving, time)
  const DayInfo(this.kind, {this.note = '', this.lines = const [], this.record});
}

/// Works out one calendar day from the rider's record and the schedule.
///
/// [firstRecordDay] is the oldest day we have any delivery record for. Days
/// before it are shown empty, so old days from before the app was used do not
/// turn red.
DayInfo dayInfo({
  required String day,
  required DateTime now,
  required String today,
  required DairySettings settings,
  required Map<String, Delivery> records,
  required List<Subscription> subs,
  required List<AddOn> addOns,
  required Map<String, Product> products,
  String? firstRecordDay,
}) {
  final record = records[day];
  if (record != null && record.status == DeliveryStatus.delivered) {
    return DayInfo(DayKind.delivered, note: 'Delivered', lines: record.lines, record: record);
  }
  if (record != null && record.status == DeliveryStatus.notDelivered) {
    return DayInfo(DayKind.notDelivered, note: record.reason.isEmpty ? 'Not delivered' : record.reason, lines: record.lines, record: record);
  }

  // Nobody has recorded this day (or it is still pending): look at the plan.
  final scheduledSubs = [for (final s in subs) if (ScheduleRules.isScheduled(s, day)) s];
  final lines = ScheduleRules.linesFor(subs: subs, addOns: addOns, products: products, day: day);

  if (lines.isEmpty) {
    if (scheduledSubs.isEmpty) return const DayInfo(DayKind.none);
    final paused = scheduledSubs.any((s) => ScheduleRules.isPaused(s, day));
    return DayInfo(DayKind.skipped, note: paused ? 'Skipped: your delivery is paused' : 'Skipped by you');
  }

  if (day.compareTo(today) > 0) return DayInfo(DayKind.upcoming, note: 'Scheduled', lines: lines);

  if (day == today) {
    final status = effectiveStatus(record, day, now, settings);
    if (status == DeliveryStatus.pending) return DayInfo(DayKind.upcoming, note: 'Out for delivery today', lines: lines);
    return DayInfo(DayKind.notDelivered, note: NotDeliveredReason.missedWindow, lines: lines);
  }

  // A past day with a plan but no record.
  if (firstRecordDay != null && day.compareTo(firstRecordDay) >= 0) {
    return DayInfo(DayKind.notDelivered, note: NotDeliveredReason.missedWindow, lines: lines);
  }
  return const DayInfo(DayKind.none);
}
