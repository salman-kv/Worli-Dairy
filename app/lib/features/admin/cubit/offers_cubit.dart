import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../models/money.dart';
import '../../../repositories/admin_repository.dart';
import '../../../repositories/catalog_repository.dart';

/// How much one offer has been used.
class OfferStats extends Equatable {
  final int customers; // different customers who used it
  final int discount; // total rupees given

  const OfferStats(this.customers, this.discount);

  @override
  List<Object?> get props => [customers, discount];
}

/// Live, scheduled, ended or switched off.
String offerStatus(Offer o, String today) {
  if (!o.active) return 'Switched off';
  if (today.compareTo(o.startDay) < 0) return 'Scheduled';
  if (today.compareTo(o.endDay) > 0) return 'Ended';
  return 'Live';
}

class OffersState extends Equatable {
  final bool loading;
  final String? error;
  final List<Offer> offers;
  final Map<String, OfferStats> stats; // by offer id

  const OffersState({this.loading = true, this.error, this.offers = const [], this.stats = const {}});

  @override
  List<Object?> get props => [loading, error, offers, stats];
}

/// Controller for offers: list with usage, create, edit, switch off.
class OffersCubit extends Cubit<OffersState> {
  final CatalogRepository _catalog;
  final _listeners = <StreamSubscription<dynamic>>[];
  List<Offer> _offers = [];
  Map<String, OfferStats> _stats = {};
  bool _gotOffers = false;

  OffersCubit({required CatalogRepository catalog, required AdminRepository admin})
      : _catalog = catalog,
        super(const OffersState()) {
    _listeners.add(catalog.watchOffers().listen((v) {
      _offers = [...v]..sort((a, b) => b.startDay.compareTo(a.startDay));
      _gotOffers = true;
      _update();
    }, onError: _fail));
    _listeners.add(admin.watchOfferUsage().listen((usage) {
      final customers = <String, int>{};
      final discount = <String, int>{};
      for (final u in usage) {
        if (u.count > 0) customers[u.offerId] = (customers[u.offerId] ?? 0) + 1;
        discount[u.offerId] = (discount[u.offerId] ?? 0) + u.totalDiscount;
      }
      _stats = {for (final id in {...customers.keys, ...discount.keys}) id: OfferStats(customers[id] ?? 0, discount[id] ?? 0)};
      _update();
    }, onError: _fail));
  }

  void _fail(Object e) {
    if (!isClosed) emit(const OffersState(loading: false, error: 'Could not load offers. Check your connection.'));
  }

  void _update() {
    if (isClosed || !_gotOffers) return;
    emit(OffersState(loading: false, offers: _offers, stats: _stats));
  }

  /// Create (empty id) or edit.
  Future<void> save(Offer o) => _catalog.saveOffer(o);

  Future<void> setActive(Offer o, bool active) => _catalog.setOfferActive(o, active);

  @override
  Future<void> close() {
    for (final l in _listeners) {
      l.cancel();
    }
    return super.close();
  }
}
