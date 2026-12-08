import '../core/order_rules.dart';
import '../models/money.dart';
import '../models/product.dart';
import 'db.dart';

/// Products, offers and settings: the things every role reads and the admin edits.
class CatalogRepository {
  final Db db;
  CatalogRepository(this.db);

  Stream<List<Product>> watchProducts() => db.products
      .snapshots()
      .map((s) => [for (final d in s.docs) Product.fromMap(d.id, d.data())]..sort((a, b) => a.name.compareTo(b.name)));

  /// Add (id null) or edit a product.
  Future<void> saveProduct(Product p) => db.products.doc(p.id.isEmpty ? null : p.id).set(p.toMap());

  Future<void> setProductActive(Product p, bool active) => db.products.doc(p.id).update({'active': active});

  Stream<List<Offer>> watchOffers() =>
      db.offers.snapshots().map((s) => [for (final d in s.docs) Offer.fromMap(d.id, d.data())]);

  Future<void> saveOffer(Offer o) => db.offers.doc(o.id.isEmpty ? null : o.id).set(o.toMap());

  Future<void> setOfferActive(Offer o, bool active) => db.offers.doc(o.id).update({'active': active});

  Stream<DairySettings> watchSettings() => db.settings
      .snapshots()
      .map((s) => s.exists ? DairySettings.fromMap(s.data()!) : const DairySettings());

  Future<void> saveSettings(DairySettings s) => db.settings.set(s.toMap());
}
