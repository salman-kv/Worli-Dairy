import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rxdart/rxdart.dart';

import '../../../core/ist_time.dart';
import '../../../core/order_rules.dart';
import '../../../models/delivery.dart';
import '../../../models/product.dart';
import '../../../models/subscription.dart';
import '../../../repositories/catalog_repository.dart';
import '../../../repositories/customer_repository.dart';
import 'calendar_day.dart';

/// Data behind the delivery calendar and the month being shown.
class CalendarState extends Equatable {
  final bool loading;
  final String? error;
  final List<Delivery> deliveries;
  final List<Subscription> subs;
  final List<AddOn> addOns;
  final Map<String, Product> products;
  final DairySettings settings;
  final DateTime month; // first day of the month shown (UTC-flagged)
  final DateTime now;

  const CalendarState({
    this.loading = true,
    this.error,
    this.deliveries = const [],
    this.subs = const [],
    this.addOns = const [],
    this.products = const {},
    this.settings = const DairySettings(),
    required this.month,
    required this.now,
  });

  CalendarState copyWith({
    bool? loading,
    String? error,
    List<Delivery>? deliveries,
    List<Subscription>? subs,
    List<AddOn>? addOns,
    Map<String, Product>? products,
    DairySettings? settings,
    DateTime? month,
    DateTime? now,
  }) =>
      CalendarState(
        loading: loading ?? this.loading,
        error: error,
        deliveries: deliveries ?? this.deliveries,
        subs: subs ?? this.subs,
        addOns: addOns ?? this.addOns,
        products: products ?? this.products,
        settings: settings ?? this.settings,
        month: month ?? this.month,
        now: now ?? this.now,
      );

  /// What to draw for [day] (a day id).
  DayInfo infoFor(String day) {
    final records = {for (final d in deliveries) d.day: d};
    final days = records.keys.toList()..sort();
    return dayInfo(
      day: day,
      now: now,
      today: IstTime.todayId(now),
      settings: settings,
      records: records,
      subs: subs,
      addOns: addOns,
      products: products,
      firstRecordDay: days.isEmpty ? null : days.first,
    );
  }

  @override
  List<Object?> get props => [loading, error, deliveries, subs, addOns, products, settings, month, now];
}

/// Controller for the Calendar tab.
class CalendarCubit extends Cubit<CalendarState> {
  StreamSubscription<CalendarState>? _sub;
  Timer? _clock;

  CalendarCubit({
    required CustomerRepository customer,
    required CatalogRepository catalog,
    required String phone,
  }) : super(CalendarState(month: _thisMonth(), now: DateTime.now())) {
    _sub = Rx.combineLatest5(
      customer.watchDeliveries(phone),
      customer.watchSubscriptions(phone),
      customer.watchAddOns(phone),
      catalog.watchProducts(),
      catalog.watchSettings(),
      (List<Delivery> deliveries, List<Subscription> subs, List<AddOn> addOns, List<Product> products,
              DairySettings settings) =>
          state.copyWith(
            loading: false,
            deliveries: deliveries,
            subs: subs,
            addOns: addOns,
            products: {for (final p in products) p.id: p},
            settings: settings,
            now: DateTime.now(),
          ),
    ).listen(
      emit,
      onError: (_) => emit(state.copyWith(loading: false, error: 'Could not load your calendar. Check your connection.')),
    );
    _clock = Timer.periodic(const Duration(minutes: 1), (_) => emit(state.copyWith(now: DateTime.now(), error: state.error)));
  }

  static DateTime _thisMonth() {
    final ist = IstTime.toIst(DateTime.now());
    return DateTime.utc(ist.year, ist.month);
  }

  void shiftMonth(int months) =>
      emit(state.copyWith(month: DateTime.utc(state.month.year, state.month.month + months), error: state.error));

  @override
  Future<void> close() {
    _sub?.cancel();
    _clock?.cancel();
    return super.close();
  }
}
