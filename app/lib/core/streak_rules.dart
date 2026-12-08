import '../models/delivery.dart';

/// Delivery streak = consecutive successful deliveries with no failed payment.
///
/// Vacation pause decision: a pause FREEZES the streak. It neither grows nor
/// resets, because no deliveries happen and nothing failed. The same goes for
/// a skipped day or a day the dairy could not deliver. Only a failed payment
/// resets it. This is why it is computed from delivery records and not from
/// calendar days.
class StreakRules {
  /// Streak milestones and the wallet credit each one pays (whole rupees).
  static const milestones = {7: 20, 30: 100, 90: 300};

  /// [history] must be newest first.
  static int current(List<Delivery> history) {
    var streak = 0;
    for (final d in history) {
      if (d.status == DeliveryStatus.notDelivered || d.status == DeliveryStatus.pending) continue;
      if (d.paymentFailed) break;
      streak++;
    }
    return streak;
  }

  /// Milestones reached but not yet rewarded.
  static List<int> unclaimed(int streak, Set<int> claimed) =>
      [for (final m in milestones.keys) if (streak >= m && !claimed.contains(m)) m];

  /// The next milestone to aim for, or null if all are reached.
  static int? next(int streak) {
    for (final m in milestones.keys) {
      if (streak < m) return m;
    }
    return null;
  }

  /// Ledger id for a milestone reward. One per customer per milestone, so the
  /// same reward can never be paid twice.
  static String rewardId(String customerId, int milestone) => 'reward_${customerId}_$milestone';
}
