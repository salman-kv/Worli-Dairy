import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../models/delivery.dart';
import 'rider_style.dart';
import 'stop_actions.dart';

/// One stop on the route: stop number and total, customer, address, a bold
/// instruction strip, the items and the action buttons. With [readOnly]
/// (tomorrow's preview) it has no buttons.
class StopCard extends StatelessWidget {
  final int number;
  final Stop stop;
  final bool readOnly;
  final bool canDeliver; // window still open
  final bool missed; // window closed and not marked: shown as not delivered
  final bool saving;
  final bool unsynced;
  final bool reordering;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;
  final VoidCallback? onNavigate;
  final VoidCallback? onDelivered;
  final VoidCallback? onNotDelivered;

  const StopCard({
    super.key,
    required this.number,
    required this.stop,
    this.readOnly = false,
    this.canDeliver = true,
    this.missed = false,
    this.saving = false,
    this.unsynced = false,
    this.reordering = false,
    this.onMoveUp,
    this.onMoveDown,
    this.onNavigate,
    this.onDelivered,
    this.onNotDelivered,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('Stop $number', style: RiderText.small.copyWith(color: scheme.primary, fontWeight: FontWeight.w800)),
            const Spacer(),
            Text(rupees(stop.total), style: RiderText.tiny.copyWith(color: scheme.onSurfaceVariant)),
          ]),
          const SizedBox(height: 4),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(stop.customerName, style: RiderText.title.copyWith(fontSize: 26), maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(stop.address, style: RiderText.body.copyWith(color: scheme.onSurfaceVariant), maxLines: 3, overflow: TextOverflow.ellipsis),
              ]),
            ),
            if (reordering) _arrows(),
          ]),
          if (stop.instructions.isNotEmpty) ...[
            const SizedBox(height: 10),
            InfoStrip(icon: Icons.sticky_note_2, text: stop.instructions, color: RiderColors.warn, filled: true),
          ],
          const SizedBox(height: 10),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final l in stop.lines) _ItemChip(text: '${l.qty} x ${l.name}'),
          ]),
          if (unsynced) ...[
            const SizedBox(height: 10),
            const InfoStrip(icon: Icons.cloud_upload, text: 'Waiting to sync', color: RiderColors.warn),
          ],
          if (!readOnly)
            StopActions(
              canDeliver: canDeliver,
              missed: missed,
              saving: saving,
              onNavigate: onNavigate,
              onDelivered: onDelivered,
              onNotDelivered: onNotDelivered,
            ),
        ]),
      ),
    );
  }

  Widget _arrows() => Column(children: [
        IconButton.filledTonal(
          onPressed: onMoveUp,
          iconSize: 30,
          constraints: const BoxConstraints.tightFor(width: 56, height: 56),
          icon: const Icon(Icons.keyboard_arrow_up),
        ),
        const SizedBox(height: 6),
        IconButton.filledTonal(
          onPressed: onMoveDown,
          iconSize: 30,
          constraints: const BoxConstraints.tightFor(width: 56, height: 56),
          icon: const Icon(Icons.keyboard_arrow_down),
        ),
      ]);
}

/// A compact "2 x Cow Milk 500 ml" chip.
class _ItemChip extends StatelessWidget {
  final String text;
  const _ItemChip({required this.text});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(text, style: RiderText.body),
      );
}
