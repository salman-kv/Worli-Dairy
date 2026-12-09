import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/brand.dart';
import '../../consumer/view/entrance.dart';
import '../../../core/shimmer.dart';
import '../../../core/theme.dart';
import '../../consumer/view/common.dart';
import '../cubit/rider_cubit.dart';
import '../cubit/rider_state.dart';
import 'load_summary_card.dart';
import 'rider_style.dart';
import 'stop_card.dart';

/// The Tomorrow tab: tomorrow's planned stops, read only, so a reviewer can
/// see a customer's skip drop a stop from the route straight away.
class TomorrowTab extends StatelessWidget {
  const TomorrowTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: titleBar('Tomorrow'),
      body: BlocBuilder<RiderCubit, RiderState>(
        buildWhen: (a, b) =>
            a.tomorrowStops != b.tomorrowStops || a.tomorrowLoaded != b.tomorrowLoaded || a.now != b.now || a.settings != b.settings,
        builder: (context, state) => LoadSwitcher(
          loading: !state.tomorrowLoaded,
          skeleton: const RouteSkeleton(),
          builder: (context) => _content(context, state),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, RiderState state) {
    final stops = state.tomorrowStops;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
      children: [
        enter(
          0,
          InfoBanner(
            icon: state.tomorrowEditable ? Icons.edit_calendar : Icons.lock_outline,
            color: state.tomorrowEditable ? AppColors.rust : AppColors.navy,
            background: state.tomorrowEditable ? AppColors.goldLight : AppColors.navyLight,
            text: state.tomorrowText,
          ),
        ),
        const SizedBox(height: 14),
        if (stops.isEmpty)
          enter(1, const Card(child: CowEmpty(title: 'No stops yet', text: 'Nothing is planned on your route for tomorrow.')))
        else ...[
          enter(1, LoadSummaryCard(stops: stops)),
          const SizedBox(height: 14),
          for (var i = 0; i < stops.length; i++) ...[
            enter(i + 2, StopCard(number: i + 1, stop: stops[i], readOnly: true)),
            const SizedBox(height: 14),
          ],
        ],
      ],
    );
  }
}
