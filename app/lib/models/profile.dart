enum Role { consumer, rider, admin }

/// One person using the app. The document id is the phone number.
/// Consumers also carry a wallet balance and a rider assignment.
class Profile {
  final String phone; // document id, e.g. "9000000001"
  final String name;
  final Role role;
  final String address;
  final String instructions; // "Ring the bell", "Hang bag on gate"
  final String riderId; // phone of the assigned rider (consumers only)
  final int routeSeq; // position on the rider's route
  final int balance; // wallet, whole rupees (consumers only)
  final int bottlesDue; // empty glass bottles to return
  final String joinedOn; // day id
  final String? referralCode;

  const Profile({
    required this.phone,
    required this.name,
    required this.role,
    this.address = '',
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
        instructions: m['instructions'] ?? '',
        riderId: m['riderId'] ?? '',
        routeSeq: (m['routeSeq'] ?? 0) as int,
        balance: (m['balance'] ?? 0) as int,
        bottlesDue: (m['bottlesDue'] ?? 0) as int,
        joinedOn: m['joinedOn'] ?? '',
        referralCode: m['referralCode'],
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'role': role.name,
        'address': address,
        'instructions': instructions,
        'riderId': riderId,
        'routeSeq': routeSeq,
        'balance': balance,
        'bottlesDue': bottlesDue,
        'joinedOn': joinedOn,
        if (referralCode != null) 'referralCode': referralCode,
      };
}
