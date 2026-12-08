import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/ist_time.dart';
import '../../../core/order_rules.dart';
import '../../../models/delivery.dart';
import '../../../models/product.dart';
import '../../../models/profile.dart';
import '../../../models/subscription.dart';
import '../../../repositories/admin_repository.dart';
import '../../../repositories/catalog_repository.dart';
import '../../../repositories/route_repository.dart';
import 'balance_check.dart';

/// Today's counts for one rider's route.
class RouteStatus extends Equatable {
  final String name;
  final int delivered;
  final int pending;
  final int notDelivered;

  const RouteStatus(this.name, this.delivered, this.pending, this.notDelivered);

  int get total => delivered + pending + notDelivered;

  @override
  List<Object?> get props => [name, delivered, pending, notDelivered];
}

/// Everything the dashboard shows.
class HomeState extends Equatable {
  final bool loading;
  final String? error;
  final int delivered; // stops delivered today
  final int total; // stops planned today
  final List<RouteStatus> routes;
  final int tomorrowTotal; // rupees
  final int tomorrowStops;
  final int lowBalanceCustomers;

  const HomeState({
    this.loading = true,
    this.error,
    this.delivered = 0,
    this.total = 0,
    this.routes = const [],
    this.tomorrowTotal = 0,
    this.tomorrowStops = 0,
    this.lowBalanceCustomers = 0,
  });

  int get percent => total == 0 ? 0 : (delivered * 100 / total).round();

  @override
  List<Object?> get props =>
      [loading, error, delivered, total, routes, tomorrowTotal, tomorrowStops, lowBalanceCustomers];
}

/// Controller for the dashboard. Listens to live data and recounts whenever
/// anything changes. A timer recounts every 30 seconds so stops nobody
/// marked turn into "not delivered" right after the lockout.
class HomeCubit extends Cubit<HomeState> {
  final _listeners = <StreamSubscription<dynamic>>[];
  final _dayListeners = <StreamSubscription<dynamic>>[];
  final RouteRepository _routes;
  Timer? _timer;

  String _today = '';
  bool _gotToday = false;
  List<Stop> _todayStops = [];
  List<Stop> _tomorrowStops = [];
  List<Profile> _customers = [];
  List<Profile> _riders = [];
  List<Subscription> _plans = [];
  List<Product> _products = [];
  DairySettings _settings = const DairySettings();

  HomeCubit({
    required RouteRepository routes,
    required CatalogRepository catalog,
    required AdminRepository admin,
  })  : _routes = routes,
        super(const HomeState()) {
    _listen(routes.watchCustomers(), (List<Profile> v) => _customers = v);
    _listen(routes.watchRiders(), (List<Profile> v) => _riders = v);
    _listen(admin.watchSubscriptions(), (List<Subscription> v) => _plans = v);
    _listen(catalog.watchProducts(), (List<Product> v) => _products = v);
    _listen(catalog.watchSettings(), (DairySettings v) => _settings = v);
    _listenDays();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (IstTime.todayId(DateTime.now()) != _today) _listenDays();
      _recount();
    });
  }

  void _listen<T>(Stream<T> stream, void Function(T) onData) {
    _listeners.add(stream.listen((v) {
      onData(v);
      _recount();
    }, onError: _fail));
  }

  /// (Re)subscribes to today's and tomorrow's stops. Runs again if the day changes.
  void _listenDays() {
    for (final l in _dayListeners) {
      l.cancel();
    }
    _dayListeners.clear();
    final now = DateTime.now();
    _today = IstTime.todayId(now);
    _gotToday = false;
    _dayListeners.add(_routes.watchStops(_today).listen((v) {
      _todayStops = v;
      _gotToday = true;
      _recount();
    }, onError: _fail));
    _dayListeners.add(_routes.watchStops(IstTime.tomorrowId(now)).listen((v) {
      _tomorrowStops = v;
      _recount();
    }, onError: _fail));
  }

  void _fail(Object e) {
    if (!isClosed) emit(const HomeState(loading: false, error: 'Could not load the dashboard. Check your connection.'));
  }

  void _recount() {
    if (isClosed || !_gotToday) return;
    final now = DateTime.now();
    final riderOf = {for (final c in _customers) c.phone: c.riderId};
    final riderPhones = {for (final r in _riders) r.phone};

    // counts[riderPhone] = [delivered, pending, notDelivered]; '' = no rider
    final counts = <String, List<int>>{};
    var delivered = 0;
    for (final stop in _todayStops) {
      var rider = riderOf[stop.customerId] ?? '';
      if (!riderPhones.contains(rider)) rider = '';
      final c = counts.putIfAbsent(rider, () => [0, 0, 0]);
      switch (effectiveStatus(stop.record, _today, now, _settings)) {
        case DeliveryStatus.delivered:
          c[0]++;
          delivered++;
        case DeliveryStatus.pending:
          c[1]++;
        case DeliveryStatus.notDelivered:
          c[2]++;
      }
    }

    final sortedRiders = [..._riders]..sort((a, b) => a.name.compareTo(b.name));
    final routes = <RouteStatus>[
      for (final r in sortedRiders)
        RouteStatus(r.name, counts[r.phone]?[0] ?? 0, counts[r.phone]?[1] ?? 0, counts[r.phone]?[2] ?? 0),
      if (counts.containsKey('')) RouteStatus('No rider assigned', counts['']![0], counts['']![1], counts['']![2]),
    ];

    final products = {for (final p in _products) p.id: p};
    final low = _customers.where((c) => isLowBalance(c, _plans, products)).length;

    emit(HomeState(
      loading: false,
      delivered: delivered,
      total: _todayStops.length,
      routes: routes,
      tomorrowTotal: _tomorrowStops.fold(0, (sum, s) => sum + s.total),
      tomorrowStops: _tomorrowStops.length,
      lowBalanceCustomers: low,
    ));
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    for (final l in [..._listeners, ..._dayListeners]) {
      l.cancel();
    }
    return super.close();
  }
}
