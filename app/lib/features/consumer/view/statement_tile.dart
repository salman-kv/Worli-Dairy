import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../../../models/money.dart';
import '../cubit/statement_groups.dart';
import '../text_helpers.dart';

/// One line of the wallet statement: a friendly title, the time as a quiet
/// subtitle, and offer / reward / refund lines highlighted with a small tag.
class StatementTile extends StatelessWidget {
  final LedgerEntry entry;

  /// Product names for a delivery line, when we know them.
  final String? items;
  const StatementTile({super.key, required this.entry, this.items});

  static (IconData, Color) _style(LedgerType t) => switch (t) {
        LedgerType.recharge => (Icons.add_card, AppColors.green),
        LedgerType.delivery => (Icons.local_shipping_outlined, AppColors.red),
        LedgerType.offer => (Icons.local_offer, AppColors.gold),
        LedgerType.reward => (Icons.emoji_events, AppColors.gold),
        LedgerType.refund => (Icons.undo, AppColors.green),
        LedgerType.adjustment => (Icons.tune, AppColors.muted),
      };

  /// "Offer", "Reward" or "Refund" for the highlighted lines, otherwise null.
  String? get _tag => switch (entry.type) {
        LedgerType.offer => 'Offer',
        LedgerType.reward => 'Reward',
        LedgerType.refund => 'Refund',
        _ => null,
      };

  String get _title {
    final day = dayInNote(entry.note);
    final dayText = day == null ? '' : prettyDay(day);
    switch (entry.type) {
      case LedgerType.delivery:
        return items ?? 'Milk delivered';
      case LedgerType.offer:
        if (entry.note.startsWith('Offer:')) return entry.note.substring(6).trim();
        return day == null ? 'Offer saving' : 'Offer saving on your $dayText delivery';
      case LedgerType.refund:
        return day == null ? 'Refund' : 'Refund for your complaint on $dayText';
      case LedgerType.adjustment:
        return entry.note.startsWith('Admin:') ? 'Adjustment: ${entry.note.substring(6).trim()}' : entry.note;
      case LedgerType.recharge:
      case LedgerType.reward:
        return entry.note.isEmpty ? 'Wallet credit' : entry.note;
    }
  }

  /// The quiet line: the time, plus the delivery day for delivery lines.
  String get _subtitle {
    final time = timeOnly(entry.at);
    final day = dayInNote(entry.note);
    if (entry.type == LedgerType.delivery && day != null) return 'Delivered ${prettyDay(day)}  |  $time';
    return time;
  }

  @override
  Widget build(BuildContext context) {
    final (icon, color) = _style(entry.type);
    final isIn = entry.amount >= 0;
    final tag = _tag;
    final highlighted = tag != null && isIn;
    final background = entry.type == LedgerType.refund ? AppColors.greenLight : AppColors.goldLight;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: highlighted ? background : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: highlighted ? color.withValues(alpha: 0.5) : Colors.black12),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        leading: CircleAvatar(backgroundColor: color.withValues(alpha: 0.15), child: Icon(icon, color: color)),
        title: Row(
          children: [
            Flexible(
              child: Text(_title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
            if (tag != null) ...[
              const SizedBox(width: 8),
              _TagPill(text: tag, color: color),
            ],
          ],
        ),
        subtitle: Text(_subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
        trailing: Text(
          '${isIn ? '+' : '-'}${rupees(entry.amount.abs())}',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: isIn ? AppColors.green : AppColors.red),
        ),
      ),
    );
  }
}

/// A small rounded tag like "Offer".
class _TagPill extends StatelessWidget {
  final String text;
  final Color color;
  const _TagPill({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)),
      child: Text(text,
          style: TextStyle(color: color == AppColors.gold ? AppColors.ink : Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
    );
  }
}
