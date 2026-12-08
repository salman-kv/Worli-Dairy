import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/order_rules.dart';
import '../../../core/theme.dart';
import '../../../models/money.dart';
import '../cubit/home_cubit.dart';
import '../cutoff_text.dart';
import 'common.dart';

/// Tomorrow's items and total, with Skip and Add one more.
class TomorrowCard extends StatelessWidget {
  final HomeState state;
  final VoidCallback onSkip;
  final VoidCallback onAddOne;
  const TomorrowCard({super.key, required this.state, required this.onSkip, required this.onAddOne});

  @override
  Widget build(BuildContext context) {
    final lines = state.tomorrowLines;
    final locked = tomorrowLocked(state.now, state.settings);
    final onTrial = state.profile?.inTrial(state.tomorrow) ?? false;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Tomorrow, ${prettyDay(state.tomorrow)}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                ),
                Chip(
                  avatar: Icon(locked ? Icons.lock_outline : Icons.edit_calendar_outlined, size: 16),
                  label: Text(locked ? 'Locked' : 'Open for changes'),
                  visualDensity: VisualDensity.compact,
                  backgroundColor: locked ? AppColors.redLight : AppColors.greenLight,
                  side: BorderSide.none,
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (lines.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('No delivery is scheduled for tomorrow (skipped, paused or not a delivery day).',
                    style: TextStyle(color: AppColors.muted, fontSize: 15)),
              )
            else ...[
              for (final l in lines)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(child: Text('${l.qty} x ${l.name}', style: const TextStyle(fontSize: 16))),
                      Text(rupees(l.total), style: const TextStyle(fontSize: 16)),
                    ],
                  ),
                ),
              const Divider(height: 20),
              Row(
                children: [
                  const Expanded(child: Text('Total', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
                  Text(rupees(state.tomorrowTotal), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.green)),
                ],
              ),
              if (onTrial)
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Text('Trial price applied', style: TextStyle(color: AppColors.green)),
                ),
              const SizedBox(height: 12),
              Text(cutoffMessage(state.now, state.settings), style: const TextStyle(color: AppColors.muted, fontSize: 14, height: 1.35)),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: OutlinedButton.icon(onPressed: onSkip, icon: const Icon(Icons.event_busy), label: const Text('Skip tomorrow'))),
                  const SizedBox(width: 10),
                  Expanded(child: FilledButton.icon(onPressed: onAddOne, icon: const Icon(Icons.add), label: const Text('Add one more'))),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Empty glass bottles the customer still has to hand back.
class BottlesCard extends StatelessWidget {
  final int due;
  const BottlesCard({super.key, required this.due});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const CircleAvatar(backgroundColor: AppColors.greenLight, child: Icon(Icons.recycling, color: AppColors.green)),
        title: Text(due == 0 ? 'No empty bottles due' : '$due empty glass ${due == 1 ? 'bottle' : 'bottles'} due'),
        subtitle: Text(due == 0 ? 'Thank you for returning your bottles.' : 'Please hand them to your rider on the next delivery.'),
      ),
    );
  }
}

/// The trial offer shown to a customer with no subscription yet.
String trialOfferText(Offer o) =>
    'New here? Pay just ${rupees(o.trialDayPrice)} a day for your first ${o.trialDays} days.';

/// Cutoff message box used on Plans.
class CutoffBanner extends StatelessWidget {
  final DateTime now;
  final DairySettings settings;
  const CutoffBanner({super.key, required this.now, required this.settings});

  @override
  Widget build(BuildContext context) {
    final locked = tomorrowLocked(now, settings);
    return InfoBanner(
      icon: locked ? Icons.lock_clock : Icons.schedule,
      color: locked ? AppColors.red : AppColors.green,
      background: locked ? AppColors.redLight : AppColors.greenLight,
      text: cutoffMessage(now, settings),
    );
  }
}
