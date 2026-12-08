enum Frequency { daily, alternate, weekdays }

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
  final String? endDay; // last delivery day after the customer cancelled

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
      );

  /// True once the cancellation date has passed (nothing is left to deliver).
  bool endedBefore(String day) => endDay != null && endDay!.compareTo(day) < 0;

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
