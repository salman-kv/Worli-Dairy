import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../models/product.dart';
import '../../../models/profile.dart';
import '../../../models/subscription.dart';
import '../../../repositories/admin_repository.dart';
import '../../../repositories/catalog_repository.dart';
import '../../../repositories/route_repository.dart';
import 'balance_check.dart';

const _dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// "1 x Cow Milk 500 ml, every day; 2 x Curd 400 g, alternate days"
String describePlan(List<Subscription> plans, Map<String, Product> products) {
  final active = plans.where((s) => s.active).toList();
  if (active.isEmpty) return 'No subscription';
  return active.map((s) {
    final name = products[s.productId]?.title ?? 'Unknown product';
    final when = switch (s.frequency) {
      Frequency.daily => 'every day',
      Frequency.alternate => 'alternate days',
      Frequency.weekdays => ([...s.weekdays]..sort()).map((d) => _dayNames[d - 1]).join(' '),
    };
    return '${s.qty} x $name, $when';
  }).join('; ');
}

/// One line of the customer list.
class CustomerRow extends Equatable {
  final Profile profile;
  final String riderName;
  final String plan;
  final bool low; // negative or under 2 days of milk

  const CustomerRow(this.profile, this.riderName, this.plan, this.low);

  @override
  List<Object?> get props => [profile.phone, profile.name, profile.balance, profile.riderId, riderName, plan, low];
}

class CustomersState extends Equatable {
  final bool loading;
  final String? error;
  final String query;
  final List<CustomerRow> rows;

  const CustomersState({this.loading = true, this.error, this.query = '', this.rows = const []});

  /// Rows that match the search box (name or phone).
  List<CustomerRow> get visible {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return rows;
    return rows.where((r) => r.profile.name.toLowerCase().contains(q) || r.profile.phone.contains(q)).toList();
  }

  @override
  List<Object?> get props => [loading, error, query, rows];
}

/// Controller for the customer list and search.
class CustomersCubit extends Cubit<CustomersState> {
  final _listeners = <StreamSubscription<dynamic>>[];
  bool _gotCustomers = false;
  List<Profile> _customers = [];
  List<Profile> _riders = [];
  List<Subscription> _plans = [];
  List<Product> _products = [];
  String _query = '';

  CustomersCubit({
    required RouteRepository routes,
    required CatalogRepository catalog,
    required AdminRepository admin,
  }) : super(const CustomersState()) {
    _listen(routes.watchCustomers(), (List<Profile> v) {
      _customers = v;
      _gotCustomers = true;
    });
    _listen(routes.watchRiders(), (List<Profile> v) => _riders = v);
    _listen(admin.watchSubscriptions(), (List<Subscription> v) => _plans = v);
    _listen(catalog.watchProducts(), (List<Product> v) => _products = v);
  }

  void _listen<T>(Stream<T> stream, void Function(T) onData) {
    _listeners.add(stream.listen((v) {
      onData(v);
      _rebuild();
    }, onError: (Object e) {
      emit(const CustomersState(loading: false, error: 'Could not load customers. Check your connection.'));
    }));
  }

  void search(String text) {
    _query = text;
    _rebuild();
  }

  void _rebuild() {
    if (isClosed || !_gotCustomers) return;
    final products = {for (final p in _products) p.id: p};
    final riderNames = {for (final r in _riders) r.phone: r.name};
    final sorted = [..._customers]..sort((a, b) => a.name.compareTo(b.name));
    emit(CustomersState(
      loading: false,
      query: _query,
      rows: [
        for (final c in sorted)
          CustomerRow(
            c,
            riderNames[c.riderId] ?? 'No rider',
            describePlan(_plans.where((s) => s.customerId == c.phone).toList(), products),
            isLowBalance(c, _plans, products),
          ),
      ],
    ));
  }

  @override
  Future<void> close() {
    for (final l in _listeners) {
      l.cancel();
    }
    return super.close();
  }
}
