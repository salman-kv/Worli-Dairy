import 'package:flutter_test/flutter_test.dart';
import 'package:worli_dairy/core/ist_time.dart';
import 'package:worli_dairy/core/offer_rules.dart';
import 'package:worli_dairy/core/order_rules.dart';
import 'package:worli_dairy/core/schedule_rules.dart';
import 'package:worli_dairy/core/streak_rules.dart';
import 'package:worli_dairy/core/wallet_rules.dart';
import 'package:worli_dairy/models/delivery.dart';
import 'package:worli_dairy/models/money.dart';
import 'package:worli_dairy/models/product.dart';
import 'package:worli_dairy/models/subscription.dart';

const milk = Product(id: 'milk', name: 'Cow Milk', unit: '500 ml', price: 60, category: 'milk');
const curd = Product(id: 'curd', name: 'Curd', unit: '400 g', price: 50, category: 'curd');
final products = {'milk': milk, 'curd': curd};

Subscription sub({
  Frequency f = Frequency.daily,
  List<String> skipped = const [],
  String? pauseFrom,
  String? pauseTo,
  int qty = 1,
  int? newQty,
  String? newQtyFrom,
  List<int> weekdays = const [],
}) =>
    Subscription(
      id: 's1',
      customerId: 'c1',
      productId: 'milk',
      qty: qty,
      frequency: f,
      weekdays: weekdays,
      startDay: '2026-12-01',
      skippedDays: skipped,
      pauseFrom: pauseFrom,
      pauseTo: pauseTo,
      newQty: newQty,
      newQtyFrom: newQtyFrom,
    );

Delivery delivered({bool failed = false}) => Delivery(
      id: 'd',
      day: '2026-12-01',
      customerId: 'c1',
      riderId: 'r1',
      status: DeliveryStatus.delivered,
      paymentFailed: failed,
    );

Delivery missed() => const Delivery(
      id: 'd',
      day: '2026-12-01',
      customerId: 'c1',
      riderId: 'r1',
      status: DeliveryStatus.notDelivered,
    );

void main() {
  group('schedule', () {
    test('daily delivers every day after the start', () {
      expect(ScheduleRules.qtyOn(sub(), '2026-12-05'), 1);
      expect(ScheduleRules.qtyOn(sub(), '2026-11-30'), 0);
    });

    test('alternate days: every second day from the start', () {
      final s = sub(f: Frequency.alternate);
      expect(ScheduleRules.qtyOn(s, '2026-12-01'), 1);
      expect(ScheduleRules.qtyOn(s, '2026-12-02'), 0);
      expect(ScheduleRules.qtyOn(s, '2026-12-03'), 1);
    });

    test('chosen weekdays only (Mon and Thu)', () {
      final s = sub(f: Frequency.weekdays, weekdays: [1, 4]);
      expect(ScheduleRules.qtyOn(s, '2026-12-07'), 1); // Monday
      expect(ScheduleRules.qtyOn(s, '2026-12-08'), 0); // Tuesday
      expect(ScheduleRules.qtyOn(s, '2026-12-10'), 1); // Thursday
    });

    test('a skipped day delivers nothing', () {
      expect(ScheduleRules.qtyOn(sub(skipped: ['2026-12-09']), '2026-12-09'), 0);
    });

    test('vacation pause covers the whole range, both ends included', () {
      final s = sub(pauseFrom: '2026-12-10', pauseTo: '2026-12-12');
      expect(ScheduleRules.qtyOn(s, '2026-12-09'), 1);
      expect(ScheduleRules.qtyOn(s, '2026-12-10'), 0);
      expect(ScheduleRules.qtyOn(s, '2026-12-12'), 0);
      expect(ScheduleRules.qtyOn(s, '2026-12-13'), 1);
    });

    test('a cancelled subscription stops after its last day', () {
      final base = sub();
      final s = Subscription.fromMap('s1', {...base.toMap(), 'endDay': '2026-12-09'});
      expect(ScheduleRules.qtyOn(s, '2026-12-09'), 1); // already packed, still delivered
      expect(ScheduleRules.qtyOn(s, '2026-12-10'), 0);
    });

    test('a quantity change starts on its own day', () {
      final s = sub(qty: 1, newQty: 2, newQtyFrom: '2026-12-10');
      expect(ScheduleRules.qtyOn(s, '2026-12-09'), 1);
      expect(ScheduleRules.qtyOn(s, '2026-12-10'), 2);
    });

    test('add-ons are added on top of the subscription', () {
      final lines = ScheduleRules.linesFor(
        subs: [sub()],
        addOns: [const AddOn(id: 'a', customerId: 'c1', productId: 'curd', qty: 1, day: '2026-12-09')],
        products: products,
        day: '2026-12-09',
      );
      expect(lines.map((l) => '${l.productId}:${l.qty}'), ['milk:1', 'curd:1']);
      expect(WalletRules.billFor(lines), 110);
    });
  });

  group('wallet', () {
    test('warns when balance covers less than 2 days', () {
      expect(WalletRules.isLow(100, 60), isTrue); // 1.6 days
      expect(WalletRules.isLow(120, 60), isFalse); // exactly 2 days
    });

    test('no warning without a subscription', () {
      expect(WalletRules.isLow(0, 0), isFalse);
    });

    test('daily cost: alternate days is half', () {
      expect(ScheduleRules.costPerDay([sub(f: Frequency.alternate)], products), 30);
    });

    test('payment fails when balance cannot pay the bill after discount', () {
      expect(WalletRules.paymentFails(50, 60, 0), isTrue);
      expect(WalletRules.paymentFails(50, 60, 10), isFalse);
    });

    test('charge id is stable, so a second charge for the same stop is rejected', () {
      expect(WalletRules.chargeId('2026-12-09_c1'), WalletRules.chargeId('2026-12-09_c1'));
    });
  });

  group('offers', () {
    const bonus = Offer(
      id: 'o1',
      name: 'Rs 100 on Rs 2000',
      description: '',
      type: OfferType.rechargeBonus,
      minRecharge: 2000,
      bonus: 100,
      startDay: '2026-12-01',
      endDay: '2026-12-31',
      perCustomerLimit: 2,
    );
    const trial = Offer(
      id: 'o2',
      name: 'First 7 days at Rs 1',
      description: '',
      type: OfferType.trialPrice,
      trialDays: 7,
      trialDayPrice: 1,
      newCustomersOnly: true,
      startDay: '2026-12-01',
      endDay: '2026-12-31',
    );

    test('bonus applies from the minimum recharge', () {
      expect(OfferRules.rechargeBonus(bonus, 1999), 0);
      expect(OfferRules.rechargeBonus(bonus, 2000), 100);
    });

    test('usage limit per customer is enforced', () {
      bool ok(int used) => OfferRules.canUse(bonus, today: '2026-12-09', timesUsed: used, isNewCustomer: false);
      expect(ok(1), isTrue);
      expect(ok(2), isFalse);
    });

    test('expired, switched-off and not-yet-started offers cannot be used', () {
      bool ok(Offer o, String day) => OfferRules.canUse(o, today: day, timesUsed: 0, isNewCustomer: true);
      expect(ok(bonus, '2027-01-01'), isFalse);
      expect(ok(bonus, '2026-11-30'), isFalse);
      final off = Offer.fromMap('x', {...bonus.toMap(), 'active': false});
      expect(ok(off, '2026-12-09'), isFalse);
    });

    test('new-customer offers reject existing customers', () {
      expect(OfferRules.canUse(trial, today: '2026-12-09', timesUsed: 0, isNewCustomer: false), isFalse);
      expect(OfferRules.canUse(trial, today: '2026-12-09', timesUsed: 0, isNewCustomer: true), isTrue);
    });

    test('trial price caps the daily bill at Rs 1', () {
      expect(OfferRules.trialDiscount(trial, 60), 59);
      expect(OfferRules.trialTotalSaving(trial, 60), 59 * 7);
      expect(OfferRules.trialDiscount(trial, 1), 0);
    });

    test('best recharge offer picks the biggest bonus the customer may use', () {
      const small = Offer(
        id: 'o3', name: 'Rs 20 on Rs 500', description: '', type: OfferType.rechargeBonus,
        minRecharge: 500, bonus: 20, startDay: '2026-12-01', endDay: '2026-12-31',
      );
      final best = OfferRules.bestRechargeOffer([small, bonus], 2000,
          today: '2026-12-09', isNewCustomer: false, usedCounts: {});
      expect(best?.id, 'o1');
      final afterLimit = OfferRules.bestRechargeOffer([small, bonus], 2000,
          today: '2026-12-09', isNewCustomer: false, usedCounts: {'o1': 2});
      expect(afterLimit?.id, 'o3');
    });
  });

  group('streak', () {
    test('counts consecutive successful deliveries', () {
      expect(StreakRules.current([delivered(), delivered(), delivered()]), 3);
    });

    test('a failed payment stops the count', () {
      expect(StreakRules.current([delivered(), delivered(failed: true), delivered()]), 1);
    });

    test('a not-delivered day (or a pause) does not break or grow it', () {
      expect(StreakRules.current([delivered(), missed(), delivered()]), 2);
    });

    test('milestones can be claimed once', () {
      expect(StreakRules.unclaimed(8, {}), [7]);
      expect(StreakRules.unclaimed(8, {7}), isEmpty);
      expect(StreakRules.unclaimed(31, {7}), [30]);
      expect(StreakRules.next(8), 30);
      expect(StreakRules.next(90), isNull);
      expect(StreakRules.rewardId('c1', 7), 'reward_c1_7');
    });
  });

  group('offline action after lockout', () {
    const s = DairySettings();
    final day = DateTime.utc(2026, 12, 9);
    DateTime at(int h, int m) => IstTime.instantAt(day, h, m);

    bool accept(DateTime phone, DateTime server, {DateTime? lastSeen}) => OrderRules.acceptLateAction(
        phoneTime: phone, serverNow: server, day: day, lastServerSeen: lastSeen ?? at(6, 0), s: s);

    test('6:55 on the phone, synced at 7:20: accepted', () {
      expect(accept(at(6, 55), at(7, 20)), isTrue);
    });

    test('synced after the grace window: rejected', () {
      expect(accept(at(6, 55), at(8, 5)), isFalse);
    });

    test('phone says 7:10, after the lockout: rejected', () {
      expect(accept(at(7, 10), at(7, 20)), isFalse);
    });

    test('phone clock wound back before the last time the server saw it: rejected', () {
      expect(accept(at(5, 0), at(7, 20), lastSeen: at(6, 30)), isFalse);
    });

    test('phone time in the future compared with the server: rejected', () {
      expect(accept(at(6, 59), at(6, 30)), isFalse);
    });
  });

  test('IST day helpers', () {
    final now = DateTime.utc(2026, 12, 8, 19, 0); // 00:30 IST on 9 Dec
    expect(IstTime.todayId(now), '2026-12-09');
    expect(IstTime.tomorrowId(now), '2026-12-10');
    expect(IstTime.parseDay('2026-12-09'), DateTime.utc(2026, 12, 9));
  });
}
