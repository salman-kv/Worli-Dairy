import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../models/profile.dart';
import '../../../repositories/admin_repository.dart';
import '../../../repositories/route_repository.dart';

class RidersState extends Equatable {
  final bool loading;
  final String? error;
  final List<Profile> riders;
  final List<Profile> customers;

  const RidersState({this.loading = true, this.error, this.riders = const [], this.customers = const []});

  /// Customers on this rider's route, in route order.
  List<Profile> routeOf(String riderPhone) =>
      customers.where((c) => c.riderId == riderPhone).toList()..sort((a, b) => a.routeSeq.compareTo(b.routeSeq));

  /// Customers with no rider (or a rider that no longer exists).
  List<Profile> get unassigned {
    final phones = {for (final r in riders) r.phone};
    return customers.where((c) => !phones.contains(c.riderId)).toList()..sort((a, b) => a.name.compareTo(b.name));
  }

  @override
  List<Object?> get props => [loading, error, riders, customers];
}

/// Controller for riders: add a rider and assign customers to routes.
class RidersCubit extends Cubit<RidersState> {
  final AdminRepository _admin;
  final _listeners = <StreamSubscription<dynamic>>[];
  List<Profile> _riders = [];
  List<Profile> _customers = [];
  int _loaded = 0;

  RidersCubit({required RouteRepository routes, required AdminRepository admin})
      : _admin = admin,
        super(const RidersState()) {
    _listen(routes.watchRiders(), (List<Profile> v) => _riders = [...v]..sort((a, b) => a.name.compareTo(b.name)));
    _listen(routes.watchCustomers(), (List<Profile> v) => _customers = v);
  }

  void _listen<T>(Stream<T> stream, void Function(T) onData) {
    var first = true;
    _listeners.add(stream.listen((v) {
      onData(v);
      if (first) _loaded++;
      first = false;
      if (_loaded == 2 && !isClosed) emit(RidersState(loading: false, riders: _riders, customers: _customers));
    }, onError: (Object e) {
      if (!isClosed) emit(const RidersState(loading: false, error: 'Could not load riders. Check your connection.'));
    }));
  }

  Future<void> addRider(String name, String phone) async {
    if (await _admin.userExists(phone)) {
      throw ArgumentError('Phone number $phone already has an account.');
    }
    await _admin.addRider(name, phone);
  }

  /// Puts the customer at the end of the rider's route.
  Future<void> assign(Profile customer, String riderPhone) {
    final route = state.routeOf(riderPhone).where((c) => c.phone != customer.phone);
    final last = route.fold<int>(0, (m, c) => c.routeSeq > m ? c.routeSeq : m);
    return _admin.assignToRider(customer.phone, riderPhone, last + 1);
  }

  @override
  Future<void> close() {
    for (final l in _listeners) {
      l.cancel();
    }
    return super.close();
  }
}
