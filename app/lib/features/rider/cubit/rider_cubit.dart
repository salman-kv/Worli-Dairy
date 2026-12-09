import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/ist_time.dart';
import '../../../core/order_rules.dart';
import '../../../models/delivery.dart';
import '../../../models/profile.dart';
import '../../../repositories/catalog_repository.dart';
import '../../../repositories/rider_repository.dart';
import '../../../repositories/route_repository.dart';
import '../proof/delivery_proof.dart';
import 'rider_state.dart';

/// Controller for the rider's route. Watches today's and tomorrow's stops and
/// the settings, keeps the clock fresh, sends the heartbeat, and saves
/// deliveries without ever blocking the screen on the network.
class RiderCubit extends Cubit<RiderState> {
  final RouteRepository routes;
  final CatalogRepository catalog;
  final RiderRepository rider;
  final Profile profile;

  StreamSubscription<dynamic>? _settingsSub;
  StreamSubscription<dynamic>? _stopsSub;
  StreamSubscription<dynamic>? _tomorrowSub;
  StreamSubscription<dynamic>? _unsyncedSub;
  Timer? _clockTimer;
  Timer? _heartbeatTimer;

  RiderCubit({required this.routes, required this.catalog, required this.rider, required this.profile})
      : super(_initial()) {
    _settingsSub = catalog.watchSettings().listen(
          (s) => emit(state.copyWith(settings: s, now: DateTime.now())),
          onError: (_) {},
        );
    _watchDays();
    _clockTimer = Timer.periodic(const Duration(seconds: 30), (_) => refreshClock());
    _heartbeatTimer = Timer.periodic(const Duration(minutes: 2), (_) => heartbeat());
    heartbeat();
  }

  static RiderState _initial() {
    final now = DateTime.now();
    return RiderState(day: IstTime.todayId(now), tomorrow: IstTime.tomorrowId(now), now: now);
  }

  void _watchDays() {
    _stopsSub?.cancel();
    _tomorrowSub?.cancel();
    _unsyncedSub?.cancel();
    final day = state.day;
    _stopsSub = routes.watchStops(day, riderPhone: profile.phone).listen(
      (stops) {
        // A stop that now has a record is saved locally, so unlock its buttons.
        final saving = {...state.saving}..removeWhere((id) => stops.any((s) => s.customerId == id && s.record != null));
        emit(state.copyWith(stops: stops, saving: saving, loaded: true, clearError: true));
      },
      onError: (_) => emit(state.copyWith(loaded: true, error: 'Could not load the route. Check your connection.')),
    );
    _tomorrowSub = routes.watchStops(state.tomorrow, riderPhone: profile.phone).listen(
      (stops) => emit(state.copyWith(tomorrowStops: stops, tomorrowLoaded: true)),
      onError: (_) => emit(state.copyWith(tomorrowLoaded: true)),
    );
    _unsyncedSub = routes.watchUnsyncedDeliveryIds(day).listen(
          (ids) => emit(state.copyWith(unsyncedIds: ids)),
          onError: (_) {},
        );
    _loadCheckedFlag();
  }

  /// Updates the clock. Also moves to the new day if midnight (IST) passed.
  void refreshClock() {
    final now = DateTime.now();
    final day = IstTime.todayId(now);
    if (day == state.day) {
      emit(state.copyWith(now: now));
      return;
    }
    emit(RiderState(
      day: day,
      tomorrow: IstTime.tomorrowId(now),
      now: now,
      settings: state.settings,
    ));
    _watchDays();
  }

  /// Called when the app comes back to the front.
  void onResume() {
    refreshClock();
    heartbeat();
  }

  /// Tells the server we are online. Fire and forget: offline it may throw or
  /// wait, and neither matters to the rider.
  Future<void> heartbeat() async {
    try {
      await rider.heartbeat(profile.phone).timeout(const Duration(seconds: 15));
    } catch (_) {}
  }

  /// Starts watching again after a load error ("Try again" button).
  void retry() {
    emit(state.copyWith(loaded: false, tomorrowLoaded: false, clearError: true));
    _watchDays();
  }

  // ---- reorder ----
  void toggleReorder() => emit(state.copyWith(reordering: !state.reordering));

  // ---- load summary ----
  String get _loadKey => 'loadChecked_${profile.phone}_${state.day}';

  Future<void> _loadCheckedFlag() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!isClosed) emit(state.copyWith(loadChecked: prefs.getBool(_loadKey) ?? false));
    } catch (_) {}
  }

  Future<void> setLoadChecked(bool checked) async {
    emit(state.copyWith(loadChecked: checked));
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_loadKey, checked);
    } catch (_) {}
  }

  // ---- actions ----
  void markDelivered(Stop stop, DeliveryProof proof) {
    if (state.saving.contains(stop.customerId)) return;
    final now = DateTime.now();
    if (!OrderRules.canMarkDelivered(now, IstTime.parseDay(state.day), state.settings)) {
      refreshClock();
      _say('Locked at ${state.lockoutClock}. This stop can no longer be marked delivered.');
      return;
    }
    _save(
      stop,
      () => rider.markDelivered(
        stop,
        profile.phone,
        clientAt: now,
        lat: proof.lat,
        lng: proof.lng,
        photo: proof.photo,
        bottlesCollected: proof.bottles,
      ),
    );
  }

  void markNotDelivered(Stop stop, String reason) {
    if (state.saving.contains(stop.customerId)) return;
    _save(stop, () => rider.markNotDelivered(stop, profile.phone, reason, DateTime.now()));
  }

  /// Moves [stop] up or down among the open stops.
  void move(Stop stop, {required bool up}) {
    final open = state.openStops;
    final i = open.indexWhere((s) => s.customerId == stop.customerId);
    final j = up ? i - 1 : i + 1;
    if (i < 0 || j < 0 || j >= open.length) return;
    Future.sync(() => rider.swapStops(open[i], open[j])).catchError((Object e) {
      _say('Could not change the order. ${_reason(e)}');
    });
  }

  /// Starts the write but does not wait for it: offline, Firestore queues the
  /// write and the future only completes after sync. The local snapshot shows
  /// the stop as done straight away.
  void _save(Stop stop, Future<void> Function() write) {
    emit(state.copyWith(saving: {...state.saving, stop.customerId}));
    Future.sync(write).then<void>((_) => _doneSaving(stop.customerId)).catchError((Object e) {
      _doneSaving(stop.customerId);
      _say('Could not save ${stop.customerName}. ${_reason(e)}');
    });
  }

  void _doneSaving(String customerId) {
    if (isClosed) return;
    emit(state.copyWith(saving: {...state.saving}..remove(customerId)));
  }

  String _reason(Object e) {
    if (e is FirebaseException && e.code == 'permission-denied') {
      return 'The server refused it (delivery window closed).';
    }
    return 'Check your connection and try again.';
  }

  void _say(String text) {
    if (!isClosed) emit(state.copyWith(message: text));
  }

  @override
  Future<void> close() {
    _settingsSub?.cancel();
    _stopsSub?.cancel();
    _tomorrowSub?.cancel();
    _unsyncedSub?.cancel();
    _clockTimer?.cancel();
    _heartbeatTimer?.cancel();
    return super.close();
  }
}
