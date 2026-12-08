import 'package:flutter/material.dart';

import '../../../models/delivery.dart';
import 'rider_style.dart';

/// One stop on the route: number, customer, address, instructions, items and
/// the big action buttons. With [readOnly] (tomorrow's preview) it has no buttons.
class StopCard extends StatelessWidget {
  final int number;
  final Stop stop;
  final bool readOnly;
  final bool canDeliver; // window still open
  final String lockedText; // "Locked at 7:00 AM"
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
    this.lockedText = '',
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
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: scheme.primary,
              foregroundColor: scheme.onPrimary,
              child: Text('$number', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(stop.customerName, style: RiderText.title),
                const SizedBox(height: 2),
                Text(stop.address, style: RiderText.body.copyWith(color: scheme.onSurfaceVariant)),
              ]),
            ),
            if (reordering) _arrows(),
          ]),
          if (stop.instructions.isNotEmpty) ...[
            const SizedBox(height: 12),
            InfoStrip(icon: Icons.sticky_note_2, text: stop.instructions, color: RiderColors.warn),
          ],
          const SizedBox(height: 12),
          for (final l in stop.lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Text('${l.qty} x ${l.name}', style: RiderText.body.copyWith(fontSize: 20)),
            ),
          if (unsynced) ...[
            const SizedBox(height: 10),
            const InfoStrip(icon: Icons.cloud_upload, text: 'Waiting to sync', color: RiderColors.warn),
          ],
          if (!readOnly) ..._actions(context),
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

  List<Widget> _actions(BuildContext context) {
    final red = Theme.of(context).colorScheme.error;
    return [
      if (missed) ...[
        const SizedBox(height: 12),
        InfoStrip(icon: Icons.block, text: 'Not delivered: missed delivery window', color: red),
      ],
      const SizedBox(height: 14),
      OutlinedButton.icon(
        onPressed: onNavigate,
        icon: const Icon(Icons.navigation, size: 26),
        label: const Text('Navigate'),
      ),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(
          flex: 2,
          child: OutlinedButton(
            onPressed: saving ? null : onNotDelivered,
            style: OutlinedButton.styleFrom(foregroundColor: red, side: BorderSide(color: red, width: 1.5)),
            child: const Text('Not delivered', textAlign: TextAlign.center),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 3,
          child: FilledButton.icon(
            onPressed: saving || !canDeliver ? null : onDelivered,
            style: FilledButton.styleFrom(backgroundColor: RiderColors.done, foregroundColor: Colors.black),
            icon: saving
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 3))
                : const Icon(Icons.check, size: 28),
            label: const Text('Delivered'),
          ),
        ),
      ]),
      if (!canDeliver)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(lockedText, style: RiderText.small.copyWith(color: red)),
        ),
    ];
  }
}
