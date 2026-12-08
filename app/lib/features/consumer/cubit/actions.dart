import '../../../core/order_rules.dart';
import '../../../core/schedule_rules.dart';
import '../../../core/format.dart';
import '../../../models/subscription.dart';
import '../../../repositories/customer_repository.dart';

const networkError = 'Something went wrong. Check your connection and try again.';

/// Runs [action]. Returns null when it worked, or a message the customer can read.
/// The cutoff message from the repository is shown as it is.
Future<String?> guard(Future<void> Function() action) async {
  try {
    await action();
    return null;
  } on CutoffException catch (e) {
    return e.message;
  } catch (_) {
    return networkError;
  }
}

/// Skips [day] on every subscription in [subs] that would deliver that day.
Future<String?> skipDayFor(
  CustomerRepository repo,
  List<Subscription> subs,
  String day,
  DairySettings settings,
) async {
  final delivering = subs.where((s) => ScheduleRules.qtyOn(s, day) > 0).toList();
  if (delivering.isEmpty) return 'Nothing left to skip on ${prettyDay(day)}. It is already skipped or has no delivery.';
  return guard(() async {
    for (final s in delivering) {
      await repo.skipDay(s, day, DateTime.now(), settings);
    }
  });
}
