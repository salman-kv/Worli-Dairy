import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/ist_time.dart';
import '../../../core/order_rules.dart';
import '../../../core/schedule_rules.dart';
import '../../../core/theme.dart';
import '../../../models/product.dart';
import '../../../models/subscription.dart';
import '../cubit/plans_cubit.dart';
import '../cutoff_text.dart';
import 'common.dart';
import 'orders_day_status.dart';
import 'plan_actions.dart';
import 'plans_card_parts.dart';
import 'skip_flow.dart';
import 'sub_status.dart';

/// One subscription: photo, name, quantity and frequency, a status chip, the
/// next delivery, pending changes with Undo, and the actions Skip tomorrow,
/// Pause, Change quantity and Cancel. A [past] plan is shown read-only.
class SubscriptionCard extends StatelessWidget {
  final Subscription sub;
  final Product? product;
  final PlansCubit cubit;
  final bool past;
  const SubscriptionCard({super.key, required this.sub, required this.product, required this.cubit, this.past = false});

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

    final cancelled = sub.cancelled; // still has a locked delivery to make (or ended)
    final skipped = [for (final d in sub.skippedDays) if (d.compareTo(today) > 0) d]..sort();
    final pauseActive = !cancelled && sub.pauseTo != null && sub.pauseTo!.compareTo(today) >= 0;
    final qtyPending = !cancelled && sub.newQty != null && sub.newQtyFrom != null && sub.newQtyFrom!.compareTo(today) > 0;
    final next = past || cancelled || pauseActive ? null : nextDeliveryDay(sub, now);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        // Status lines appear and disappear (pause, skip, undo), so the card resizes smoothly.
        child: AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PlanThumb(product: product),
                  const SizedBox(width: 14),
                  Expanded(child: _titleBlock(name, cancelled, pauseActive)),
                ],
              ),
              if (next != null) StatusRow(icon: Icons.local_shipping_outlined, text: 'Next delivery: ${prettyDay(next)}', color: AppColors.navy, background: AppColors.navyLight),
              if (!past) ..._pending(context, cancelled, pauseActive, qtyPending, skipped, now, settings, today),
              if (!past && !cancelled) ..._actions(context, pauseActive, name, now, settings),
            ],
          ),
        ),
      ),
    );
  }

  Widget _titleBlock(String name, bool cancelled, bool pauseActive) {
    final (label, color, background) = past
        ? ('Ended', AppColors.muted, AppColors.tile)
        : cancelled
            ? ('Ending', AppColors.red, AppColors.redLight)
            : pauseActive
                ? ('Paused', pausedBrown, AppColors.goldLight)
                : ('Active', AppColors.success, AppColors.successLight);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.ink)),
        const SizedBox(height: 2),
        Text('${sub.qty} per delivery, ${frequencyText(sub)}', style: const TextStyle(fontSize: 15, color: AppColors.muted)),
        if (product != null)
          Text('${rupees(ScheduleRules.unitPrice(product!.price, sub.planDiscountPct) * sub.qty)} each time', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.rust)),
        const SizedBox(height: 6),
        StatusChip(label: label, color: color, background: background),
      ],
    );
  }

  /// Status lines: ending, paused, skipped days and a waiting quantity change.
  List<Widget> _pending(BuildContext context, bool cancelled, bool pauseActive, bool qtyPending, List<String> skipped, DateTime now,
      DairySettings settings, String today) {
    return [
      if (cancelled)
        StatusRow(icon: Icons.event_available, text: 'Cancelled, last delivery ${prettyDay(sub.endDay!)}', color: AppColors.red, background: AppColors.redLight)
      else if (pauseActive)
        StatusRow(
          icon: Icons.beach_access,
          color: pausedBrown,
          text: sub.pauseFrom != null && sub.pauseFrom!.compareTo(today) > 0
              ? 'Pause from ${prettyDay(sub.pauseFrom!)} to ${prettyDay(sub.pauseTo!)}'
              : 'Paused until ${prettyDay(sub.pauseTo!)}',
        )
      else
        StatusRow(icon: Icons.check_circle_outline, text: deliveringText(sub), color: AppColors.success, background: AppColors.successLight),
      if (!cancelled && sub.endDay != null)
        StatusRow(icon: Icons.flag_outlined, text: 'Plan ends ${prettyDay(sub.endDay!)}', color: AppColors.navy, background: AppColors.navyLight),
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
      ],
    ];
  }

  /// Skip tomorrow and Pause (or Resume) as buttons; Change and Cancel as text buttons.
  List<Widget> _actions(BuildContext context, bool pauseActive, String name, DateTime now, DairySettings settings) {
    const height = Size.fromHeight(48);
    return [
      const SizedBox(height: 16),
      Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => skipTomorrowFlow(context, now: DateTime.now(), settings: settings, skip: (d) => cubit.skipDay(sub, d)),
              style: OutlinedButton.styleFrom(minimumSize: height),
              child: const Text('Skip tomorrow'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: pauseActive
                ? FilledButton(
                    onPressed: () => _run(context, () => cubit.resume(sub), 'Deliveries resume from ${prettyDay(firstEditableId(DateTime.now(), settings))}.'),
                    style: FilledButton.styleFrom(minimumSize: height),
                    child: const Text('Resume'),
                  )
                : OutlinedButton(onPressed: () => pauseFlow(context, cubit, sub), style: OutlinedButton.styleFrom(minimumSize: height), child: const Text('Pause')),
          ),
        ],
      ),
      const SizedBox(height: 4),
      Row(
        children: [
          Expanded(child: TextButton(onPressed: () => quantityFlow(context, cubit, sub), style: TextButton.styleFrom(minimumSize: const Size(0, 48)), child: const Text('Change'))),
          Expanded(
            child: TextButton(
              onPressed: () => cancelFlow(context, cubit, sub, name),
              style: TextButton.styleFrom(foregroundColor: AppColors.red, minimumSize: const Size(0, 48)),
              child: const Text('Cancel'),
            ),
          ),
        ],
      ),
    ];
  }
}
