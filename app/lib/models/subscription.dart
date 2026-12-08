import '../core/ist_time.dart';

/// [alternate] means "every 2 days" and is kept for old data; new plans use
/// [interval] together with [Subscription.everyDays].
enum Frequency { daily, alternate, weekdays, interval }

/// A recurring order: "1 x Cow Milk 500 ml every morning from 10 Dec".
class Subscription {
  final String id;
  final String customerId; // phone
  final String productId;
  final int qty;
  final Frequency frequency;
  final List<int> weekdays; // 1 = Monday ... 7 = Sunday (for Frequency.weekdays)
  final String startDay;
  final List<String> skippedDays; // days the customer skipped
  final String? pauseFrom; // vacation start (inclusive)
  final String? pauseTo; // vacation end (inclusive)
  final int? newQty; // quantity change waiting to start
  final String? newQtyFrom; // day the new quantity starts
  final bool active;
  final String? endDay; // last delivery day: the plan's end, or the day the customer cancelled
  final int everyDays; // for Frequency.interval: 2, 3 or 4
  final int planDays; // length of the plan in days, 0 = ongoing
  final int planDiscountPct; // 10, 15 or 20 for a plan, 0 = full price

  const Subscription({
    this.endDay,
    required this.id,
    required this.customerId,
    required this.productId,
    required this.qty,
    required this.frequency,
    required this.startDay,
    this.weekdays = const [],
    this.skippedDays = const [],
    this.pauseFrom,
    this.pauseTo,
    this.newQty,
    this.newQtyFrom,
    this.active = true,
    this.everyDays = 2,
    this.planDays = 0,
    this.planDiscountPct = 0,
  });

  factory Subscription.fromMap(String id, Map<String, dynamic> m) => Subscription(
        id: id,
        customerId: m['customerId'] ?? '',
        productId: m['productId'] ?? '',
        qty: (m['qty'] ?? 1) as int,
        frequency: Frequency.values.firstWhere((f) => f.name == m['frequency'],
            orElse: () => Frequency.daily),
        weekdays: List<int>.from(m['weekdays'] ?? const []),
        startDay: m['startDay'] ?? '',
        skippedDays: List<String>.from(m['skippedDays'] ?? const []),
        pauseFrom: m['pauseFrom'],
        pauseTo: m['pauseTo'],
        newQty: m['newQty'],
        newQtyFrom: m['newQtyFrom'],
        active: m['active'] ?? true,
        endDay: m['endDay'],
        everyDays: (m['everyDays'] ?? 2) as int,
        planDays: (m['planDays'] ?? 0) as int,
        planDiscountPct: (m['planDiscountPct'] ?? 0) as int,
      );

  /// True once the end day has passed (nothing is left to deliver). A plan
  /// cancelled before its first delivery never delivers, so it counts as ended.
  bool endedBefore(String day) => endDay != null && (endDay!.compareTo(day) < 0 || endDay!.compareTo(startDay) < 0);

  /// The last day of a fixed-length plan, or null for an ongoing one.
  String? get planEndDay =>
      planDays > 0 ? IstTime.dayId(IstTime.addDays(IstTime.parseDay(startDay), planDays - 1)) : null;

  /// True when the customer cancelled: the end day is not just the plan's end.
  bool get cancelled => endDay != null && endDay != planEndDay;

  Map<String, dynamic> toMap() => {
        'endDay': endDay,
        'customerId': customerId,
        'productId': productId,
        'qty': qty,
        'frequency': frequency.name,
        'weekdays': weekdays,
        'startDay': startDay,
        'skippedDays': skippedDays,
        'pauseFrom': pauseFrom,
        'pauseTo': pauseTo,
        'newQty': newQty,
        'newQtyFrom': newQtyFrom,
        'active': active,
        'everyDays': everyDays,
        'planDays': planDays,
        'planDiscountPct': planDiscountPct,
      };
}

/// A one-time extra for a single day, e.g. "1 extra curd tomorrow".
class AddOn {
  final String id;
  final String customerId;
  final String productId;
  final int qty;
  final String day;

  const AddOn({
    required this.id,
    required this.customerId,
    required this.productId,
    required this.qty,
    required this.day,
  });

  factory AddOn.fromMap(String id, Map<String, dynamic> m) => AddOn(
        id: id,
        customerId: m['customerId'] ?? '',
        productId: m['productId'] ?? '',
        qty: (m['qty'] ?? 1) as int,
        day: m['day'] ?? '',
      );

  Map<String, dynamic> toMap() =>
      {'customerId': customerId, 'productId': productId, 'qty': qty, 'day': day};
}
