import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../../../models/money.dart';
import '../cubit/statement_groups.dart';
import '../text_helpers.dart';

/// One line of the wallet statement: a friendly title, the time as a quiet
/// subtitle, and offer / reward / refund lines highlighted with a small tag.
/// Credits are green, delivery charges ink, other money out red.
class StatementTile extends StatelessWidget {
  final LedgerEntry entry;

  /// Product names for a delivery line, when we know them.
  final String? items;
  const StatementTile({super.key, required this.entry, this.items});

  static (IconData, Color) _style(LedgerType t) => switch (t) {
        LedgerType.recharge => (Icons.add_card, AppColors.success),
        LedgerType.delivery => (Icons.local_shipping_outlined, AppColors.ink),
        LedgerType.offer => (Icons.local_offer, AppColors.rust),
        LedgerType.reward => (Icons.emoji_events, AppColors.rust),
        LedgerType.refund => (Icons.undo, AppColors.success),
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
    final amountColor = isIn ? AppColors.success : (entry.type == LedgerType.delivery ? AppColors.ink : AppColors.red);

    return Container(
      margin: EdgeInsets.symmetric(vertical: highlighted ? 4 : 0),
      padding: EdgeInsets.symmetric(horizontal: highlighted ? 12 : 0, vertical: 12),
      decoration: highlighted
          ? BoxDecoration(color: AppColors.goldLight, borderRadius: BorderRadius.circular(16))
          : const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.line))),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: highlighted ? Colors.white : AppColors.tile, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(_title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: AppColors.ink)),
                    ),
                    if (tag != null) ...[
                      const SizedBox(width: 8),
                      _TagPill(text: tag, color: color),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(_subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 14)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '${isIn ? '+' : '-'}${rupees(entry.amount.abs())}',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: amountColor),
          ),
        ],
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
      child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
    );
  }
}
