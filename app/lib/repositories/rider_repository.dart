import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/wallet_rules.dart';
import '../models/delivery.dart';
import '../models/money.dart';
import 'db.dart';

/// What a rider can do. Every write is a batch with stable ids, so it works
/// offline (Firestore queues it) and replaying it can never charge twice.
class RiderRepository {
  final Db db;
  RiderRepository(this.db);

  /// Tells the server this rider is online. Used to check late offline syncs.
  ///
  /// It is a transaction on purpose: transactions need the server, so this
  /// FAILS when offline instead of being queued. A queued heartbeat would get
  /// the time it finally syncs, which would wrongly look like "last seen
  /// after the offline deliveries". Callers should ignore the error.
  Future<void> heartbeat(String riderPhone) {
    final ref = db.riderStatus.doc(riderPhone);
    return db.fs.runTransaction((tx) async {
      await tx.get(ref);
      tx.set(ref, {'lastSeen': FieldValue.serverTimestamp()});
    });
  }

  /// Delivered: saves the proof, charges the wallet and counts bottles.
  Future<void> markDelivered(
    Stop stop,
    String riderPhone, {
    required DateTime clientAt,
    double? lat,
    double? lng,
    String? photo,
    int bottlesCollected = 0,
  }) {
    final bill = WalletRules.billFor(stop.lines);
    final discount = stop.trialOfferId.isEmpty || bill <= stop.trialDayPrice ? 0 : bill - stop.trialDayPrice;
    final id = Delivery.makeId(stop.day, stop.customerId);
    final glassUnits = stop.lines.where((l) => l.category == 'milk').fold(0, (sum, l) => sum + l.qty);

    final delivery = Delivery(
      id: id,
      day: stop.day,
      customerId: stop.customerId,
      riderId: riderPhone,
      status: DeliveryStatus.delivered,
      lines: stop.lines,
      amount: bill,
      discount: discount,
      paymentFailed: WalletRules.paymentFails(stop.balance, bill, discount),
      bottlesCollected: bottlesCollected,
      lat: lat,
      lng: lng,
      photo: photo,
      clientAt: clientAt,
    );

    final batch = db.fs.batch();
    batch.set(db.deliveries.doc(id), delivery.toMap());
    db.walletLine(
      batch,
      LedgerEntry(
        id: WalletRules.chargeId(id),
        customerId: stop.customerId,
        type: LedgerType.delivery,
        amount: -bill,
        note: 'Delivery ${stop.day}',
        at: clientAt,
      ),
    );
    if (discount > 0) {
      db.walletLine(
        batch,
        LedgerEntry(
          id: WalletRules.discountId(id),
          customerId: stop.customerId,
          type: LedgerType.offer,
          amount: discount,
          note: 'Offer saving ${stop.day}',
          at: clientAt,
        ),
      );
      db.offerUsed(batch, stop.trialOfferId, stop.customerId, discount: discount);
    }
    final bottleChange = glassUnits - bottlesCollected;
    if (bottleChange != 0) {
      batch.update(db.users.doc(stop.customerId), {'bottlesDue': FieldValue.increment(bottleChange)});
    }
    return batch.commit();
  }

  /// Not delivered: no charge, only a record and a reason.
  Future<void> markNotDelivered(Stop stop, String riderPhone, String reason, DateTime clientAt) {
    final id = Delivery.makeId(stop.day, stop.customerId);
    final delivery = Delivery(
      id: id,
      day: stop.day,
      customerId: stop.customerId,
      riderId: riderPhone,
      status: DeliveryStatus.notDelivered,
      reason: reason,
      lines: stop.lines,
      clientAt: clientAt,
    );
    return db.deliveries.doc(id).set(delivery.toMap());
  }

  /// Moves a stop up or down by swapping route positions with its neighbour.
  Future<void> swapStops(Stop a, Stop b) {
    final batch = db.fs.batch();
    batch.update(db.users.doc(a.customerId), {'routeSeq': b.routeSeq});
    batch.update(db.users.doc(b.customerId), {'routeSeq': a.routeSeq});
    return batch.commit();
  }
}
