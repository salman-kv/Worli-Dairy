import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/format.dart';
import '../../../../core/theme.dart';
import '../../cubit/subscription_wizard_cubit.dart';
import '../../cubit/wizard_options.dart';
import '../../cubit/wizard_state.dart';
import 'wizard_widgets.dart';

const _icons = [Icons.looks_one_outlined, Icons.calendar_view_month, Icons.workspace_premium_outlined];

/// Step 3: how long, with the price per bottle, the total and the saving.
class LengthStep extends StatelessWidget {
  final WizardState state;
  const LengthStep({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SubscriptionWizardCubit>();
    return StepLayout(
      title: 'For how long?',
      hint: 'Longer plans cost less per bottle.',
      child: Column(
        children: [
          for (final (i, len) in PlanLength.options.indexed) ...[
            _row(cubit, i, len),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  Widget _row(SubscriptionWizardCubit cubit, int index, PlanLength len) {
    final quote = state.quoteFor(len);
    return OptionRow(
      icon: _icons[index],
      title: len.title,
      subtitle: '${rupees(quote.unitPrice)} a bottle · ${rupees(quote.total)} total',
      selected: state.length?.days == len.days,
      onTap: () => pick(() => cubit.pickLength(len)),
      footer: Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          MiniTag('Save ${rupees(quote.save)}', color: AppColors.success, background: AppColors.successLight),
          if (len.bestValue) const MiniTag('Best value', color: AppColors.rust, background: AppColors.goldLight),
        ],
      ),
    );
  }
}
