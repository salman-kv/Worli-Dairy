import 'package:flutter/material.dart';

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
        Text('Why?', style: RiderText.body.copyWith(color: RiderColors.calm)),
        const SizedBox(height: 14),
        for (final reason in NotDeliveredReason.riderChoices) ...[
          FilledButton.tonal(
            onPressed: () => Navigator.pop(context, reason),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(64),
              backgroundColor: RiderColors.raised,
              foregroundColor: Colors.white,
              textStyle: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
            ),
            child: Text(reason),
          ),
          const SizedBox(height: 10),
        ],
        TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(minimumSize: const Size.fromHeight(56), textStyle: RiderText.body),
          child: const Text('Cancel'),
        ),
      ]),
    ),
  );
}
