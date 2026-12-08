import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/order_rules.dart';
import '../../../core/streak_rules.dart';
import '../../../core/theme.dart';
import '../../../models/delivery.dart';
import '../../../models/money.dart';
import '../cubit/home_cubit.dart';
import '../cutoff_text.dart';
import 'common.dart';

/// "Your milk was delivered" notice for today.
class DeliveredCard extends StatelessWidget {
  final Delivery delivery;
  final VoidCallback onDismiss;
  const DeliveredCard({super.key, required this.delivery, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final when = delivery.serverAt ?? delivery.clientAt;
    final items = delivery.lines.map((l) => '${l.qty} x ${l.name}').join(', ');
    return InfoBanner(
      icon: Icons.check_circle,
      text: 'Delivered${when == null ? '' : ' at ${prettyTime(when)}'}. $items',
      actionLabel: 'Got it',
      onAction: onDismiss,
    );
  }
}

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
                  label: Text(locked ? 'Locked' : 'Open'),
                  visualDensity: VisualDensity.compact,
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
              if (locked)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('This order is packed. Changes now apply from the day after tomorrow.',
                      style: TextStyle(color: AppColors.muted)),
                ),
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

/// Delivery streak with progress to the next milestone and Claim buttons.
class StreakCard extends StatelessWidget {
  final HomeState state;
  final Future<void> Function(int milestone) onClaim;
  const StreakCard({super.key, required this.state, required this.onClaim});

  @override
  Widget build(BuildContext context) {
    final streak = state.streak;
    final next = StreakRules.next(streak);
    final claimed = state.claimed;
    return Card(
      color: AppColors.goldLight,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.local_fire_department, color: AppColors.gold, size: 34),
                const SizedBox(width: 8),
                Text('$streak', style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800)),
                const SizedBox(width: 8),
                const Expanded(child: Text('delivery streak', style: TextStyle(fontSize: 16))),
              ],
            ),
            const SizedBox(height: 10),
            if (next != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: (streak / next).clamp(0, 1).toDouble(),
                  minHeight: 10,
                  backgroundColor: Colors.white,
                  color: AppColors.gold,
                ),
              ),
              const SizedBox(height: 6),
              Text('${next - streak} more ${next - streak == 1 ? 'delivery' : 'deliveries'} to the $next-day reward '
                  '(${rupees(StreakRules.milestones[next]!)})'),
            ] else
              const Text('You have reached every milestone. Wonderful!'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                for (final m in StreakRules.milestones.keys)
                  Chip(
                    avatar: Icon(claimed.contains(m) ? Icons.emoji_events : Icons.emoji_events_outlined, size: 18,
                        color: claimed.contains(m) ? AppColors.gold : AppColors.muted),
                    label: Text('$m days'),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            for (final m in state.unclaimed)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: FilledButton.icon(
                  onPressed: () => onClaim(m),
                  icon: const Icon(Icons.card_giftcard),
                  label: Text('Claim ${rupees(StreakRules.milestones[m]!)} reward ($m-day streak)'),
                ),
              ),
            const SizedBox(height: 8),
            const Text('A vacation pause keeps your streak safe. Only a failed payment resets it.',
                style: TextStyle(color: AppColors.muted, fontSize: 13)),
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

/// Offers that are live today, scrolling sideways.
class OffersStrip extends StatelessWidget {
  final List<Offer> offers;
  const OffersStrip({super.key, required this.offers});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 132,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: offers.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final o = offers[i];
          return Container(
            width: 250,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.green, borderRadius: BorderRadius.circular(16)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.local_offer, color: AppColors.gold),
                const SizedBox(height: 6),
                Text(o.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 4),
                Expanded(child: Text(o.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70))),
                Text('Until ${prettyDay(o.endDay)}', style: const TextStyle(color: AppColors.gold, fontSize: 12)),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// The trial offer shown to a customer with no subscription yet.
String trialOfferText(Offer o) => '${o.name}: first ${o.trialDays} days at ${rupees(o.trialDayPrice)} a day';

/// Cutoff message box used on Home and Plans.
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
