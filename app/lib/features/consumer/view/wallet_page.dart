import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../cubit/wallet_cubit.dart';
import '../text_helpers.dart';
import 'common.dart';
import 'recharge_sheet.dart';
import 'statement_tile.dart';

/// Wallet tab: balance, recharge, and the statement (all activity or by month).
class WalletPage extends StatefulWidget {
  const WalletPage({super.key});

  @override
  State<WalletPage> createState() => _WalletPageState();
}

class _WalletPageState extends State<WalletPage> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// After a recharge, show the newest lines at the top.
  void _scrollToTop() {
    if (_scroll.hasClients) {
      _scroll.animateTo(0, duration: const Duration(milliseconds: 400), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Wallet')),
      body: BlocConsumer<WalletCubit, WalletState>(
        listenWhen: (before, after) => before.rechargeCount != after.rechargeCount,
        listener: (context, state) => _scrollToTop(),
        builder: (context, state) {
          if (state.loading || state.error != null) return LoadingOrError(loading: state.loading, error: state.error);
          return _content(context, state);
        },
      ),
    );
  }

  Widget _content(BuildContext context, WalletState state) {
    final cubit = context.read<WalletCubit>();
    return ListView(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        _balanceCard(context, state),
        if (state.lowBalance) ...[
          const SizedBox(height: 16),
          LowBalanceBanner(daysCovered: state.daysCovered),
        ],
        if (state.totalSaved > 0) ...[
          const SizedBox(height: 12),
          _savedChip(state.totalSaved),
        ],
        const SizedBox(height: 20),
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
        if (state.visible.isEmpty)
          EmptyState(
            icon: Icons.receipt_long_outlined,
            title: state.monthly ? 'Nothing this month' : 'No activity yet',
            text: state.monthly
                ? 'Recharges, deliveries, offers and rewards for this month will show up here.'
                : 'Add money to your wallet. Recharges, deliveries, offers and rewards will all show up here.',
            buttonLabel: state.monthly ? null : 'Recharge wallet',
            onPressed: () => showRechargeSheet(context),
          )
        else
          for (final g in state.groups) ...[
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 8, left: 4),
              child: Text(dayHeader(g.day, state.today), style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700)),
            ),
            for (final e in g.entries) StatementTile(entry: e, items: state.itemsFor(e)),
          ],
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
            if (state.daysCovered > 0)
              Text('Covers about ${state.daysCovered} ${state.daysCovered == 1 ? 'day' : 'days'} of milk',
                  style: const TextStyle(color: Colors.white70, fontSize: 14)),
            const SizedBox(height: 16),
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

  /// "You saved Rs X with offers and rewards so far."
  Widget _savedChip(int saved) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: AppColors.goldLight, borderRadius: BorderRadius.circular(24)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.savings_outlined, color: AppColors.gold, size: 20),
          const SizedBox(width: 8),
          Flexible(
            child: Text('You saved ${rupees(saved)} with offers and rewards so far',
                style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.ink)),
          ),
        ],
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
