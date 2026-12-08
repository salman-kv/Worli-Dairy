import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../cubit/wallet_cubit.dart';
import 'common.dart';
import 'recharge_sheet.dart';
import 'statement_tile.dart';

/// Wallet tab: balance, recharge, and the statement (all activity or by month).
class WalletPage extends StatelessWidget {
  const WalletPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Wallet')),
      body: BlocBuilder<WalletCubit, WalletState>(
        builder: (context, state) {
          if (state.loading || state.error != null) return LoadingOrError(loading: state.loading, error: state.error);
          return _content(context, state);
        },
      ),
    );
  }

  Widget _content(BuildContext context, WalletState state) {
    final cubit = context.read<WalletCubit>();
    final entries = state.visible;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        _balanceCard(context, state),
        if (state.lowBalance) ...[
          const SizedBox(height: 12),
          LowBalanceBanner(daysCovered: state.daysCovered),
        ],
        if (state.totalSaved > 0) ...[
          const SizedBox(height: 12),
          InfoBanner(
            icon: Icons.savings_outlined,
            color: AppColors.gold,
            background: AppColors.goldLight,
            text: 'Offers and rewards have given you ${rupees(state.totalSaved)} so far.',
          ),
        ],
        const SizedBox(height: 16),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, icon: Icon(Icons.list_alt), label: Text('All activity')),
            ButtonSegment(value: true, icon: Icon(Icons.calendar_month), label: Text('Monthly statement')),
          ],
          selected: {state.monthly},
          onSelectionChanged: (s) => cubit.showMonthly(s.first),
        ),
        if (state.monthly) _monthHeader(context, state),
        const SizedBox(height: 8),
        if (entries.isEmpty)
          EmptyState(
            icon: Icons.receipt_long_outlined,
            title: state.monthly ? 'Nothing this month' : 'No activity yet',
            text: 'Recharges, deliveries, offers and rewards will show up here.',
          )
        else
          for (final e in entries) StatementTile(entry: e),
      ],
    );
  }

  Widget _balanceCard(BuildContext context, WalletState state) {
    return Card(
      color: AppColors.green,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Wallet balance', style: TextStyle(color: Colors.white70, fontSize: 15)),
            const SizedBox(height: 4),
            Text(rupees(state.balance), style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () => showRechargeSheet(context),
              style: FilledButton.styleFrom(backgroundColor: AppColors.gold, foregroundColor: AppColors.ink),
              icon: const Icon(Icons.add),
              label: const Text('Recharge'),
            ),
          ],
        ),
      ),
    );
  }

  /// Month picker with totals in and out.
  Widget _monthHeader(BuildContext context, WalletState state) {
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
                    textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              ),
              IconButton(onPressed: () => cubit.shiftMonth(1), icon: const Icon(Icons.chevron_right)),
            ],
          ),
          Row(
            children: [
              Expanded(child: _total('Money in', state.totalIn, AppColors.green, AppColors.greenLight)),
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
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(14)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: AppColors.muted)),
            Text(rupees(amount), style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color)),
          ],
        ),
      );
}
