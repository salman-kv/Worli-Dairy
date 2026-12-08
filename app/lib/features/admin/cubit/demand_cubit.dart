import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/format.dart';
import '../../../core/ist_time.dart';
import '../../../core/order_rules.dart';
import '../../../core/stop_builder.dart';
import '../../../models/delivery.dart';
import '../../../models/profile.dart';
import '../../../repositories/catalog_repository.dart';
import '../../../repositories/route_repository.dart';

/// What one rider has to load into the bag for tomorrow.
class RiderPack extends Equatable {
  final String name;
  final int stops;
  final Map<String, int> totals; // product title -> quantity

  const RiderPack(this.name, this.stops, this.totals);

  @override
  List<Object?> get props => [name, stops, totals];
}

/// Tomorrow's procurement and packing sheet.
class DemandState extends Equatable {
  final bool loading;
  final String? error;
  final String day;
  final bool locked;
  final String cutoffLabel; // "8:00 PM"
  final int stopCount;
  final Map<String, int> totals;
  final List<RiderPack> packs;

  const DemandState({
    this.loading = true,
    this.error,
    this.day = '',
    this.locked = false,
    this.cutoffLabel = '',
    this.stopCount = 0,
    this.totals = const {},
    this.packs = const [],
  });

  /// The sheet as CSV text: totals first, then one row per rider and product.
  String toCsv() {
    final b = StringBuffer()
      ..writeln('Demand sheet for,$day')
      ..writeln('Status,${locked ? 'LOCKED' : 'Open until $cutoffLabel (may still change)'}')
      ..writeln()
      ..writeln('Product,Total quantity');
    totals.forEach((product, qty) => b.writeln('${_cell(product)},$qty'));
    b
      ..writeln()
      ..writeln('Rider,Product,Quantity');
    for (final pack in packs) {
      pack.totals.forEach((product, qty) => b.writeln('${_cell(pack.name)},${_cell(product)},$qty'));
    }
    return b.toString();
  }

  static String _cell(String text) =>
      text.contains(',') || text.contains('"') ? '"${text.replaceAll('"', '""')}"' : text;

  @override
  List<Object?> get props => [loading, error, day, locked, cutoffLabel, stopCount, totals, packs];
}

/// Controller for the demand sheet. Uses the same StopBuilder as the riders,
/// so a customer skipping tomorrow removes the quantity here at once.
class DemandCubit extends Cubit<DemandState> {
  final RouteRepository _routes;
  final _listeners = <StreamSubscription<dynamic>>[];
  StreamSubscription<dynamic>? _stopsListener;
  Timer? _timer;

  String _day = '';
  bool _gotStops = false;
  List<Stop> _stops = [];
  List<Profile> _customers = [];
  List<Profile> _riders = [];
  DairySettings _settings = const DairySettings();

  DemandCubit({required RouteRepository routes, required CatalogRepository catalog}) : _routes = routes, super(const DemandState()) {
    _listen(routes.watchCustomers(), (List<Profile> v) => _customers = v);
    _listen(routes.watchRiders(), (List<Profile> v) => _riders = v);
    _listen(catalog.watchSettings(), (DairySettings v) => _settings = v);
    _listenStops();
    // Recheck every 30 seconds so the badge flips at the cutoff.
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (IstTime.tomorrowId(DateTime.now()) != _day) _listenStops();
      _rebuild();
    });
  }

  void _listen<T>(Stream<T> stream, void Function(T) onData) {
    _listeners.add(stream.listen((v) {
      onData(v);
      _rebuild();
    }, onError: _fail));
  }

  void _listenStops() {
    _stopsListener?.cancel();
    _gotStops = false;
    _day = IstTime.tomorrowId(DateTime.now());
    _stopsListener = _routes.watchStops(_day).listen((v) {
      _stops = v;
      _gotStops = true;
      _rebuild();
    }, onError: _fail);
  }

  void _fail(Object e) {
    if (!isClosed) emit(const DemandState(loading: false, error: 'Could not load the demand sheet. Check your connection.'));
  }

  void _rebuild() {
    if (isClosed || !_gotStops) return;
    final tomorrow = IstTime.parseDay(_day);
    final locked = OrderRules.firstEditableDay(DateTime.now(), _settings).isAfter(tomorrow);

    final riderOf = {for (final c in _customers) c.phone: c.riderId};
    final names = {for (final r in _riders) r.phone: r.name};
    final groups = <String, List<Stop>>{};
    for (final stop in _stops) {
      final rider = riderOf[stop.customerId] ?? '';
      groups.putIfAbsent(names.containsKey(rider) ? rider : '', () => []).add(stop);
    }
    final packs = [
      for (final e in groups.entries)
        RiderPack(e.key.isEmpty ? 'No rider assigned' : names[e.key]!, e.value.length, StopBuilder.totalsByProduct(e.value)),
    ]..sort((a, b) => a.name.compareTo(b.name));

    emit(DemandState(
      loading: false,
      day: _day,
      locked: locked,
      cutoffLabel: clock(_settings.cutoffHour, _settings.cutoffMinute),
      stopCount: _stops.length,
      totals: Map.fromEntries(StopBuilder.totalsByProduct(_stops).entries.toList()..sort((a, b) => a.key.compareTo(b.key))),
      packs: packs,
    ));
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    _stopsListener?.cancel();
    for (final l in _listeners) {
      l.cancel();
    }
    return super.close();
  }
}
