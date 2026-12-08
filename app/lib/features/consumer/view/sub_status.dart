import 'package:flutter/material.dart';

import '../../../core/frequency_text.dart';
import '../../../core/theme.dart';
import '../../../models/subscription.dart';

/// "Every day", "Every 3 days", "Weekends" or "Mon, Wed, Fri".
String frequencyText(Subscription s) => capitalised(frequencyLabel(s));

/// The normal status line of a running subscription.
String deliveringText(Subscription s) =>
    s.frequency == Frequency.daily ? 'Delivering daily' : 'Delivering ${frequencyLabel(s)}';

/// A short status line on a subscription card, with an optional button (like Undo).
class StatusRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  final Color background;
  final String? actionLabel;
  final VoidCallback? onAction;

  const StatusRow({
    super.key,
    required this.icon,
    required this.text,
    this.color = AppColors.ink,
    this.background = AppColors.goldLight,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: EdgeInsets.fromLTRB(12, 0, actionLabel == null ? 12 : 4, 0),
      constraints: const BoxConstraints(minHeight: 48),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: TextStyle(fontWeight: FontWeight.w600, color: color))),
          if (actionLabel != null) TextButton(onPressed: onAction, style: TextButton.styleFrom(minimumSize: const Size(56, 48)), child: Text(actionLabel!)),
        ],
      ),
    );
  }
}
