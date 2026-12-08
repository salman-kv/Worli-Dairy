import 'package:flutter_test/flutter_test.dart';
import 'package:worli_dairy/core/frequency_text.dart';
import 'package:worli_dairy/core/schedule_rules.dart';
import 'package:worli_dairy/core/stop_builder.dart';
import 'package:worli_dairy/core/wallet_rules.dart';
import 'package:worli_dairy/models/delivery.dart';
import 'package:worli_dairy/models/product.dart';
import 'package:worli_dairy/models/subscription.dart';

const milk = Product(id: 'milk', name: 'Cow Milk', unit: '500 ml', price: 60, category: 'milk');
const curd = Product(id: 'curd', name: 'Curd', unit: '400 g', price: 50, category: 'curd');
final products = {'milk': milk, 'curd': curd};

Subscription sub({
  Frequency f = Frequency.daily,
  int everyDays = 2,
  int planDays = 0,
  int discount = 0,
  int qty = 1,
  String start = '2026-12-01',
  String? endDay,
  List<int> weekdays = const [],
}) =>
    Subscription(
      id: 's',
      customerId: 'c1',
      productId: 'milk',
      qty: qty,
      frequency: f,
      weekdays: weekdays,
      startDay: start,
      everyDays: everyDays,
      planDays: planDays,
      planDiscountPct: discount,
      endDay: endDay,
    );

void main() {
  group('every N days', () {
    test('every 3 days delivers on the start day and every third day after', () {
      final s = sub(f: Frequency.interval, everyDays: 3);
      final delivering = [for (var d = 1; d <= 10; d++) if (ScheduleRules.qtyOn(s, '2026-12-${d.toString().padLeft(2, '0')}') > 0) d];
      expect(delivering, [1, 4, 7, 10]);
    });

    test('every 4 days', () {
      final s = sub(f: Frequency.interval, everyDays: 4);
      expect(ScheduleRules.isScheduled(s, '2026-12-05'), isTrue);
      expect(ScheduleRules.isScheduled(s, '2026-12-03'), isFalse);
    });

    test('old "alternate" data still means every 2 days', () {
      final s = sub(f: Frequency.alternate);
      expect(ScheduleRules.isScheduled(s, '2026-12-03'), isTrue);
      expect(ScheduleRules.isScheduled(s, '2026-12-04'), isFalse);
    });

    test('weekends and weekdays are weekday lists', () {
      final weekend = sub(f: Frequency.weekdays, weekdays: [6, 7]);
      expect(ScheduleRules.isScheduled(weekend, '2026-12-05'), isTrue); // Saturday
      expect(ScheduleRules.isScheduled(weekend, '2026-12-07'), isFalse); // Monday
    });

    test('cost per day is the price divided by the gap', () {
      expect(ScheduleRules.costPerDay([sub(f: Frequency.interval, everyDays: 3)], products), 20);
      expect(ScheduleRules.costPerDay([sub(f: Frequency.alternate)], products), 30);
      expect(ScheduleRules.costPerDay([sub(f: Frequency.weekdays, weekdays: [6, 7])], products), closeTo(60 * 2 / 7, 0.001));
    });

    test('cost per day uses the discounted price', () {
      expect(ScheduleRules.costPerDay([sub(discount: 10)], products), 54);
    });
  });

  group('cancelling before the first delivery', () {
    test('a plan whose end day is before its start counts as ended', () {
      final s = sub(start: '2026-12-09', planDays: 28, endDay: '2026-12-08');
      expect(s.endedBefore('2026-12-08'), isTrue);
    });

    test('a started plan cancelled for today is still live today', () {
      final s = sub(start: '2026-12-01', planDays: 28, endDay: '2026-12-08');
      expect(s.endedBefore('2026-12-08'), isFalse);
      expect(s.endedBefore('2026-12-09'), isTrue);
    });
  });

  group('plan length', () {
    test('a 28 day plan from 11 Dec ends on 7 Jan', () {
      expect(sub(start: '2026-12-11', planDays: 28).planEndDay, '2027-01-07');
    });

    test('an ongoing subscription has no plan end', () {
      expect(sub().planEndDay, isNull);
    });

    test('no deliveries after the plan end, the last day still delivers', () {
      final s = sub(start: '2026-12-11', planDays: 28, endDay: '2027-01-07');
      expect(ScheduleRules.qtyOn(s, '2027-01-07'), 1);
      expect(ScheduleRules.qtyOn(s, '2027-01-08'), 0);
    });

    test('a plan end is not a cancellation, an earlier end day is', () {
      expect(sub(start: '2026-12-11', planDays: 28, endDay: '2027-01-07').cancelled, isFalse);
      expect(sub(start: '2026-12-11', planDays: 28, endDay: '2026-12-20').cancelled, isTrue);
      expect(sub(endDay: '2026-12-20').cancelled, isTrue);
      expect(sub().cancelled, isFalse);
    });

    test('the new fields are stored and old documents still load', () {
      final s = sub(f: Frequency.interval, everyDays: 3, planDays: 84, discount: 15, endDay: '2027-02-22');
      final back = Subscription.fromMap('s', s.toMap());
      expect([back.frequency, back.everyDays, back.planDays, back.planDiscountPct], [Frequency.interval, 3, 84, 15]);
      final old = Subscription.fromMap('o', {'customerId': 'c1', 'productId': 'milk', 'qty': 1, 'frequency': 'alternate', 'startDay': '2026-12-01'});
      expect([old.everyDays, old.planDays, old.planDiscountPct, old.endDay], [2, 0, 0, null]);
    });
  });

  group('plan prices', () {
    test('60 becomes 54, 51 and 48 for 10, 15 and 20 percent', () {
      expect(ScheduleRules.unitPrice(60, 10), 54);
      expect(ScheduleRules.unitPrice(60, 15), 51);
      expect(ScheduleRules.unitPrice(60, 20), 48);
      expect(ScheduleRules.unitPrice(60, 0), 60);
    });

    List<OrderLine> lines(List<Subscription> subs, [List<AddOn> addOns = const []]) =>
        ScheduleRules.linesFor(subs: subs, addOns: addOns, products: products, day: '2026-12-09');

    test('a subscription line carries the discounted price', () {
      final l = lines([sub(discount: 10, qty: 2)]);
      expect([l.single.price, l.single.qty], [54, 2]);
      expect(WalletRules.billFor(l), 108);
    });

    test('an add-on of the same product stays a separate full-price line', () {
      final l = lines([sub(discount: 10)], [const AddOn(id: 'a', customerId: 'c1', productId: 'milk', qty: 1, day: '2026-12-09')]);
      expect(l.map((x) => '${x.productId}:${x.qty}@${x.price}'), ['milk:1@54', 'milk:1@60']);
      expect(WalletRules.billFor(l), 114);
    });

    test('subscriptions with the same price merge into one line', () {
      final l = lines([sub(discount: 10), sub(discount: 10, qty: 2)]);
      expect(l.single.qty, 3);
    });

    test('different plan discounts of one product are separate lines', () {
      expect(lines([sub(discount: 10), sub(discount: 20)]).map((l) => l.price), [54, 48]);
    });

    test('demand totals add up lines of the same product', () {
      final stop = Stop(
        day: '2026-12-09',
        customerId: 'c1',
        customerName: 'A',
        address: '',
        instructions: '',
        routeSeq: 1,
        balance: 0,
        lines: lines([sub(discount: 10)], [const AddOn(id: 'a', customerId: 'c1', productId: 'milk', qty: 2, day: '2026-12-09')]),
      );
      expect(StopBuilder.totalsByProduct([stop]), {'Cow Milk 500 ml': 3});
    });
  });

  group('plan wording', () {
    String label(Frequency f, {int every = 2, List<int> days = const []}) => frequencyLabel(sub(f: f, everyDays: every, weekdays: days));

    test('labels', () {
      expect(label(Frequency.daily), 'every day');
      expect(label(Frequency.alternate), 'every 2 days');
      expect(label(Frequency.interval, every: 3), 'every 3 days');
      expect(label(Frequency.weekdays, days: [1, 2, 3, 4, 5]), 'weekdays');
      expect(label(Frequency.weekdays, days: [7, 6]), 'weekends');
      expect(label(Frequency.weekdays, days: [5, 1, 3]), 'Mon, Wed, Fri');
      expect(capitalised('every day'), 'Every day');
    });
  });
}
