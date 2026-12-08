import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../../../models/money.dart';

/// One line of the wallet statement, with a colour and icon for its type.
class StatementTile extends StatelessWidget {
  final LedgerEntry entry;
  const StatementTile({super.key, required this.entry});

  static (IconData, Color, String) _style(LedgerType t) => switch (t) {
        LedgerType.recharge => (Icons.add_card, AppColors.green, 'Recharge'),
        LedgerType.delivery => (Icons.local_shipping_outlined, AppColors.red, 'Delivery'),
        LedgerType.offer => (Icons.local_offer, AppColors.gold, 'Offer'),
        LedgerType.reward => (Icons.emoji_events, AppColors.gold, 'Reward'),
        LedgerType.refund => (Icons.undo, AppColors.green, 'Refund'),
        LedgerType.adjustment => (Icons.tune, AppColors.muted, 'Adjustment'),
      };

  @override
  Widget build(BuildContext context) {
    final (icon, color, label) = _style(entry.type);
    final isIn = entry.amount >= 0;
    final saving = entry.type == LedgerType.offer || entry.type == LedgerType.reward;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: CircleAvatar(backgroundColor: color.withValues(alpha: 0.15), child: Icon(icon, color: color)),
      title: Text(entry.note.isEmpty ? label : entry.note, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        saving && isIn ? '$label: you saved ${rupees(entry.amount)}  |  ${prettyTime(entry.at)}' : '$label  |  ${prettyTime(entry.at)}',
      ),
      trailing: Text(
        '${isIn ? '+' : '-'}${rupees(entry.amount.abs())}',
        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: isIn ? AppColors.green : AppColors.red),
      ),
    );
  }
}
