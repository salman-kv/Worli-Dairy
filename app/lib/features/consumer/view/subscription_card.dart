import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/ist_time.dart';
import '../../../core/order_rules.dart';
import '../../../core/theme.dart';
import '../../../models/product.dart';
import '../../../models/subscription.dart';
import '../cubit/plans_cubit.dart';
import '../cutoff_text.dart';
import 'common.dart';
import 'plan_actions.dart';
import 'skip_flow.dart';

/// One subscription: what it is, what is pending (skips, pause, quantity
/// change) with Undo, and the actions.
class SubscriptionCard extends StatelessWidget {
  final Subscription sub;
  final Product? product;
  final PlansCubit cubit;
  const SubscriptionCard({super.key, required this.sub, required this.product, required this.cubit});

  static String frequencyText(Subscription s) {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    switch (s.frequency) {
      case Frequency.daily:
        return 'Every day';
      case Frequency.alternate:
        return 'Alternate days';
      case Frequency.weekdays:
        return [for (final d in ([...s.weekdays]..sort())) names[d - 1]].join(', ');
    }
  }

  Future<void> _undo(BuildContext context, Future<String?> Function() action, String done) async {
    final error = await action();
    if (context.mounted) showMsg(context, error ?? done);
  }

  @override
  Widget build(BuildContext context) {
    final state = cubit.state;
    final now = state.now;
    final today = IstTime.todayId(now);
    final settings = state.settings;
    final name = product?.title ?? 'Product';

    final skipped = [for (final d in sub.skippedDays) if (d.compareTo(today) > 0) d]..sort();
    final pauseActive = sub.pauseTo != null && sub.pauseTo!.compareTo(today) >= 0;
    final qtyPending = sub.newQty != null && sub.newQtyFrom != null && sub.newQtyFrom!.compareTo(today) > 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(
              '${sub.qty} per delivery  |  ${frequencyText(sub)}  |  from ${prettyDay(sub.startDay)}'
              '${product == null ? '' : '  |  ${rupees(product!.price * sub.qty)} each time'}',
              style: const TextStyle(color: AppColors.muted),
            ),
            if (pauseActive)
              _status(
                Icons.beach_access,
                'Paused ${prettyDay(sub.pauseFrom!)} to ${prettyDay(sub.pauseTo!)}',
                'Resume',
                () => _undo(context, () => cubit.resume(sub), 'Deliveries resume from ${prettyDay(firstEditableId(DateTime.now(), settings))}.'),
              ),
            for (final d in skipped)
              _status(
                Icons.event_busy,
                'Skipping ${prettyDay(d)}',
                OrderRules.canEditDay(now, IstTime.parseDay(d), settings) ? 'Undo' : null,
                () => _undo(context, () => cubit.unskipDay(sub, d), '${prettyDay(d)} is back on.'),
              ),
            if (qtyPending)
              _status(
                Icons.swap_vert,
                'Quantity changes to ${sub.newQty} from ${prettyDay(sub.newQtyFrom!)}',
                OrderRules.canEditDay(now, IstTime.parseDay(sub.newQtyFrom!), settings) ? 'Undo' : null,
                () => _undo(context, () => cubit.undoQtyChange(sub), 'Quantity change undone.'),
              ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.event_busy, size: 18),
                  label: const Text('Skip tomorrow'),
                  onPressed: () => skipTomorrowFlow(context, now: DateTime.now(), settings: settings, skip: (d) => cubit.skipDay(sub, d)),
                ),
                ActionChip(avatar: const Icon(Icons.beach_access, size: 18), label: const Text('Pause'), onPressed: () => pauseFlow(context, cubit, sub)),
                ActionChip(avatar: const Icon(Icons.swap_vert, size: 18), label: const Text('Change quantity'), onPressed: () => quantityFlow(context, cubit, sub)),
                ActionChip(
                  avatar: const Icon(Icons.close, size: 18, color: AppColors.red),
                  label: const Text('Cancel', style: TextStyle(color: AppColors.red)),
                  onPressed: () => cancelFlow(context, cubit, sub, name),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// A pending change with an optional Undo button.
  Widget _status(IconData icon, String text, String? actionLabel, VoidCallback onAction) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.only(left: 12),
      decoration: BoxDecoration(color: AppColors.goldLight, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.ink),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600))),
          if (actionLabel != null) TextButton(onPressed: onAction, child: Text(actionLabel)) else const SizedBox(height: 44),
        ],
      ),
    );
  }
}
