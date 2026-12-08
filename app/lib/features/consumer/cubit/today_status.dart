import '../../../core/order_rules.dart';
import '../../../models/delivery.dart';

enum TodayKind { none, delivered, notDelivered, onTheWay }

/// What to tell the customer about today's delivery.
class TodayInfo {
  final TodayKind kind;
  final String reason; // why it was not delivered
  final DateTime? deliveredAt;
  final List<OrderLine> lines;
  final int total; // rupees charged (delivered) or expected (on the way)

  const TodayInfo(this.kind, {this.reason = '', this.deliveredAt, this.lines = const [], this.total = 0});
}

/// Works out today's status from the rider's record (if any) and the plan.
/// [planned] and [plannedTotal] come from the schedule for today.
TodayInfo todayInfo({
  required String today,
  required DateTime now,
  required DairySettings settings,
  required Delivery? record,
  required List<OrderLine> planned,
  required int plannedTotal,
}) {
  if (record != null && record.status == DeliveryStatus.delivered) {
    return TodayInfo(
      TodayKind.delivered,
      deliveredAt: record.serverAt ?? record.clientAt,
      lines: record.lines.isEmpty ? planned : record.lines,
      total: record.amount - record.discount,
    );
  }
  if (record != null && record.status == DeliveryStatus.notDelivered) {
    return TodayInfo(TodayKind.notDelivered, reason: record.reason, lines: record.lines.isEmpty ? planned : record.lines);
  }
  if (planned.isEmpty) return const TodayInfo(TodayKind.none);

  // Nobody has marked it yet: on its way, or missed once the rider is locked out.
  final status = effectiveStatus(record, today, now, settings);
  if (status == DeliveryStatus.pending) {
    return TodayInfo(TodayKind.onTheWay, lines: planned, total: plannedTotal);
  }
  return TodayInfo(TodayKind.notDelivered, reason: NotDeliveredReason.missedWindow, lines: planned);
}
