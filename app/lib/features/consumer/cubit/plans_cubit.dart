import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rxdart/rxdart.dart';

import '../../../core/ist_time.dart';
import '../../../core/offer_rules.dart';
import '../../../core/order_rules.dart';
import '../../../models/money.dart';
import '../../../models/product.dart';
import '../../../models/profile.dart';
import '../../../models/subscription.dart';
import '../../../repositories/auth_repository.dart';
import '../../../repositories/catalog_repository.dart';
import '../../../repositories/customer_repository.dart';
import 'actions.dart';
import 'sub_filters.dart';

/// Catalogue, subscriptions and one-time add-ons.
class PlansState extends Equatable {
  final bool loading;
  final String? error;
  final Profile? profile;
  final List<Subscription> subs;
  final List<AddOn> addOns;
  final List<Product> products;
  final List<Offer> offers;
  final Map<String, int> usage;
  final DairySettings settings;
  final DateTime now;

  const PlansState({
    this.loading = true,
    this.error,
    this.profile,
    this.subs = const [],
    this.addOns = const [],
    this.products = const [],
    this.offers = const [],
    this.usage = const {},
    this.settings = const DairySettings(),
    required this.now,
  });

  PlansState copyWith({
    bool? loading,
    String? error,
    Profile? profile,
    List<Subscription>? subs,
    List<AddOn>? addOns,
    List<Product>? products,
    List<Offer>? offers,
    Map<String, int>? usage,
    DairySettings? settings,
    DateTime? now,
  }) =>
      PlansState(
        loading: loading ?? this.loading,
        error: error,
        profile: profile ?? this.profile,
        subs: subs ?? this.subs,
        addOns: addOns ?? this.addOns,
        products: products ?? this.products,
        offers: offers ?? this.offers,
        usage: usage ?? this.usage,
        settings: settings ?? this.settings,
        now: now ?? this.now,
      );

  /// Only products that are switched on can be bought.
  List<Product> get activeProducts => [for (final p in products) if (p.active) p];

  Product? productById(String id) {
    for (final p in products) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Subscriptions that have not ended (a cancelled one stays until its last delivery).
  List<Subscription> get activeSubs => liveSubs(subs, IstTime.todayId(now));

  /// Add-ons that have not been delivered yet.
  List<AddOn> get upcomingAddOns => [for (final a in addOns) if (a.day.compareTo(IstTime.todayId(now)) > 0) a];

  /// A trial offer this customer can use. New customer = no subscription ever.
  Offer? get trialOffer {
    final today = IstTime.todayId(now);
    for (final o in offers.where((o) => o.type == OfferType.trialPrice)) {
      if (OfferRules.canUse(o, today: today, timesUsed: usage[o.id] ?? 0, isNewCustomer: subs.isEmpty)) return o;
    }
    return null;
  }

  @override
  List<Object?> get props => [loading, error, profile, subs, addOns, products, offers, usage, settings, now];
}

/// Controller for the Plans tab and the create-subscription screen.
class PlansCubit extends Cubit<PlansState> {
  final CustomerRepository _repo;
  StreamSubscription<PlansState>? _sub;
  Timer? _clock;

  PlansCubit({
    required AuthRepository auth,
    required CustomerRepository customer,
    required CatalogRepository catalog,
    required String phone,
  })  : _repo = customer,
        super(PlansState(now: DateTime.now())) {
    _sub = Rx.combineLatest7(
      auth.watchProfile(phone),
      customer.watchSubscriptions(phone),
      customer.watchAddOns(phone),
      catalog.watchProducts(),
      catalog.watchOffers(),
      customer.watchOfferUsage(phone),
      catalog.watchSettings(),
      (Profile p, List<Subscription> subs, List<AddOn> addOns, List<Product> products, List<Offer> offers,
              Map<String, int> usage, DairySettings settings) =>
          state.copyWith(
            loading: false,
            profile: p,
            subs: subs,
            addOns: addOns,
            products: products,
            offers: offers,
            usage: usage,
            settings: settings,
            now: DateTime.now(),
          ),
    ).listen(
      emit,
      onError: (_) => emit(state.copyWith(loading: false, error: 'Could not load plans. Check your connection.')),
    );
    _clock = Timer.periodic(const Duration(minutes: 1), (_) => emit(state.copyWith(now: DateTime.now(), error: state.error)));
  }

  /// Every action returns null when it worked, or a message to show.

  Future<String?> create({
    required Product product,
    required int qty,
    required Frequency frequency,
    required List<int> weekdays,
    required String startDay,
    int everyDays = 2,
    int planDays = 0,
    int planDiscountPct = 0,
    String? endDay,
    Offer? trialOffer,
  }) {
    final profile = state.profile;
    if (profile == null) return Future.value(networkError);
    return guard(() => _repo.createSubscription(
          customer: profile,
          product: product,
          qty: qty,
          frequency: frequency,
          weekdays: weekdays,
          startDay: startDay,
          everyDays: everyDays,
          planDays: planDays,
          planDiscountPct: planDiscountPct,
          endDay: endDay,
          trialOffer: trialOffer,
        ));
  }

  Future<String?> skipDay(Subscription s, String day) => skipDayFor(_repo, [s], day, state.settings);

  Future<String?> unskipDay(Subscription s, String day) =>
      guard(() => _repo.unskipDay(s, day, DateTime.now(), state.settings));

  Future<String?> pause(Subscription s, String from, String to) =>
      guard(() => _repo.pause(s, from, to, DateTime.now(), state.settings));

  Future<String?> resume(Subscription s) => guard(() => _repo.resumeEarly(s, DateTime.now(), state.settings));

  Future<String?> changeQty(Subscription s, int qty) =>
      guard(() => _repo.changeQty(s, qty, DateTime.now(), state.settings));

  Future<String?> undoQtyChange(Subscription s) =>
      guard(() => _repo.undoQtyChange(s, DateTime.now(), state.settings));

  Future<String?> cancel(Subscription s) => guard(() => _repo.cancel(s, DateTime.now(), state.settings));

  Future<String?> addOn(Product p, int qty) {
    final profile = state.profile;
    if (profile == null) return Future.value(networkError);
    return guard(() => _repo.addOn(profile, p, qty, DateTime.now(), state.settings));
  }

  Future<String?> removeAddOn(AddOn a) => guard(() => _repo.removeAddOn(a, DateTime.now(), state.settings));

  @override
  Future<void> close() {
    _sub?.cancel();
    _clock?.cancel();
    return super.close();
  }
}
