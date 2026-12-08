import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../models/subscription.dart';

/// "Every day", "Alternate days" or "Mon, Wed, Fri".
String frequencyText(Subscription s) {
  const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  switch (s.frequency) {
    case Frequency.daily:
      return 'Every day';
    case Frequency.alternate:
      return 'Alternate days';
    case Frequency.weekdays:
      return [for (final d in ([...s.weekdays]..sort())) names[d - 1]].join(', ');
  }
}

/// The normal status line of a running subscription.
String deliveringText(Subscription s) {
  switch (s.frequency) {
    case Frequency.daily:
      return 'Delivering daily';
    case Frequency.alternate:
      return 'Delivering on alternate days';
    case Frequency.weekdays:
      return 'Delivering ${frequencyText(s)}';
  }
}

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
