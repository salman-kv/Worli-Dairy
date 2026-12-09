import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../../../models/delivery.dart';
import 'rider_style.dart';
import 'stop_actions.dart';

/// One open stop: number, customer, address, a cream instruction box, the
/// items and the action buttons. The first open stop is marked "Next stop".
/// With [readOnly] (tomorrow's preview) it has no buttons.
class StopCard extends StatelessWidget {
  final int number;
  final Stop stop;
  final bool readOnly;
  final bool isNext;
  final bool saving;
  final bool unsynced;
  final bool reordering;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;
  final VoidCallback? onNavigate;
  final VoidCallback? onCall;
  final VoidCallback? onDelivered;
  final VoidCallback? onNotDelivered;

  const StopCard({
    super.key,
    required this.number,
    required this.stop,
    this.readOnly = false,
    this.isNext = false,
    this.saving = false,
    this.unsynced = false,
    this.reordering = false,
    this.onMoveUp,
    this.onMoveDown,
    this.onNavigate,
    this.onCall,
    this.onDelivered,
    this.onNotDelivered,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: isNext ? AppColors.navy : AppColors.line, width: isNext ? 2 : 1),
      ),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 250),
        alignment: Alignment.topCenter,
        curve: Curves.easeOutCubic,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isNext && !readOnly) ...[
                const Pill(icon: Icons.near_me, text: 'Next stop', color: Colors.white, background: AppColors.navy),
                const SizedBox(height: 12),
              ],
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _NumberBadge(number: number),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(stop.customerName, style: RiderText.title.copyWith(fontSize: 22), maxLines: 2, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Text(
                      stop.address,
                      style: RiderText.small.copyWith(color: AppColors.muted, height: 1.3),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ]),
                ),
                const SizedBox(width: 8),
                if (reordering && !readOnly)
                  _arrows()
                else
                  Text(rupees(stop.total), style: RiderText.body.copyWith(color: AppColors.rust, fontWeight: FontWeight.w700)),
              ]),
              if (stop.instructions.isNotEmpty) ...[
                const SizedBox(height: 12),
                InfoStrip(icon: Icons.sticky_note_2_outlined, text: stop.instructions),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [for (final l in stop.lines) _ItemChip(text: '${l.qty} x ${l.name}')],
              ),
              if (unsynced) ...[
                const SizedBox(height: 12),
                const InfoStrip(icon: Icons.cloud_upload_outlined, text: 'Saved on this phone, waiting to sync', trailing: PulsingDot()),
              ],
              if (!readOnly)
                StopActions(
                  saving: saving,
                  onNavigate: onNavigate,
                  onCall: onCall,
                  onDelivered: onDelivered,
                  onNotDelivered: onNotDelivered,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _arrows() => Column(children: [
        IconButton.filledTonal(
          style: IconButton.styleFrom(backgroundColor: AppColors.navyLight, foregroundColor: AppColors.navy),
          onPressed: onMoveUp,
          tooltip: 'Move up',
          iconSize: 28,
          constraints: const BoxConstraints.tightFor(width: 52, height: 52),
          icon: const Icon(Icons.keyboard_arrow_up),
        ),
        const SizedBox(height: 6),
        IconButton.filledTonal(
          style: IconButton.styleFrom(backgroundColor: AppColors.navyLight, foregroundColor: AppColors.navy),
          onPressed: onMoveDown,
          tooltip: 'Move down',
          iconSize: 28,
          constraints: const BoxConstraints.tightFor(width: 52, height: 52),
          icon: const Icon(Icons.keyboard_arrow_down),
        ),
      ]);
}

/// The stop number in a navy circle.
class _NumberBadge extends StatelessWidget {
  final int number;
  const _NumberBadge({required this.number});

  @override
  Widget build(BuildContext context) => Container(
        width: 42,
        height: 42,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(colors: [AppColors.navy, AppColors.navyDeep], begin: Alignment.topLeft, end: Alignment.bottomRight),
        ),
        child: Text('$number', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
      );
}

/// A compact "2 x Cow Milk 500 ml" chip.
class _ItemChip extends StatelessWidget {
  final String text;
  const _ItemChip({required this.text});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: AppColors.navyLight, borderRadius: BorderRadius.circular(12)),
        child: Text(text, style: RiderText.small.copyWith(color: AppColors.navy, fontWeight: FontWeight.w600)),
      );
}
