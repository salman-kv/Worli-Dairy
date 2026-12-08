import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme.dart';
import '../../cubit/subscription_wizard_cubit.dart';
import '../../cubit/wizard_options.dart';
import '../../cubit/wizard_state.dart';
import '../shop_subscription_parts.dart';
import 'wizard_widgets.dart';

const _icons = {
  Cadence.everyDay: Icons.today,
  Cadence.weekdays: Icons.work_outline,
  Cadence.weekends: Icons.weekend_outlined,
  Cadence.every2: Icons.looks_two_outlined,
  Cadence.every3: Icons.looks_3_outlined,
  Cadence.every4: Icons.looks_4_outlined,
  Cadence.custom: Icons.tune,
};

/// Step 1: how often. "Custom plan" opens a row of weekday buttons.
class FrequencyStep extends StatelessWidget {
  final WizardState state;
  const FrequencyStep({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SubscriptionWizardCubit>();
    return StepLayout(
      title: 'How often?',
      hint: 'You can change this anytime.',
      child: Column(
        children: [
          for (final c in Cadence.values) ...[
            OptionRow(
              icon: _icons[c]!,
              title: c.title,
              subtitle: c.hint,
              selected: state.cadence == c,
              onTap: () => pick(() => cubit.pickCadence(c)),
              below: c == Cadence.custom && state.cadence == c ? _dayPicker(cubit) : null,
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  Widget _dayPicker(SubscriptionWizardCubit cubit) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WeekdayPills(selected: state.customDays.toSet(), onToggle: (d, _) => pick(() => cubit.toggleDay(d))),
          if (state.customDays.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Pick at least one weekday.', style: TextStyle(color: AppColors.red, fontSize: 14)),
            ),
        ],
      ),
    );
  }
}
