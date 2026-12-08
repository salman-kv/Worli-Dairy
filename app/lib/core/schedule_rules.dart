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
        return d.difference(IstTime.parseDay(s.startDay)).inDays % 2 == 0;
      case Frequency.weekdays:
        return s.weekdays.contains(d.weekday);
    }
  }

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
    final qtyByProduct = <String, int>{};
    for (final s in subs) {
      final q = qtyOn(s, day);
      if (q > 0) qtyByProduct[s.productId] = (qtyByProduct[s.productId] ?? 0) + q;
    }
    for (final a in addOns.where((a) => a.day == day)) {
      qtyByProduct[a.productId] = (qtyByProduct[a.productId] ?? 0) + a.qty;
    }
    final lines = <OrderLine>[];
    qtyByProduct.forEach((productId, qty) {
      final p = products[productId];
      if (p != null) {
        lines.add(OrderLine(productId: productId, name: p.title, qty: qty, price: p.price, category: p.category));
      }
    });
    return lines;
  }

  /// Average rupees per day a customer's subscriptions cost.
  /// Used for the "low balance" warning.
  static double costPerDay(List<Subscription> subs, Map<String, Product> products) {
    double total = 0;
    for (final s in subs.where((s) => s.active)) {
      final price = products[s.productId]?.price ?? 0;
      final share = switch (s.frequency) {
        Frequency.daily => 1.0,
        Frequency.alternate => 0.5,
        Frequency.weekdays => s.weekdays.length / 7,
      };
      total += price * s.qty * share;
    }
    return total;
  }
}
