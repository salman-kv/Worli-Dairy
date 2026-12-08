import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/ist_time.dart';
import '../../../models/delivery.dart';
import '../../../repositories/admin_repository.dart';

/// One day of the report.
class DayReport extends Equatable {
  final String day;
  final int revenue; // sum of (amount - discount) for delivered stops
  final int delivered;
  final int notDelivered;

  const DayReport(this.day, this.revenue, this.delivered, this.notDelivered);

  int get marked => delivered + notDelivered;

  /// Share of marked stops that were not delivered, 0 to 100.
  double get notDeliveredRate => marked == 0 ? 0 : notDelivered * 100 / marked;

  @override
  List<Object?> get props => [day, revenue, delivered, notDelivered];
}

class ReportsState extends Equatable {
  final bool loading;
  final String? error;
  final List<DayReport> days; // oldest first

  const ReportsState({this.loading = true, this.error, this.days = const []});

  int get totalRevenue => days.fold(0, (sum, d) => sum + d.revenue);
  int get maxRevenue => days.fold(0, (m, d) => d.revenue > m ? d.revenue : m);

  @override
  List<Object?> get props => [loading, error, days];
}

/// Controller for the reports: last 7 days of revenue and not-delivered rate.
class ReportsCubit extends Cubit<ReportsState> {
  late final StreamSubscription<List<Delivery>> _sub;

  ReportsCubit(AdminRepository admin) : super(const ReportsState()) {
    final today = IstTime.dayOf(DateTime.now());
    final dayIds = [for (var i = 6; i >= 0; i--) IstTime.dayId(IstTime.addDays(today, -i))];
    _sub = admin.watchDeliveriesSince(dayIds.first).listen(
          (deliveries) => emit(ReportsState(loading: false, days: [for (final id in dayIds) _report(id, deliveries)])),
          onError: (Object e) => emit(const ReportsState(loading: false, error: 'Could not load reports. Check your connection.')),
        );
  }

  DayReport _report(String day, List<Delivery> all) {
    var revenue = 0;
    var delivered = 0;
    var notDelivered = 0;
    for (final d in all.where((d) => d.day == day)) {
      if (d.status == DeliveryStatus.delivered) {
        delivered++;
        revenue += d.amount - d.discount;
      } else if (d.status == DeliveryStatus.notDelivered) {
        notDelivered++;
      }
    }
    return DayReport(day, revenue, delivered, notDelivered);
  }

  @override
  Future<void> close() {
    _sub.cancel();
    return super.close();
  }
}
