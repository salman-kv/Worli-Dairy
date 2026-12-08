import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rxdart/rxdart.dart';

import '../core/stop_builder.dart';
import '../models/delivery.dart';
import '../models/product.dart';
import '../models/profile.dart';
import '../models/subscription.dart';
import 'db.dart';

/// Builds live stop lists. The rider uses it for one route, the admin for all
/// routes. Because both read the same subscriptions, a customer skipping
/// tomorrow changes both at once.
class RouteRepository {
  final Db db;
  RouteRepository(this.db);

  Stream<List<Profile>> watchCustomers({String? riderPhone}) {
    Query<Map<String, dynamic>> q = db.users.where('role', isEqualTo: Role.consumer.name);
    if (riderPhone != null) q = q.where('riderId', isEqualTo: riderPhone);
    return q.snapshots().map((s) => [for (final d in s.docs) Profile.fromMap(d.id, d.data())]);
  }

  Stream<List<Profile>> watchRiders() => db.users
      .where('role', isEqualTo: Role.rider.name)
      .snapshots()
      .map((s) => [for (final d in s.docs) Profile.fromMap(d.id, d.data())]);

  Stream<List<Delivery>> watchDeliveries(String day) => db.deliveries
      .where('day', isEqualTo: day)
      .snapshots()
      .map((s) => [for (final d in s.docs) Delivery.fromMap(d.id, d.data())]);

  /// Ids of deliveries on [day] that are saved on this phone but not yet
  /// confirmed by the server (offline writes waiting to sync).
  Stream<Set<String>> watchUnsyncedDeliveryIds(String day) => db.deliveries
      .where('day', isEqualTo: day)
      .snapshots(includeMetadataChanges: true)
      .map((s) => {for (final d in s.docs) if (d.metadata.hasPendingWrites) d.id});

  /// Stops for [day]. Leave [riderPhone] empty to get every route.
  Stream<List<Stop>> watchStops(String day, {String? riderPhone}) {
    return Rx.combineLatest5<List<Profile>, List<Subscription>, List<AddOn>, List<Delivery>, List<Product>, List<Stop>>(
      watchCustomers(riderPhone: riderPhone),
      db.subscriptions.snapshots().map((s) => [for (final d in s.docs) Subscription.fromMap(d.id, d.data())]),
      db.addOns.where('day', isEqualTo: day).snapshots().map((s) => [for (final d in s.docs) AddOn.fromMap(d.id, d.data())]),
      watchDeliveries(day),
      db.products.snapshots().map((s) => [for (final d in s.docs) Product.fromMap(d.id, d.data())]),
      (customers, subs, addOns, deliveries, products) => StopBuilder.build(
        day: day,
        customers: customers,
        subs: subs,
        addOns: addOns,
        deliveries: deliveries,
        products: {for (final p in products) p.id: p},
      ),
    );
  }
}
