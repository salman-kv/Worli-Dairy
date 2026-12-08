import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../cubit/wallet_cubit.dart';
import '../text_helpers.dart';
import 'common.dart';
import 'entrance.dart';
import 'recharge_sheet.dart';
import 'statement_tile.dart';

/// "Recent activity" card: the all-activity / monthly switch, the month
/// picker with money in and out, and the ledger lines grouped by day.
class WalletActivityCard extends StatelessWidget {
  final WalletState state;
  const WalletActivityCard({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<WalletCubit>();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Recent activity', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: AppColors.ink)),
            const SizedBox(height: 14),
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: false, label: Text('All activity')),
                ButtonSegment(value: true, label: Text('Monthly statement')),
              ],
              selected: {state.monthly},
              onSelectionChanged: (s) => cubit.showMonthly(s.first),
            ),
            if (state.monthly) _monthHeader(context),
            const SizedBox(height: 8),
            FadeSwitch(
              switchKey: '${state.monthly}-${state.month}',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [if (state.visible.isEmpty) _empty(context) else ..._groups()],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _empty(BuildContext context) {
    return EmptyState(
      icon: Icons.receipt_long_outlined,
      title: state.monthly ? 'Nothing this month' : 'No activity yet',
      text: state.monthly
          ? 'Recharges, deliveries, offers and rewards for this month will show up here.'
          : 'Top-ups and payments show up here.',
      buttonLabel: state.monthly ? null : 'Add money',
      onPressed: () => showRechargeSheet(context),
    );
  }

  List<Widget> _groups() => [
        for (final g in state.groups) ...[
          Padding(
            padding: const EdgeInsets.only(top: 14, bottom: 4),
            child: Text(dayHeader(g.day, state.today), style: const TextStyle(color: AppColors.muted, fontSize: 14, fontWeight: FontWeight.w600)),
          ),
          for (final e in g.entries) StatementTile(entry: e, items: state.itemsFor(e)),
        ],
      ];

  /// Month picker with totals in and out.
  Widget _monthHeader(BuildContext context) {
    final cubit = context.read<WalletCubit>();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(onPressed: () => cubit.shiftMonth(-1), icon: const Icon(Icons.chevron_left)),
              Expanded(
                child: Text(DateFormat('MMMM yyyy').format(state.month),
                    textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.ink)),
              ),
              IconButton(onPressed: () => cubit.shiftMonth(1), icon: const Icon(Icons.chevron_right)),
            ],
          ),
          Row(
            children: [
              Expanded(child: _total('Money in', state.totalIn, AppColors.success, AppColors.successLight)),
              const SizedBox(width: 12),
              Expanded(child: _total('Money out', state.totalOut, AppColors.red, AppColors.redLight)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _total(String label, int amount, Color color, Color background) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 15)),
            Text(rupees(amount), style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: color)),
          ],
        ),
      );
}
