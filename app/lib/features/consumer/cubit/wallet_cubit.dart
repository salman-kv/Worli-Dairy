import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rxdart/rxdart.dart';

import '../../../core/ist_time.dart';
import '../../../core/offer_rules.dart';
import '../../../core/schedule_rules.dart';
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
import 'statement_groups.dart';
import 'sub_filters.dart';

/// Balance, offers and the statement (all activity, or one month).
class WalletState extends Equatable {
  final bool loading;
  final String? error;
  final Profile? profile;
  final List<LedgerEntry> ledger; // newest first
  final List<Subscription> subs;
  final Map<String, Product> products;
  final List<Offer> offers;
  final Map<String, int> usage;
  final bool monthly; // false = all activity, true = one month
  final DateTime month; // first day of the month shown (IST, UTC-flagged)
  final List<Delivery> deliveries; // used to name the items on delivery lines
  final int rechargeCount; // goes up after each successful recharge (the page scrolls to the top)

  const WalletState({
    this.loading = true,
    this.error,
    this.profile,
    this.ledger = const [],
    this.subs = const [],
    this.products = const {},
    this.offers = const [],
    this.usage = const {},
    this.monthly = false,
    required this.month,
    this.deliveries = const [],
    this.rechargeCount = 0,
  });

  WalletState copyWith({
    bool? loading,
    String? error,
    Profile? profile,
    List<LedgerEntry>? ledger,
    List<Subscription>? subs,
    Map<String, Product>? products,
    List<Offer>? offers,
    Map<String, int>? usage,
    bool? monthly,
    DateTime? month,
    List<Delivery>? deliveries,
    int? rechargeCount,
  }) =>
      WalletState(
        loading: loading ?? this.loading,
        error: error,
        profile: profile ?? this.profile,
        ledger: ledger ?? this.ledger,
        subs: subs ?? this.subs,
        products: products ?? this.products,
        offers: offers ?? this.offers,
        usage: usage ?? this.usage,
        monthly: monthly ?? this.monthly,
        month: month ?? this.month,
        deliveries: deliveries ?? this.deliveries,
        rechargeCount: rechargeCount ?? this.rechargeCount,
      );

  int get balance => profile?.balance ?? 0;
  String get today => IstTime.todayId(DateTime.now());
  double get costPerDay => ScheduleRules.costPerDay(ongoingSubs(subs, today), products);
  bool get lowBalance => profile != null && WalletRules.isLow(balance, costPerDay);
  int get daysCovered => WalletRules.daysCovered(balance, costPerDay);

  /// The lines on screen: everything, or just the chosen month.
  List<LedgerEntry> get visible {
    if (!monthly) return ledger;
    return [
      for (final e in ledger)
        if (_sameMonth(IstTime.toIst(e.at), month)) e,
    ];
  }

  int get totalIn => visible.where((e) => e.amount > 0).fold(0, (sum, e) => sum + e.amount);
  int get totalOut => visible.where((e) => e.amount < 0).fold(0, (sum, e) => sum - e.amount);

  /// All the money offers, rewards and refunds have given this customer.
  int get totalSaved => ledger
      .where((e) => (e.type == LedgerType.offer || e.type == LedgerType.reward || e.type == LedgerType.refund) && e.amount > 0)
      .fold(0, (sum, e) => sum + e.amount);

  /// The visible lines grouped under day headers.
  List<StatementGroup> get groups => groupByDay(visible);

  /// Product names for a delivery line, like "Cow Milk 500 ml", or null if unknown.
  String? itemsFor(LedgerEntry e) {
    if (e.type != LedgerType.delivery) return null;
    final day = dayInNote(e.note);
    for (final d in deliveries) {
      if (d.day == day && d.lines.isNotEmpty) return d.lines.map((l) => l.name).join(', ');
    }
    return null;
  }

  /// Best recharge offer for [amount], or null.
  Offer? bestOffer(int amount, DateTime now) => OfferRules.bestRechargeOffer(
        offers,
        amount,
        today: IstTime.todayId(now),
        isNewCustomer: subs.isEmpty,
        usedCounts: usage,
      );

  static bool _sameMonth(DateTime a, DateTime b) => a.year == b.year && a.month == b.month;

  @override
  List<Object?> get props => [loading, error, profile, ledger, subs, products, offers, usage, monthly, month, deliveries, rechargeCount];
}

/// Controller for the Wallet tab. Recharges go through the payment gateway.
class WalletCubit extends Cubit<WalletState> {
  final CustomerRepository _repo;
  StreamSubscription<WalletState>? _sub;

  WalletCubit({
    required AuthRepository auth,
    required CustomerRepository customer,
    required CatalogRepository catalog,
    required String phone,
  })  : _repo = customer,
        super(WalletState(month: _thisMonth())) {
    _sub = Rx.combineLatest7(
      auth.watchProfile(phone),
      customer.watchLedger(phone),
      customer.watchSubscriptions(phone),
      catalog.watchProducts(),
      catalog.watchOffers(),
      customer.watchOfferUsage(phone),
      customer.watchDeliveries(phone),
      (Profile p, List<LedgerEntry> ledger, List<Subscription> subs, List<Product> products, List<Offer> offers,
              Map<String, int> usage, List<Delivery> deliveries) =>
          state.copyWith(
            loading: false,
            profile: p,
            ledger: ledger,
            subs: subs,
            products: {for (final x in products) x.id: x},
            offers: offers,
            usage: usage,
            deliveries: deliveries,
          ),
    ).listen(
      emit,
      onError: (_) => emit(state.copyWith(loading: false, error: 'Could not load your wallet. Check your connection.')),
    );
  }

  static DateTime _thisMonth() {
    final ist = IstTime.toIst(DateTime.now());
    return DateTime.utc(ist.year, ist.month);
  }

  void showMonthly(bool monthly) => emit(state.copyWith(monthly: monthly));

  /// Moves the monthly statement by [months] (negative = earlier).
  void shiftMonth(int months) =>
      emit(state.copyWith(month: DateTime.utc(state.month.year, state.month.month + months)));

  /// Pays and credits the wallet. [method] is the UPI id or the card number.
  /// Returns null when it worked, or a message to show.
  Future<String?> recharge(int amount, String method, Offer? offer) async {
    final profile = state.profile;
    if (profile == null) return networkError;
    try {
      final result = await _repo.recharge(customer: profile, amount: amount, method: method, offer: offer);
      if (!result.success) return result.message.isEmpty ? 'Payment failed. Please try again.' : result.message;
      emit(state.copyWith(rechargeCount: state.rechargeCount + 1, error: state.error));
      return null;
    } catch (_) {
      return networkError;
    }
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}
