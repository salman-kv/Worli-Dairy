import '../models/delivery.dart';
import '../models/product.dart';
import '../models/subscription.dart';
import 'ist_time.dart';

/// Works out what is delivered on a day. This is the single source of truth:
/// the customer's calendar, the rider's route and the admin's demand sheet
/// all call these functions on the same Firestore data, so a skip shows up
/// everywhere at once.
class ScheduleRules {
  /// Does this subscription deliver on [day]? (ignores skips and pauses)
  static bool isScheduled(Subscription s, String day) {
    if (!s.active || day.compareTo(s.startDay) < 0 || s.endedBefore(day)) return false;
    final d = IstTime.parseDay(day);
    switch (s.frequency) {
      case Frequency.daily:
        return true;
      case Frequency.alternate:
      case Frequency.interval:
        return d.difference(IstTime.parseDay(s.startDay)).inDays % daysBetween(s) == 0;
      case Frequency.weekdays:
        return s.weekdays.contains(d.weekday);
    }
  }

  /// Days between two deliveries of an "every N days" subscription.
  static int daysBetween(Subscription s) => s.frequency == Frequency.alternate ? 2 : s.everyDays;

  /// The price of one unit after a plan discount, in whole rupees: 60 at 10% -> 54.
  static int unitPrice(int price, int discountPct) => (price * (100 - discountPct) / 100).round();

  static bool isPaused(Subscription s, String day) {
    if (s.pauseFrom == null || s.pauseTo == null) return false;
    return day.compareTo(s.pauseFrom!) >= 0 && day.compareTo(s.pauseTo!) <= 0;
  }

  static bool isSkipped(Subscription s, String day) => s.skippedDays.contains(day);

  /// Quantity delivered on [day], or 0 if nothing is delivered.
  static int qtyOn(Subscription s, String day) {
    if (!isScheduled(s, day) || isPaused(s, day) || isSkipped(s, day)) return 0;
    if (s.newQty != null && s.newQtyFrom != null && day.compareTo(s.newQtyFrom!) >= 0) {
      return s.newQty!;
    }
    return s.qty;
  }

  /// Everything one customer gets on [day]: subscriptions plus add-ons.
  static List<OrderLine> linesFor({
    required List<Subscription> subs,
    required List<AddOn> addOns,
    required Map<String, Product> products,
    required String day,
  }) {
    // One line per product and unit price: a plan's discounted bottles and a
    // full-price add-on of the same product stay separate lines.
    final qtyByLine = <(String, int), int>{};
    void add(String productId, int price, int qty) {
      final key = (productId, price);
      qtyByLine[key] = (qtyByLine[key] ?? 0) + qty;
    }

    for (final s in subs) {
      final q = qtyOn(s, day);
      final p = products[s.productId];
      if (q > 0 && p != null) add(s.productId, unitPrice(p.price, s.planDiscountPct), q);
    }
    for (final a in addOns.where((a) => a.day == day)) {
      final p = products[a.productId];
      if (p != null) add(a.productId, p.price, a.qty);
    }
    return [
      for (final e in qtyByLine.entries)
        OrderLine(
          productId: e.key.$1,
          name: products[e.key.$1]!.title,
          qty: e.value,
          price: e.key.$2,
          category: products[e.key.$1]!.category,
        ),
    ];
  }

  /// Average rupees per day a customer's subscriptions cost.
  /// Used for the "low balance" warning.
  static double costPerDay(List<Subscription> subs, Map<String, Product> products) {
    double total = 0;
    for (final s in subs.where((s) => s.active)) {
      final price = unitPrice(products[s.productId]?.price ?? 0, s.planDiscountPct);
      final share = switch (s.frequency) {
        Frequency.daily => 1.0,
        Frequency.alternate || Frequency.interval => 1 / daysBetween(s),
        Frequency.weekdays => s.weekdays.length / 7,
      };
      total += price * s.qty * share;
    }
    return total;
  }
}
