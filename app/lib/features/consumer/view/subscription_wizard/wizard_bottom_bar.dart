import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/format.dart';
import '../../../../core/shimmer.dart';
import '../../../../core/theme.dart';
import '../../cubit/subscription_wizard_cubit.dart';
import '../../cubit/wizard_state.dart';
import 'summary_sentence.dart';

/// The bottom panel: the live sentence with Back and Next, and on the review
/// the total with the Subscribe button.
class WizardBottomBar extends StatelessWidget {
  final WizardState state;
  final bool busy;
  final VoidCallback onSubscribe;
  const WizardBottomBar({super.key, required this.state, required this.busy, required this.onSubscribe});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SubscriptionWizardCubit>();
    final review = state.step == WizardState.lastStep;
    return Container(
      padding: EdgeInsets.fromLTRB(16, 14, 16, 12 + MediaQuery.paddingOf(context).bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [BoxShadow(color: Color(0x1A111B50), blurRadius: 16, offset: Offset(0, -4))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!review) ...[
            SummarySentence(state: state),
            const SizedBox(height: 12),
          ],
          review ? _subscribeRow() : _navRow(context, cubit),
        ],
      ),
    );
  }

  Widget _navRow(BuildContext context, SubscriptionWizardCubit cubit) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () => state.step == 0 ? Navigator.of(context).maybePop() : cubit.back(),
            child: const Text('Back'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(child: FilledButton(onPressed: state.canContinue ? cubit.next : null, child: const Text('Next'))),
      ],
    );
  }

  Widget _subscribeRow() {
    return Row(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(rupees(state.quote?.total ?? 0), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.navy)),
            const Text('TOTAL', style: TextStyle(fontSize: 12, letterSpacing: 1, color: AppColors.muted)),
          ],
        ),
        const SizedBox(width: 16),
        Expanded(
          child: FilledButton(
            onPressed: busy ? null : onSubscribe,
            child: BusyLabel(busy: busy, label: 'Subscribe', busyLabel: 'Starting...'),
          ),
        ),
      ],
    );
  }
}
