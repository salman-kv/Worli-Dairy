import '../models/money.dart';

/// Offer maths. The app shows the saving before payment using these same
/// functions. (On the free Firebase plan there is no server to run them on,
/// so Firestore rules re-check the amounts where they can.)
class OfferRules {
  /// Is the offer switched on and inside its dates?
  static bool isLive(Offer o, String today) =>
      o.active && today.compareTo(o.startDay) >= 0 && today.compareTo(o.endDay) <= 0;

  /// Can this customer still use the offer?
  static bool canUse(Offer o, {required String today, required int timesUsed, required bool isNewCustomer}) {
    if (!isLive(o, today)) return false;
    if (timesUsed >= o.perCustomerLimit) return false;
    if (o.newCustomersOnly && !isNewCustomer) return false;
    return true;
  }

  /// Bonus credit for a recharge of [amount] under a recharge offer.
  static int rechargeBonus(Offer o, int amount) {
    if (o.type != OfferType.rechargeBonus) return 0;
    return amount >= o.minRecharge ? o.bonus : 0;
  }

  /// The best recharge offer this customer can use for [amount].
  static Offer? bestRechargeOffer(
    List<Offer> offers,
    int amount, {
    required String today,
    required bool isNewCustomer,
    required Map<String, int> usedCounts,
  }) {
    Offer? best;
    for (final o in offers.where((o) => o.type == OfferType.rechargeBonus)) {
      final ok = canUse(o, today: today, timesUsed: usedCounts[o.id] ?? 0, isNewCustomer: isNewCustomer);
      if (ok && rechargeBonus(o, amount) > 0) {
        if (best == null || rechargeBonus(o, amount) > rechargeBonus(best, amount)) best = o;
      }
    }
    return best;
  }

  /// Saving on one delivery under a trial-price offer: the bill is capped at
  /// the trial price per day.
  static int trialDiscount(Offer o, int bill) {
    if (o.type != OfferType.trialPrice) return 0;
    final saving = bill - o.trialDayPrice;
    return saving > 0 ? saving : 0;
  }

  /// Total saving over the whole trial, for showing before the customer
  /// subscribes. [dailyBill] is the bill for one normal delivery day.
  static int trialTotalSaving(Offer o, int dailyBill) => trialDiscount(o, dailyBill) * o.trialDays;
}
