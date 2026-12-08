import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rxdart/rxdart.dart';

import '../../../core/ist_time.dart';
import '../../../core/offer_rules.dart';
import '../../../core/order_rules.dart';
import '../../../core/schedule_rules.dart';
import '../../../core/streak_rules.dart';
import '../../../core/wallet_rules.dart';
import '../../../models/delivery.dart';
import '../../../models/money.dart';
import '../../../models/product.dart';
import '../../../models/profile.dart';
import '../../../models/subscription.dart';
import '../../../repositories/auth_repository.dart';
import '../../../repositories/catalog_repository.dart';
import '../../../repositories/customer_repository.dart';
import 'actions.dart';
import 'sub_filters.dart';
import 'today_status.dart';

/// Everything the home screen shows, plus small calculations on it.
class HomeState extends Equatable {
  final bool loading;
  final String? error;
  final Profile? profile;
  final List<Subscription> subs;
  final List<AddOn> addOns;
  final Map<String, Product> products;
  final List<LedgerEntry> ledger;
  final List<Delivery> deliveries; // newest first
  final List<Offer> offers;
  final Map<String, int> usage;
  final DairySettings settings;
  final DateTime now;

  const HomeState({
    this.loading = true,
    this.error,
    this.profile,
    this.subs = const [],
    this.addOns = const [],
    this.products = const {},
    this.ledger = const [],
    this.deliveries = const [],
    this.offers = const [],
    this.usage = const {},
    this.settings = const DairySettings(),
    required this.now,
  });

  HomeState copyWith({
    bool? loading,
    String? error,
    Profile? profile,
    List<Subscription>? subs,
    List<AddOn>? addOns,
    Map<String, Product>? products,
    List<LedgerEntry>? ledger,
    List<Delivery>? deliveries,
    List<Offer>? offers,
    Map<String, int>? usage,
    DairySettings? settings,
    DateTime? now,
  }) =>
      HomeState(
        loading: loading ?? this.loading,
        error: error,
        profile: profile ?? this.profile,
        subs: subs ?? this.subs,
        addOns: addOns ?? this.addOns,
        products: products ?? this.products,
        ledger: ledger ?? this.ledger,
        deliveries: deliveries ?? this.deliveries,
        offers: offers ?? this.offers,
        usage: usage ?? this.usage,
        settings: settings ?? this.settings,
        now: now ?? this.now,
      );

  // ---- calculations ----

  String get today => IstTime.todayId(now);
  String get tomorrow => IstTime.tomorrowId(now);

  /// Subscriptions that have not ended (a cancelled one stays until its last delivery).
  List<Subscription> get activeSubs => liveSubs(subs, today);

  /// What will be delivered on [day] (skips, pauses and add-ons included).
  List<OrderLine> linesOn(String day) =>
      ScheduleRules.linesFor(subs: activeSubs, addOns: addOns, products: products, day: day);

  List<OrderLine> get tomorrowLines => linesOn(tomorrow);

  /// The bill for [lines] on [day]. A customer on a trial offer pays the trial price.
  int _billOn(String day, List<OrderLine> lines) {
    final bill = WalletRules.billFor(lines);
    final p = profile;
    if (p != null && p.inTrial(day) && p.trialDayPrice < bill) return p.trialDayPrice;
    return bill;
  }

  int get tomorrowTotal => _billOn(tomorrow, tomorrowLines);

  /// Today's delivery: delivered, not delivered, on its way, or nothing.
  TodayInfo get todayStatus {
    Delivery? record;
    for (final d in deliveries) {
      if (d.day == today) record = d;
    }
    final planned = linesOn(today);
    return todayInfo(
      today: today,
      now: now,
      settings: settings,
      record: record,
      planned: planned,
      plannedTotal: _billOn(today, planned),
    );
  }

  double get costPerDay => ScheduleRules.costPerDay(ongoingSubs(subs, today), products);
  bool get lowBalance => profile != null && WalletRules.isLow(profile!.balance, costPerDay);
  int get daysCovered => WalletRules.daysCovered(profile?.balance ?? 0, costPerDay);

  int get streak => StreakRules.current(deliveries);

  /// Milestones whose reward is already in the ledger.
  Set<int> get claimed => {
        for (final m in StreakRules.milestones.keys)
          if (ledger.any((e) => e.type == LedgerType.reward && e.id == StreakRules.rewardId(profile?.phone ?? '', m))) m,
      };

  List<int> get unclaimed => StreakRules.unclaimed(streak, claimed);

  /// Offers that are live today and that this customer can still use.
  List<Offer> get usableOffers => [
        for (final o in offers)
          if (OfferRules.canUse(o, today: today, timesUsed: usage[o.id] ?? 0, isNewCustomer: subs.isEmpty)) o,
      ];

  /// A trial offer this customer can still join (new customers only).
  Offer? get trialOffer {
    for (final o in offers.where((o) => o.type == OfferType.trialPrice)) {
      if (OfferRules.canUse(o, today: today, timesUsed: usage[o.id] ?? 0, isNewCustomer: subs.isEmpty)) return o;
    }
    return null;
  }

  @override
  List<Object?> get props =>
      [loading, error, profile, subs, addOns, products, ledger, deliveries, offers, usage, settings, now];
}

/// Controller for the home screen. Watches the live data and runs quick actions.
class HomeCubit extends Cubit<HomeState> {
  final CustomerRepository _customer;
  final String _phone;
  StreamSubscription<HomeState>? _sub;
  Timer? _clock;

  HomeCubit({
    required AuthRepository auth,
    required CustomerRepository customer,
    required CatalogRepository catalog,
    required String phone,
  })  : _customer = customer,
        _phone = phone,
        super(HomeState(now: DateTime.now())) {
    _sub = Rx.combineLatest9(
      auth.watchProfile(phone),
      customer.watchSubscriptions(phone),
      customer.watchAddOns(phone),
      catalog.watchProducts(),
      customer.watchLedger(phone),
      customer.watchDeliveries(phone),
      catalog.watchOffers(),
      customer.watchOfferUsage(phone),
      catalog.watchSettings(),
      (Profile p, List<Subscription> subs, List<AddOn> addOns, List<Product> products, List<LedgerEntry> ledger,
              List<Delivery> deliveries, List<Offer> offers, Map<String, int> usage, DairySettings settings) =>
          state.copyWith(
            loading: false,
            profile: p,
            subs: subs,
            addOns: addOns,
            products: {for (final x in products) x.id: x},
            ledger: ledger,
            deliveries: deliveries,
            offers: offers,
            usage: usage,
            settings: settings,
            now: DateTime.now(),
          ),
    ).listen(
      emit,
      onError: (_) => emit(state.copyWith(loading: false, error: 'Could not load your data. Check your connection.')),
    );
    // Keep the cutoff banner right as time passes.
    _clock = Timer.periodic(const Duration(minutes: 1), (_) => emit(state.copyWith(now: DateTime.now(), error: state.error)));
  }

  /// Skips [day] on every subscription that delivers then. Returns an error message or null.
  Future<String?> skipDay(String day) => skipDayFor(_customer, state.activeSubs, day, state.settings);

  /// Adds one extra unit of [productId] for the first day still editable.
  Future<String?> addOneMore(String productId) {
    final p = state.products[productId];
    if (p == null || state.profile == null) return Future.value(networkError);
    return guard(() => _customer.addOn(state.profile!, p, 1, DateTime.now(), state.settings));
  }

  Future<String?> claimReward(int milestone) => guard(() => _customer.claimReward(_phone, milestone));

  @override
  Future<void> close() {
    _sub?.cancel();
    _clock?.cancel();
    return super.close();
  }
}
