import 'package:flutter_test/flutter_test.dart';
import 'package:worli_dairy/core/order_rules.dart';
import 'package:worli_dairy/features/consumer/cubit/calendar_day.dart';
import 'package:worli_dairy/features/consumer/cutoff_text.dart';
import 'package:worli_dairy/models/delivery.dart';
import 'package:worli_dairy/models/product.dart';
import 'package:worli_dairy/models/subscription.dart';

void main() {
  const settings = DairySettings();
  const milk = Product(id: 'milk', name: 'Cow Milk', unit: '500 ml', price: 60, category: 'milk');
  final products = {'milk': milk};
  // 9 Dec 2026, 10:00 IST (before the 8 PM cutoff).
  final now = DateTime.utc(2026, 12, 9, 4, 30);

  DayInfo info(String day, List<Subscription> subs, {Map<String, Delivery> records = const {}}) => dayInfo(
        day: day,
        now: now,
        today: '2026-12-09',
        settings: settings,
        records: records,
        subs: subs,
        addOns: const [],
        products: products,
        firstRecordDay: '2026-12-02',
      );

  const daily = Subscription(id: 's', customerId: 'c', productId: 'milk', qty: 1, frequency: Frequency.daily, startDay: '2026-11-01');

  test('delivered and not delivered come from the rider record', () {
    final delivered = Delivery(id: 'a', day: '2026-12-05', customerId: 'c', riderId: 'r', status: DeliveryStatus.delivered);
    final failed = Delivery(
        id: 'b', day: '2026-12-06', customerId: 'c', riderId: 'r', status: DeliveryStatus.notDelivered, reason: NotDeliveredReason.gateLocked);
    final records = {'2026-12-05': delivered, '2026-12-06': failed};
    expect(info('2026-12-05', [daily], records: records).kind, DayKind.delivered);
    final bad = info('2026-12-06', [daily], records: records);
    expect(bad.kind, DayKind.notDelivered);
    expect(bad.note, NotDeliveredReason.gateLocked);
  });

  test('skipped and paused days are grey, future scheduled days are upcoming', () {
    const skipped = Subscription(
        id: 's', customerId: 'c', productId: 'milk', qty: 1, frequency: Frequency.daily, startDay: '2026-11-01', skippedDays: ['2026-12-10']);
    const paused = Subscription(
        id: 's', customerId: 'c', productId: 'milk', qty: 1, frequency: Frequency.daily, startDay: '2026-11-01', pauseFrom: '2026-12-12', pauseTo: '2026-12-14');
    expect(info('2026-12-10', [skipped]).kind, DayKind.skipped);
    expect(info('2026-12-13', [paused]).kind, DayKind.skipped);
    expect(info('2026-12-11', [daily]).kind, DayKind.upcoming);
  });

  test('days before any record stay empty, a planned past day with no record is not delivered', () {
    expect(info('2026-11-20', [daily]).kind, DayKind.none);
    expect(info('2026-12-07', [daily]).kind, DayKind.notDelivered);
  });

  test('cutoff messages tell the customer when changes apply', () {
    expect(cutoffMessage(now, settings), contains('8:00 PM'));
    expect(cutoffMessage(now, settings), contains('Fri, 11 Dec'));
    final late = DateTime.utc(2026, 12, 9, 14, 45); // 8:15 PM IST
    expect(cutoffMessage(late, settings), startsWith('Tomorrow is locked'));
    expect(appliesText(late, settings), contains('Fri, 11 Dec'));
  });
}
