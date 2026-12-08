import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/money.dart';

/// One place that knows the Firestore collection names.
class Db {
  final FirebaseFirestore fs;
  Db(this.fs);

  CollectionReference<Map<String, dynamic>> get users => fs.collection('users');
  CollectionReference<Map<String, dynamic>> get products => fs.collection('products');
  CollectionReference<Map<String, dynamic>> get subscriptions => fs.collection('subscriptions');
  CollectionReference<Map<String, dynamic>> get addOns => fs.collection('addons');
  CollectionReference<Map<String, dynamic>> get deliveries => fs.collection('deliveries');
  CollectionReference<Map<String, dynamic>> get ledger => fs.collection('ledger');
  CollectionReference<Map<String, dynamic>> get offers => fs.collection('offers');
  CollectionReference<Map<String, dynamic>> get offerUsage => fs.collection('offerUsage');
  CollectionReference<Map<String, dynamic>> get complaints => fs.collection('complaints');
  CollectionReference<Map<String, dynamic>> get riderStatus => fs.collection('riderStatus');
  DocumentReference<Map<String, dynamic>> get settings => fs.collection('config').doc('settings');

  /// Writes a wallet line and moves the balance in the same batch.
  /// The ledger id is chosen by the caller and must be stable, so repeating
  /// the same action is rejected instead of paying or charging twice.
  void walletLine(WriteBatch batch, LedgerEntry e) {
    batch.set(ledger.doc(e.id), e.toMap());
    batch.update(users.doc(e.customerId), {'balance': FieldValue.increment(e.amount)});
  }

  /// Counts one use of an offer and adds the saving.
  void offerUsed(WriteBatch batch, String offerId, String customerId, {int uses = 0, int discount = 0}) {
    batch.set(
      offerUsage.doc('${offerId}_$customerId'),
      {
        'offerId': offerId,
        'customerId': customerId,
        'count': FieldValue.increment(uses),
        'totalDiscount': FieldValue.increment(discount),
      },
      SetOptions(merge: true),
    );
  }
}
