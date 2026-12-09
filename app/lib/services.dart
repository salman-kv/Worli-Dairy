import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'repositories/admin_repository.dart';
import 'repositories/auth_repository.dart';
import 'repositories/catalog_repository.dart';
import 'repositories/customer_repository.dart';
import 'repositories/db.dart';
import 'repositories/geo_service.dart';
import 'repositories/payment_gateway.dart';
import 'repositories/rider_repository.dart';
import 'repositories/route_repository.dart';

/// Creates every repository once. Screens get them with
/// `context.read<CustomerRepository>()` (see main.dart).
class AppServices {
  final AuthRepository auth;
  final CatalogRepository catalog;
  final CustomerRepository customer;
  final RouteRepository routes;
  final RiderRepository rider;
  final AdminRepository admin;
  final GeoService geo;

  AppServices._(this.auth, this.catalog, this.customer, this.routes, this.rider, this.admin, this.geo);

  factory AppServices.create({PaymentGateway? gateway}) {
    final db = Db(FirebaseFirestore.instance);
    return AppServices._(
      AuthRepository(FirebaseAuth.instance, db),
      CatalogRepository(db),
      CustomerRepository(db, gateway ?? MockRazorpayGateway()),
      RouteRepository(db),
      RiderRepository(db),
      AdminRepository(db),
      GeoService(),
    );
  }
}
