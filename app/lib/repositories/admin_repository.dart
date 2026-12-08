import '../core/format.dart';
import '../models/delivery.dart';
import '../models/money.dart';
import '../models/profile.dart';
import '../models/subscription.dart';
import 'db.dart';

/// What the admin can do besides editing products, offers and settings
/// (those live in CatalogRepository).
class AdminRepository {
  final Db db;
  AdminRepository(this.db);

  Future<void> addRider(String name, String phone) => db.users.doc(phone).set(
        Profile(phone: phone, name: name, role: Role.rider).toMap(),
      );

  /// Puts a customer on a rider's route at the end of it.
  Future<void> assignToRider(String customerPhone, String riderPhone, int routeSeq) =>
      db.users.doc(customerPhone).update({'riderId': riderPhone, 'routeSeq': routeSeq});

  /// Manual wallet credit (positive) or debit (negative). A reason is required.
  Future<void> adjustWallet(String customerPhone, int amount, String reason) {
    if (reason.trim().isEmpty) throw ArgumentError('A reason is required');
    if (amount == 0) throw ArgumentError('Amount cannot be zero');
    final batch = db.fs.batch();
    db.walletLine(
      batch,
      LedgerEntry(
        id: 'adj_${DateTime.now().microsecondsSinceEpoch}',
        customerId: customerPhone,
        type: LedgerType.adjustment,
        amount: amount,
        note: 'Admin: ${reason.trim()}',
        at: DateTime.now(),
      ),
    );
    return batch.commit();
  }

  /// Deliveries from [fromDay] onwards, for the reports.
  Stream<List<Delivery>> watchDeliveriesSince(String fromDay) => db.deliveries
      .where('day', isGreaterThanOrEqualTo: fromDay)
      .snapshots()
      .map((s) => [for (final d in s.docs) Delivery.fromMap(d.id, d.data())]);

  Stream<List<OfferUsage>> watchOfferUsage() =>
      db.offerUsage.snapshots().map((s) => [for (final d in s.docs) OfferUsage.fromMap(d.data())]);

  Stream<List<Complaint>> watchComplaints() => db.complaints
      .snapshots()
      .map((s) => [for (final d in s.docs) Complaint.fromMap(d.id, d.data())]..sort((a, b) => b.day.compareTo(a.day)));

  /// Marks a complaint resolved, optionally refunding to the wallet.
  Future<void> resolveComplaint(Complaint c, {int refund = 0}) {
    final batch = db.fs.batch();
    batch.update(db.complaints.doc(c.id), {'resolved': true, 'refund': refund});
    if (refund > 0) {
      db.walletLine(
        batch,
        LedgerEntry(
          id: 'refund_${c.id}',
          customerId: c.customerId,
          type: LedgerType.refund,
          amount: refund,
          note: 'Refund for complaint, ${prettyDay(c.day)}',
          at: DateTime.now(),
        ),
      );
    }
    return batch.commit();
  }

  // ---- reading for the admin screens ----

  Stream<List<Subscription>> watchSubscriptions() =>
      db.subscriptions.snapshots().map((s) => [for (final d in s.docs) Subscription.fromMap(d.id, d.data())]);

  /// Newest first.
  Stream<List<LedgerEntry>> watchLedger(String customerPhone) => db.ledger
      .where('customerId', isEqualTo: customerPhone)
      .snapshots()
      .map((s) => [for (final d in s.docs) LedgerEntry.fromMap(d.id, d.data())]..sort((a, b) => b.at.compareTo(a.at)));

  Stream<Profile?> watchProfile(String phone) =>
      db.users.doc(phone).snapshots().map((d) => d.exists ? Profile.fromMap(d.id, d.data()!) : null);

  /// True if any account already uses this phone number.
  Future<bool> userExists(String phone) async => (await db.users.doc(phone).get()).exists;
}
