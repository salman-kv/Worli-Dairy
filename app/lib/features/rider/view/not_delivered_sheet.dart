import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../models/delivery.dart';
import 'rider_style.dart';

/// Bottom sheet with the three reasons a rider can give. One tap picks one.
/// Returns the reason, or null if the rider cancelled.
Future<String?> showNotDeliveredSheet(BuildContext context, Stop stop) {
  return showModalBottomSheet<String>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Not delivered: ${stop.customerName}', style: RiderText.title),
        const SizedBox(height: 4),
        Text('Why? The customer is not charged.', style: RiderText.small.copyWith(color: AppColors.muted)),
        const SizedBox(height: 14),
        for (final reason in NotDeliveredReason.riderChoices) ...[
          _ReasonTile(reason: reason, onTap: () => Navigator.pop(context, reason)),
          const SizedBox(height: 10),
        ],
        TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(minimumSize: const Size.fromHeight(52), textStyle: RiderText.body),
          child: const Text('Cancel'),
        ),
      ]),
    ),
  );
}

class _ReasonTile extends StatelessWidget {
  final String reason;
  final VoidCallback onTap;
  const _ReasonTile({required this.reason, required this.onTap});

  static IconData _icon(String reason) => switch (reason) {
        NotDeliveredReason.customerUnavailable => Icons.person_off_outlined,
        NotDeliveredReason.gateLocked => Icons.lock_outline,
        NotDeliveredReason.addressNotFound => Icons.wrong_location_outlined,
        _ => Icons.block,
      };

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.tile,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(children: [
              Icon(_icon(reason), size: 26, color: AppColors.navy),
              const SizedBox(width: 16),
              Expanded(child: Text(reason, style: RiderText.body.copyWith(fontWeight: FontWeight.w600))),
              const Icon(Icons.chevron_right, color: AppColors.muted),
            ]),
          ),
        ),
      ),
    );
  }
}
