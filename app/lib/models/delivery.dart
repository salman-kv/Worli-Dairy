import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:latlong2/latlong.dart';

import '../core/ist_time.dart';
import '../core/order_rules.dart';

enum DeliveryStatus { pending, delivered, notDelivered }

/// Reasons a rider can give. The last one is set by the system, not the rider.
class NotDeliveredReason {
  static const customerUnavailable = 'Customer unavailable';
  static const gateLocked = 'Gate locked';
  static const addressNotFound = 'Address not found';
  static const missedWindow = 'Missed delivery window';

  static const riderChoices = [customerUnavailable, gateLocked, addressNotFound];
}

/// One line of a delivery: a product and how many.
class OrderLine {
  final String productId;
  final String name; // "Cow Milk 500 ml"
  final int qty;
  final int price; // per unit
  final String category; // milk, curd, ...

  const OrderLine({required this.productId, required this.name, required this.qty, required this.price, this.category = ''});

  int get total => qty * price;

  factory OrderLine.fromMap(Map<String, dynamic> m) => OrderLine(
        productId: m['productId'] ?? '',
        name: m['name'] ?? '',
        qty: (m['qty'] ?? 0) as int,
        price: (m['price'] ?? 0) as int,
        category: m['category'] ?? '',
      );

  Map<String, dynamic> toMap() => {'productId': productId, 'name': name, 'qty': qty, 'price': price, 'category': category};
}

/// What the rider did at one stop. Document id is "day_customerPhone",
/// which is how marking a stop twice (or syncing twice) can never charge twice.
class Delivery {
  final String id;
  final String day;
  final String customerId;
  final String riderId;
  final DeliveryStatus status;
  final String reason;
  final List<OrderLine> lines;
  final int amount; // billed before offers
  final int discount; // offer saving
  final bool paymentFailed; // wallet could not cover it
  final int bottlesCollected;
  final double? lat;
  final double? lng;
  final String? photo; // small base64 image
  final DateTime? clientAt; // phone time when the rider tapped
  final DateTime? serverAt; // server time when it was saved

  const Delivery({
    required this.id,
    required this.day,
    required this.customerId,
    required this.riderId,
    required this.status,
    this.reason = '',
    this.lines = const [],
    this.amount = 0,
    this.discount = 0,
    this.paymentFailed = false,
    this.bottlesCollected = 0,
    this.lat,
    this.lng,
    this.photo,
    this.clientAt,
    this.serverAt,
  });

  static String makeId(String day, String customerId) => '${day}_$customerId';

  factory Delivery.fromMap(String id, Map<String, dynamic> m) => Delivery(
        id: id,
        day: m['day'] ?? '',
        customerId: m['customerId'] ?? '',
        riderId: m['riderId'] ?? '',
        status: DeliveryStatus.values
            .firstWhere((s) => s.name == m['status'], orElse: () => DeliveryStatus.pending),
        reason: m['reason'] ?? '',
        lines: [for (final l in (m['lines'] ?? const [])) OrderLine.fromMap(Map<String, dynamic>.from(l))],
        amount: (m['amount'] ?? 0) as int,
        discount: (m['discount'] ?? 0) as int,
        paymentFailed: m['paymentFailed'] ?? false,
        bottlesCollected: (m['bottlesCollected'] ?? 0) as int,
        lat: (m['lat'] as num?)?.toDouble(),
        lng: (m['lng'] as num?)?.toDouble(),
        photo: m['photo'],
        clientAt: (m['clientAt'] as Timestamp?)?.toDate(),
        serverAt: (m['serverAt'] as Timestamp?)?.toDate(),
      );

  Map<String, dynamic> toMap() => {
        'day': day,
        'customerId': customerId,
        'riderId': riderId,
        'status': status.name,
        'reason': reason,
        'lines': [for (final l in lines) l.toMap()],
        'amount': amount,
        'discount': discount,
        'paymentFailed': paymentFailed,
        'bottlesCollected': bottlesCollected,
        'lat': lat,
        'lng': lng,
        'photo': photo,
        'clientAt': clientAt == null ? null : Timestamp.fromDate(clientAt!),
        'serverAt': FieldValue.serverTimestamp(),
      };
}

/// What status the app should show for a stop.
/// A stop nobody marked becomes "Not delivered: missed window" once the
/// lockout has passed. Nothing is written for that, so nobody is charged.
DeliveryStatus effectiveStatus(Delivery? record, String day, DateTime now, DairySettings s) {
  if (record != null) return record.status;
  final windowClosed = !OrderRules.canMarkDelivered(now, IstTime.parseDay(day), s);
  return windowClosed ? DeliveryStatus.notDelivered : DeliveryStatus.pending;
}

/// A customer's planned stop for a day, before the rider acts on it.
class Stop {
  final String day;
  final String customerId;
  final String customerName;
  final String address;
  final double? lat; // the customer's pinned door, null if they never chose one
  final double? lng;
  final String instructions;
  final int routeSeq;
  final int balance;
  final List<OrderLine> lines;
  final Delivery? record; // set once the rider has acted
  final String trialOfferId; // trial offer that prices this stop, if any
  final int trialDayPrice;

  const Stop({
    required this.day,
    required this.customerId,
    required this.customerName,
    required this.address,
    this.lat,
    this.lng,
    required this.instructions,
    required this.routeSeq,
    required this.balance,
    required this.lines,
    this.record,
    this.trialOfferId = '',
    this.trialDayPrice = 0,
  });

  /// The stop's point on the map, if the customer pinned one.
  LatLng? get point => lat == null || lng == null ? null : LatLng(lat!, lng!);

  int get total => lines.fold(0, (sum, l) => sum + l.total);
  int get units => lines.fold(0, (sum, l) => sum + l.qty);
}

enum ComplaintType { spoilt, leaked, missed }

class Complaint {
  final String id;
  final String customerId;
  final String customerName;
  final String day;
  final ComplaintType type;
  final String note;
  final String? photo;
  final bool resolved;
  final int refund;

  const Complaint({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.day,
    required this.type,
    required this.note,
    this.photo,
    this.resolved = false,
    this.refund = 0,
  });

  factory Complaint.fromMap(String id, Map<String, dynamic> m) => Complaint(
        id: id,
        customerId: m['customerId'] ?? '',
        customerName: m['customerName'] ?? '',
        day: m['day'] ?? '',
        type: ComplaintType.values.firstWhere((t) => t.name == m['type'], orElse: () => ComplaintType.missed),
        note: m['note'] ?? '',
        photo: m['photo'],
        resolved: m['resolved'] ?? false,
        refund: (m['refund'] ?? 0) as int,
      );

  Map<String, dynamic> toMap() => {
        'customerId': customerId,
        'customerName': customerName,
        'day': day,
        'type': type.name,
        'note': note,
        'photo': photo,
        'resolved': resolved,
        'refund': refund,
      };
}

