import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/format.dart';
import '../../../../core/ist_time.dart';
import '../../cubit/plans_cubit.dart';
import '../../cubit/subscription_wizard_cubit.dart';
import '../../cubit/wizard_state.dart';
import '../../cutoff_text.dart';
import 'start_calendar.dart';
import 'wizard_widgets.dart';

/// Step 4: pick the first delivery day. Days before the first editable day
/// are greyed out; the hint explains the nightly cutoff.
class StartStep extends StatelessWidget {
  final WizardState state;
  const StartStep({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final plans = context.watch<PlansCubit>().state;
    final start = state.startDay;
    final hint = start == null || start == state.firstDay
        ? appliesText(plans.now, plans.settings)
        : 'Your first delivery is on ${prettyDay(start)}.';
    return StepLayout(
      title: 'When should we start?',
      hint: hint,
      child: StartCalendar(
        firstDay: state.firstDay,
        today: IstTime.todayId(plans.now),
        selected: start,
        onPick: (day) => pick(() => context.read<SubscriptionWizardCubit>().pickStart(day)),
      ),
    );
  }
}
