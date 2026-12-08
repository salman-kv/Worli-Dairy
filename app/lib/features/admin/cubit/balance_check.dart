import '../../../core/schedule_rules.dart';
import '../../../core/wallet_rules.dart';
import '../../../models/product.dart';
import '../../../models/profile.dart';
import '../../../models/subscription.dart';

/// A wallet is "low" when it is negative or covers less than 2 days of milk.
/// Used by the dashboard count and the customer list.
bool isLowBalance(Profile customer, List<Subscription> plans, Map<String, Product> products) {
  if (customer.balance < 0) return true;
  final mine = plans.where((s) => s.customerId == customer.phone).toList();
  return WalletRules.isLow(customer.balance, ScheduleRules.costPerDay(mine, products));
}
