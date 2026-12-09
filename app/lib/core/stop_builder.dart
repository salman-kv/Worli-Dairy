import '../models/delivery.dart';
import '../models/product.dart';
import '../models/profile.dart';
import '../models/subscription.dart';
import 'schedule_rules.dart';

/// Builds the list of stops for a day from live data.
/// The rider's route, the admin's demand sheet and the status board all use
/// this one function, so they can never disagree.
class StopBuilder {
  static List<Stop> build({
    required String day,
    required List<Profile> customers,
    required List<Subscription> subs,
    required List<AddOn> addOns,
    required List<Delivery> deliveries,
    required Map<String, Product> products,
  }) {
    final stops = <Stop>[];
    for (final c in customers) {
      final lines = ScheduleRules.linesFor(
        subs: subs.where((s) => s.customerId == c.phone).toList(),
        addOns: addOns.where((a) => a.customerId == c.phone).toList(),
        products: products,
        day: day,
      );
      final record = deliveries.where((d) => d.id == Delivery.makeId(day, c.phone)).firstOrNull;
      // A stop that was already acted on stays on the list even if the plan
      // changed later, so history is never rewritten.
      if (lines.isEmpty && record == null) continue;
      stops.add(Stop(
        day: day,
        customerId: c.phone,
        customerName: c.name,
        address: c.address,
        lat: c.lat,
        lng: c.lng,
        instructions: c.instructions,
        routeSeq: c.routeSeq,
        balance: c.balance,
        lines: record != null && record.lines.isNotEmpty ? record.lines : lines,
        record: record,
        trialOfferId: c.inTrial(day) ? c.trialOfferId : '',
        trialDayPrice: c.inTrial(day) ? c.trialDayPrice : 0,
      ));
    }
    stops.sort((a, b) => a.routeSeq.compareTo(b.routeSeq));
    return stops;
  }

  /// Total units of each product across stops (load summary and demand sheet).
  static Map<String, int> totalsByProduct(List<Stop> stops) {
    final totals = <String, int>{};
    for (final s in stops) {
      for (final l in s.lines) {
        totals[l.name] = (totals[l.name] ?? 0) + l.qty;
      }
    }
    return totals;
  }
}
