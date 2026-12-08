import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/ist_time.dart';
import '../core/offer_rules.dart';
import '../core/order_rules.dart';
import '../core/streak_rules.dart';
import '../models/delivery.dart';
import '../models/money.dart';
import '../models/product.dart';
import '../models/profile.dart';
import '../models/subscription.dart';
import 'db.dart';
import 'payment_gateway.dart';

/// Thrown when the customer asks for something the cutoff does not allow.
class CutoffException implements Exception {
  final String message;
  CutoffException(this.message);
  @override
  String toString() => message;
}

/// Everything a consumer can see and do.
class CustomerRepository {
  final Db db;
  final PaymentGateway gateway;
  CustomerRepository(this.db, this.gateway);

  // ---- reading ----

  Stream<List<Subscription>> watchSubscriptions(String phone) => db.subscriptions
      .where('customerId', isEqualTo: phone)
      .snapshots()
      .map((s) => [for (final d in s.docs) Subscription.fromMap(d.id, d.data())]);

  Stream<List<AddOn>> watchAddOns(String phone) => db.addOns
      .where('customerId', isEqualTo: phone)
      .snapshots()
      .map((s) => [for (final d in s.docs) AddOn.fromMap(d.id, d.data())]);

  /// Newest first.
  Stream<List<LedgerEntry>> watchLedger(String phone) => db.ledger
      .where('customerId', isEqualTo: phone)
      .snapshots()
      .map((s) => [for (final d in s.docs) LedgerEntry.fromMap(d.id, d.data())]..sort((a, b) => b.at.compareTo(a.at)));

  /// Newest day first. Used for the calendar and the streak.
  Stream<List<Delivery>> watchDeliveries(String phone) => db.deliveries
      .where('customerId', isEqualTo: phone)
      .snapshots()
      .map((s) => [for (final d in s.docs) Delivery.fromMap(d.id, d.data())]..sort((a, b) => b.day.compareTo(a.day)));

  Stream<Map<String, int>> watchOfferUsage(String phone) => db.offerUsage
      .where('customerId', isEqualTo: phone)
      .snapshots()
      .map((s) => {for (final d in s.docs) d.data()['offerId'] as String: (d.data()['count'] ?? 0) as int});

  Stream<List<Complaint>> watchComplaints(String phone) => db.complaints
      .where('customerId', isEqualTo: phone)
      .snapshots()
      .map((s) => [for (final d in s.docs) Complaint.fromMap(d.id, d.data())]..sort((a, b) => b.day.compareTo(a.day)));

  // ---- subscription ----

  /// Starts a subscription. If [trialOffer] is given the customer joins it
  /// and the saving is counted as one use of the offer.
  Future<void> createSubscription({
    required Profile customer,
    required Product product,
    required int qty,
    required Frequency frequency,
    required List<int> weekdays,
    required String startDay,
    int everyDays = 2,
    int planDays = 0,
    int planDiscountPct = 0,
    String? endDay,
    Offer? trialOffer,
  }) async {
    final batch = db.fs.batch();
    final ref = db.subscriptions.doc();
    batch.set(
      ref,
      Subscription(
        id: ref.id,
        customerId: customer.phone,
        productId: product.id,
        qty: qty,
        frequency: frequency,
        weekdays: weekdays,
        startDay: startDay,
        everyDays: everyDays,
        planDays: planDays,
        planDiscountPct: planDiscountPct,
        endDay: endDay,
      ).toMap(),
    );
    if (trialOffer != null) {
      final from = IstTime.parseDay(startDay);
      batch.update(db.users.doc(customer.phone), {
        'trialOfferId': trialOffer.id,
        'trialDayPrice': trialOffer.trialDayPrice,
        'trialFrom': startDay,
        'trialTo': IstTime.dayId(IstTime.addDays(from, trialOffer.trialDays - 1)),
      });
      db.offerUsed(batch, trialOffer.id, customer.phone, uses: 1);
    }
    await batch.commit();
  }

  /// Skip one delivery day. Refused when that day is already locked.
  Future<void> skipDay(Subscription s, String day, DateTime now, DairySettings settings) async {
    _mustBeEditable(day, now, settings, 'skip');
    await db.subscriptions.doc(s.id).update({'skippedDays': FieldValue.arrayUnion([day])});
  }

  Future<void> unskipDay(Subscription s, String day, DateTime now, DairySettings settings) async {
    _mustBeEditable(day, now, settings, 'change');
    await db.subscriptions.doc(s.id).update({'skippedDays': FieldValue.arrayRemove([day])});
  }

  /// Vacation: no deliveries from [from] to [to]. The start is moved forward
  /// to the first day that is still editable.
  Future<void> pause(Subscription s, String from, String to, DateTime now, DairySettings settings) async {
    final first = IstTime.dayId(OrderRules.firstEditableDay(now, settings));
    final start = from.compareTo(first) < 0 ? first : from;
    if (to.compareTo(start) < 0) throw CutoffException('End date must be after $start');
    await db.subscriptions.doc(s.id).update({'pauseFrom': start, 'pauseTo': to});
  }

  Future<void> resume(Subscription s) =>
      db.subscriptions.doc(s.id).update({'pauseFrom': null, 'pauseTo': null});

  /// Ends a vacation early. Days that are already locked stay paused;
  /// deliveries start again on the first day still editable.
  Future<void> resumeEarly(Subscription s, DateTime now, DairySettings settings) {
    final first = IstTime.dayId(OrderRules.firstEditableDay(now, settings));
    final from = s.pauseFrom;
    if (from == null || from.compareTo(first) >= 0) return resume(s);
    final lastPausedDay = IstTime.dayId(IstTime.addDays(IstTime.parseDay(first), -1));
    return db.subscriptions.doc(s.id).update({'pauseTo': lastPausedDay});
  }

  /// Takes back a quantity change that has not started yet.
  Future<void> undoQtyChange(Subscription s, DateTime now, DairySettings settings) async {
    final from = s.newQtyFrom;
    if (from != null) _mustBeEditable(from, now, settings, 'undo this change');
    await db.subscriptions.doc(s.id).update({'newQty': null, 'newQtyFrom': null});
  }

  /// New quantity starts on the first day still editable.
  Future<void> changeQty(Subscription s, int qty, DateTime now, DairySettings settings) {
    final from = IstTime.dayId(OrderRules.firstEditableDay(now, settings));
    return db.subscriptions.doc(s.id).update({'newQty': qty, 'newQtyFrom': from});
  }

  /// Cancels from the first day still editable. Deliveries already locked
  /// (tomorrow after the cutoff) are still made, so the dairy's plan holds.
  /// A plan that ends sooner than that is left as it is.
  Future<void> cancel(Subscription s, DateTime now, DairySettings settings) {
    final first = OrderRules.firstEditableDay(now, settings);
    final lastDay = IstTime.dayId(IstTime.addDays(first, -1));
    if (s.endDay != null && s.endDay!.compareTo(lastDay) <= 0) return Future.value();
    return db.subscriptions.doc(s.id).update({'endDay': lastDay});
  }

  /// One extra item for the first day still editable (tomorrow before the cutoff).
  Future<void> addOn(Profile customer, Product p, int qty, DateTime now, DairySettings settings) {
    final day = IstTime.dayId(OrderRules.firstEditableDay(now, settings));
    return db.addOns.add(AddOn(id: '', customerId: customer.phone, productId: p.id, qty: qty, day: day).toMap());
  }

  Future<void> removeAddOn(AddOn a, DateTime now, DairySettings settings) async {
    _mustBeEditable(a.day, now, settings, 'remove');
    await db.addOns.doc(a.id).delete();
  }

  void _mustBeEditable(String day, DateTime now, DairySettings s, String verb) {
    if (!OrderRules.canEditDay(now, IstTime.parseDay(day), s)) {
      final first = IstTime.dayId(OrderRules.firstEditableDay(now, s));
      throw CutoffException('Orders for $day are locked. You can $verb from $first.');
    }
  }

  // ---- wallet ----

  /// Recharge after a successful payment. Pass the best [offer] the app
  /// showed; its bonus is credited as a separate line on the statement.
  Future<PaymentResult> recharge({
    required Profile customer,
    required int amount,
    required String method,
    Offer? offer,
  }) async {
    final result = await gateway.pay(amount: amount, method: method, customerId: customer.phone);
    if (!result.success) return result;

    final batch = db.fs.batch();
    db.walletLine(
      batch,
      LedgerEntry(
        id: 'recharge_${result.paymentId}',
        customerId: customer.phone,
        type: LedgerType.recharge,
        amount: amount,
        note: 'Wallet recharge (${result.method})',
        at: DateTime.now(),
      ),
    );
    final bonus = offer == null ? 0 : OfferRules.rechargeBonus(offer, amount);
    if (offer != null && bonus > 0) {
      db.walletLine(
        batch,
        LedgerEntry(
          id: 'bonus_${result.paymentId}',
          customerId: customer.phone,
          type: LedgerType.offer,
          amount: bonus,
          note: 'Offer: ${offer.name}',
          at: DateTime.now(),
        ),
      );
      db.offerUsed(batch, offer.id, customer.phone, uses: 1, discount: bonus);
    }
    await batch.commit();
    return result;
  }

  /// Pays a streak milestone reward into the wallet, once.
  Future<void> claimReward(String phone, int milestone) {
    final batch = db.fs.batch();
    db.walletLine(
      batch,
      LedgerEntry(
        id: StreakRules.rewardId(phone, milestone),
        customerId: phone,
        type: LedgerType.reward,
        amount: StreakRules.milestones[milestone]!,
        note: '$milestone-day streak reward',
        at: DateTime.now(),
      ),
    );
    return batch.commit();
  }

  // ---- complaints ----

  Future<void> raiseComplaint(Complaint c) => db.complaints.add(c.toMap());
}
