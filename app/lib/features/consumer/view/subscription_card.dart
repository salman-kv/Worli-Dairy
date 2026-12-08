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
import 'sub_status.dart';

/// One subscription: what it is, a short status line, pending changes with
/// Undo, two main buttons (Skip tomorrow, Pause) and a menu for the rest.
class SubscriptionCard extends StatelessWidget {
  final Subscription sub;
  final Product? product;
  final PlansCubit cubit;
  const SubscriptionCard({super.key, required this.sub, required this.product, required this.cubit});

  Future<void> _run(BuildContext context, Future<String?> Function() action, String done) async {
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

    final cancelled = sub.endDay != null; // still has a locked delivery to make
    final skipped = [for (final d in sub.skippedDays) if (d.compareTo(today) > 0) d]..sort();
    final pauseActive = !cancelled && sub.pauseTo != null && sub.pauseTo!.compareTo(today) >= 0;
    final qtyPending = !cancelled && sub.newQty != null && sub.newQtyFrom != null && sub.newQtyFrom!.compareTo(today) > 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(
                        '${sub.qty} per delivery  |  ${frequencyText(sub)}'
                        '${product == null ? '' : '  |  ${rupees(product!.price * sub.qty)} each time'}',
                        style: const TextStyle(color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                if (!cancelled) _menu(context, name),
              ],
            ),
            _mainStatus(context, cancelled, pauseActive, today),
            if (!cancelled) ...[
              for (final d in skipped)
                StatusRow(
                  icon: Icons.event_busy,
                  text: 'Skipping ${prettyDay(d)}',
                  actionLabel: OrderRules.canEditDay(now, IstTime.parseDay(d), settings) ? 'Undo' : null,
                  onAction: () => _run(context, () => cubit.unskipDay(sub, d), '${prettyDay(d)} is back on.'),
                ),
              if (qtyPending)
                StatusRow(
                  icon: Icons.swap_vert,
                  text: 'Quantity changes to ${sub.newQty} from ${prettyDay(sub.newQtyFrom!)}',
                  actionLabel: OrderRules.canEditDay(now, IstTime.parseDay(sub.newQtyFrom!), settings) ? 'Undo' : null,
                  onAction: () => _run(context, () => cubit.undoQtyChange(sub), 'Quantity change undone.'),
                ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => skipTomorrowFlow(context, now: DateTime.now(), settings: settings, skip: (d) => cubit.skipDay(sub, d)),
                      icon: const Icon(Icons.event_busy),
                      label: const Text('Skip tomorrow'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: pauseActive ? _resumeButton(context, settings) : _pauseButton(context)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// "Delivering daily", "Paused until ...", or "Ends ..." for a cancelled one.
  Widget _mainStatus(BuildContext context, bool cancelled, bool pauseActive, String today) {
    if (cancelled) {
      return StatusRow(
        icon: Icons.event_available,
        text: 'Ends ${prettyDay(sub.endDay!)}',
        color: AppColors.red,
        background: AppColors.redLight,
      );
    }
    if (pauseActive) {
      final upcoming = sub.pauseFrom != null && sub.pauseFrom!.compareTo(today) > 0;
      return StatusRow(
        icon: Icons.beach_access,
        text: upcoming ? 'Pause from ${prettyDay(sub.pauseFrom!)} to ${prettyDay(sub.pauseTo!)}' : 'Paused until ${prettyDay(sub.pauseTo!)}',
      );
    }
    return StatusRow(
      icon: Icons.check_circle_outline,
      text: deliveringText(sub),
      color: AppColors.green,
      background: AppColors.greenLight,
    );
  }

  Widget _pauseButton(BuildContext context) => OutlinedButton.icon(
        onPressed: () => pauseFlow(context, cubit, sub),
        icon: const Icon(Icons.beach_access),
        label: const Text('Pause'),
      );

  Widget _resumeButton(BuildContext context, DairySettings settings) => FilledButton.icon(
        onPressed: () => _run(context, () => cubit.resume(sub), 'Deliveries resume from ${prettyDay(firstEditableId(DateTime.now(), settings))}.'),
        icon: const Icon(Icons.play_arrow),
        label: const Text('Resume'),
      );

  /// The less common actions live in a "more" menu.
  Widget _menu(BuildContext context, String name) {
    return PopupMenuButton<String>(
      tooltip: 'More',
      icon: const Icon(Icons.more_vert),
      onSelected: (v) => v == 'qty' ? quantityFlow(context, cubit, sub) : cancelFlow(context, cubit, sub, name),
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'qty', child: ListTile(leading: Icon(Icons.swap_vert), title: Text('Change quantity'), contentPadding: EdgeInsets.zero)),
        PopupMenuItem(
          value: 'cancel',
          child: ListTile(
            leading: Icon(Icons.close, color: AppColors.red),
            title: Text('Cancel subscription', style: TextStyle(color: AppColors.red)),
            contentPadding: EdgeInsets.zero,
          ),
        ),
      ],
    );
  }
}
