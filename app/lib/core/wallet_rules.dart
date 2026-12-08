import '../models/delivery.dart';

/// What happens to a wallet when a delivery is made.
class WalletRules {
  /// Warn when the balance covers less than this many days of milk.
  static const lowBalanceDays = 2;

  static bool isLow(int balance, double costPerDay) {
    if (costPerDay <= 0) return false;
    return balance < lowBalanceDays * costPerDay;
  }

  /// How many days of milk the balance covers (rounded down).
  static int daysCovered(int balance, double costPerDay) {
    if (costPerDay <= 0 || balance <= 0) return 0;
    return (balance / costPerDay).floor();
  }

  /// What a delivery costs after any offer discount.
  static int billFor(List<OrderLine> lines) => lines.fold(0, (sum, l) => sum + l.total);

  /// True if the balance cannot pay the bill. The delivery still happens
  /// (the milk is already at the door), the balance goes negative and the
  /// customer is asked to recharge. It also breaks their streak.
  static bool paymentFails(int balance, int bill, int discount) => balance < bill - discount;

  /// Ledger id for a delivery charge. It is built from the delivery id, so a
  /// second attempt to charge the same stop is rejected by Firestore.
  static String chargeId(String deliveryId) => 'charge_$deliveryId';
  static String discountId(String deliveryId) => 'offer_$deliveryId';
}
