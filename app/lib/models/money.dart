import 'package:cloud_firestore/cloud_firestore.dart';

enum LedgerType { recharge, delivery, offer, reward, refund, adjustment }

/// One line on the wallet statement. Positive = money in, negative = money out.
class LedgerEntry {
  final String id;
  final String customerId;
  final LedgerType type;
  final int amount;
  final String note;
  final DateTime at;

  const LedgerEntry({
    required this.id,
    required this.customerId,
    required this.type,
    required this.amount,
    required this.note,
    required this.at,
  });

  factory LedgerEntry.fromMap(String id, Map<String, dynamic> m) => LedgerEntry(
        id: id,
        customerId: m['customerId'] ?? '',
        type: LedgerType.values.firstWhere((t) => t.name == m['type'], orElse: () => LedgerType.adjustment),
        amount: (m['amount'] ?? 0) as int,
        note: m['note'] ?? '',
        at: (m['at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );

  Map<String, dynamic> toMap() => {
        'customerId': customerId,
        'type': type.name,
        'amount': amount,
        'note': note,
        'at': FieldValue.serverTimestamp(),
      };
}

enum OfferType {
  /// "Recharge Rs 2000, get Rs 100 bonus".
  rechargeBonus,

  /// "First 7 days of milk for Rs 1 a day" for new subscribers.
  trialPrice,
}

class Offer {
  final String id;
  final String name;
  final String description;
  final OfferType type;
  final int minRecharge; // rechargeBonus: smallest recharge that qualifies
  final int bonus; // rechargeBonus: credit given
  final int trialDays; // trialPrice: number of deliveries
  final int trialDayPrice; // trialPrice: flat bill per delivery day
  final bool newCustomersOnly;
  final String startDay;
  final String endDay;
  final int perCustomerLimit;
  final bool active;

  const Offer({
    required this.id,
    required this.name,
    required this.description,
    required this.type,
    this.minRecharge = 0,
    this.bonus = 0,
    this.trialDays = 0,
    this.trialDayPrice = 0,
    this.newCustomersOnly = false,
    required this.startDay,
    required this.endDay,
    this.perCustomerLimit = 1,
    this.active = true,
  });

  factory Offer.fromMap(String id, Map<String, dynamic> m) => Offer(
        id: id,
        name: m['name'] ?? '',
        description: m['description'] ?? '',
        type: OfferType.values.firstWhere((t) => t.name == m['type'], orElse: () => OfferType.rechargeBonus),
        minRecharge: (m['minRecharge'] ?? 0) as int,
        bonus: (m['bonus'] ?? 0) as int,
        trialDays: (m['trialDays'] ?? 0) as int,
        trialDayPrice: (m['trialDayPrice'] ?? 0) as int,
        newCustomersOnly: m['newCustomersOnly'] ?? false,
        startDay: m['startDay'] ?? '',
        endDay: m['endDay'] ?? '',
        perCustomerLimit: (m['perCustomerLimit'] ?? 1) as int,
        active: m['active'] ?? true,
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'description': description,
        'type': type.name,
        'minRecharge': minRecharge,
        'bonus': bonus,
        'trialDays': trialDays,
        'trialDayPrice': trialDayPrice,
        'newCustomersOnly': newCustomersOnly,
        'startDay': startDay,
        'endDay': endDay,
        'perCustomerLimit': perCustomerLimit,
        'active': active,
      };
}

/// How often one customer used one offer, and how much they saved.
class OfferUsage {
  final String offerId;
  final String customerId;
  final int count;
  final int totalDiscount;

  const OfferUsage({
    required this.offerId,
    required this.customerId,
    required this.count,
    required this.totalDiscount,
  });

  factory OfferUsage.fromMap(Map<String, dynamic> m) => OfferUsage(
        offerId: m['offerId'] ?? '',
        customerId: m['customerId'] ?? '',
        count: (m['count'] ?? 0) as int,
        totalDiscount: (m['totalDiscount'] ?? 0) as int,
      );
}
