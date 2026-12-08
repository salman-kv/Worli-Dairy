import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/order_rules.dart';
import '../../../core/theme.dart';
import '../../../models/money.dart';
import '../cubit/home_cubit.dart';
import '../cutoff_text.dart';
import '../../../core/motion.dart';
import 'common.dart';

/// Tomorrow's items and total, with Skip and Add one more.
class TomorrowCard extends StatefulWidget {
  final HomeState state;
  final VoidCallback onSkip;
  final Future<void> Function() onAddOne;
  const TomorrowCard({super.key, required this.state, required this.onSkip, required this.onAddOne});

  @override
  State<TomorrowCard> createState() => _TomorrowCardState();
}

class _TomorrowCardState extends State<TomorrowCard> {
  bool _adding = false; // stops a double tap adding two bottles

  Future<void> _addOne() async {
    setState(() => _adding = true);
    await widget.onAddOne();
    if (mounted) setState(() => _adding = false);
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final lines = state.tomorrowLines;
    final locked = tomorrowLocked(state.now, state.settings);
    final onTrial = state.profile?.inTrial(state.tomorrow) ?? false;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Tomorrow, ${prettyDay(state.tomorrow)}',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.ink)),
                ),
                _statusPill(locked),
              ],
            ),
            const SizedBox(height: 12),
            if (lines.isEmpty)
              const Text('No delivery is scheduled for tomorrow (skipped, paused or not a delivery day).',
                  style: TextStyle(color: AppColors.muted, fontSize: 16, height: 1.4))
            else ...[
              for (final l in lines)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(child: Text('${l.qty} x ${l.name}', style: const TextStyle(fontSize: 17, color: AppColors.ink))),
                      Text(rupees(l.total), style: const TextStyle(fontSize: 17, color: AppColors.ink)),
                    ],
                  ),
                ),
              const Divider(height: 24),
              Row(
                children: [
                  const Expanded(child: Text('Total', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: AppColors.ink))),
                  CountUp(value: state.tomorrowTotal, format: rupees, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.rust)),
                ],
              ),
              if (onTrial)
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Text('Trial price applied', style: TextStyle(color: AppColors.success, fontSize: 15)),
                ),
              const SizedBox(height: 14),
              _notice(Icons.schedule, cutoffMessage(state.now, state.settings)),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: OutlinedButton(onPressed: widget.onSkip, child: const Text('Skip tomorrow'))),
                  const SizedBox(width: 10),
                  Expanded(child: FilledButton(onPressed: _adding ? null : _addOne, child: const Text('Add one more'))),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _statusPill(bool locked) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: locked ? AppColors.redLight : AppColors.successLight, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(locked ? Icons.lock_outline : Icons.edit_calendar_outlined, size: 16, color: locked ? AppColors.red : AppColors.success),
          const SizedBox(width: 6),
          Text(locked ? 'Locked' : 'Open for changes',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: locked ? AppColors.red : AppColors.success)),
        ],
      ),
    );
  }

  /// A cream rounded notice with a dark icon.
  Widget _notice(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.goldLight, borderRadius: BorderRadius.circular(16)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.ink, size: 22),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 15, height: 1.4, color: AppColors.ink))),
        ],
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
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: AppColors.tile, borderRadius: BorderRadius.circular(14)),
              child: const Icon(Icons.recycling, size: 28, color: AppColors.ink),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(due == 0 ? 'No empty bottles due' : '$due empty glass ${due == 1 ? 'bottle' : 'bottles'} due',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.ink)),
                  const SizedBox(height: 2),
                  Text(due == 0 ? 'Thank you for returning your bottles.' : 'Please hand them to your rider on the next delivery.',
                      style: const TextStyle(fontSize: 15, height: 1.35, color: AppColors.muted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The trial offer shown to a customer with no subscription yet.
String trialOfferText(Offer o) =>
    'New here? Pay just ${rupees(o.trialDayPrice)} a day for your first ${o.trialDays} days.';

/// Cutoff message box used on Plans: cream when open, red when locked.
class CutoffBanner extends StatelessWidget {
  final DateTime now;
  final DairySettings settings;
  const CutoffBanner({super.key, required this.now, required this.settings});

  @override
  Widget build(BuildContext context) {
    final locked = tomorrowLocked(now, settings);
    return InfoBanner(
      icon: locked ? Icons.lock_clock : Icons.schedule,
      color: locked ? AppColors.red : AppColors.ink,
      background: locked ? AppColors.redLight : AppColors.goldLight,
      text: cutoffMessage(now, settings),
    );
  }
}
