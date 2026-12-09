enum Role { consumer, rider, admin }

/// One person using the app. The document id is the phone number.
/// Consumers also carry a wallet balance and a rider assignment.
class Profile {
  final String phone; // document id, e.g. "9000000001"
  final String name;
  final Role role;
  final String address;
  final double? lat; // the delivery point the customer chose on the map
  final double? lng;
  final String instructions; // "Ring the bell", "Hang bag on gate"
  final String riderId; // phone of the assigned rider (consumers only)
  final int routeSeq; // position on the rider's route
  final int balance; // wallet, whole rupees (consumers only)
  final int bottlesDue; // empty glass bottles to return
  final String joinedOn; // day id
  final String? referralCode;

  // Trial-price offer the customer joined (empty when none). Copied onto the
  // profile so the rider's phone can price a stop without extra reads.
  final String trialOfferId;
  final int trialDayPrice;
  final String trialFrom; // first trial day (inclusive)
  final String trialTo; // last trial day (inclusive)

  const Profile({
    this.trialOfferId = '',
    this.trialDayPrice = 0,
    this.trialFrom = '',
    this.trialTo = '',
    required this.phone,
    required this.name,
    required this.role,
    this.address = '',
    this.lat,
    this.lng,
    this.instructions = '',
    this.riderId = '',
    this.routeSeq = 0,
    this.balance = 0,
    this.bottlesDue = 0,
    this.joinedOn = '',
    this.referralCode,
  });

  factory Profile.fromMap(String id, Map<String, dynamic> m) => Profile(
        phone: id,
        name: m['name'] ?? '',
        role: Role.values.firstWhere((r) => r.name == m['role'], orElse: () => Role.consumer),
        address: m['address'] ?? '',
        lat: (m['lat'] as num?)?.toDouble(),
        lng: (m['lng'] as num?)?.toDouble(),
        instructions: m['instructions'] ?? '',
        riderId: m['riderId'] ?? '',
        routeSeq: (m['routeSeq'] ?? 0) as int,
        balance: (m['balance'] ?? 0) as int,
        bottlesDue: (m['bottlesDue'] ?? 0) as int,
        joinedOn: m['joinedOn'] ?? '',
        referralCode: m['referralCode'],
        trialOfferId: m['trialOfferId'] ?? '',
        trialDayPrice: (m['trialDayPrice'] ?? 0) as int,
        trialFrom: m['trialFrom'] ?? '',
        trialTo: m['trialTo'] ?? '',
      );

  /// The customer has pinned their door on the map.
  bool get hasLocation => lat != null && lng != null;

  /// Is [day] inside this customer's trial-offer window?
  bool inTrial(String day) =>
      trialOfferId.isNotEmpty && day.compareTo(trialFrom) >= 0 && day.compareTo(trialTo) <= 0;

  Map<String, dynamic> toMap() => {
        'name': name,
        'role': role.name,
        'address': address,
        'lat': lat,
        'lng': lng,
        'instructions': instructions,
        'riderId': riderId,
        'routeSeq': routeSeq,
        'balance': balance,
        'bottlesDue': bottlesDue,
        'joinedOn': joinedOn,
        if (referralCode != null) 'referralCode': referralCode,
        'trialOfferId': trialOfferId,
        'trialDayPrice': trialDayPrice,
        'trialFrom': trialFrom,
        'trialTo': trialTo,
      };
}
