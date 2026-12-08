import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/motion.dart';
import '../cubit/rider_cubit.dart';
import '../cubit/rider_state.dart';
import 'empty_message.dart';
import 'load_summary_card.dart';
import 'route_header.dart';
import 'stop_card.dart';
import 'rider_style.dart';
import 'today_list.dart';

/// The body of the rider screen: sticky header, then today's route or tomorrow's preview.
class RouteView extends StatelessWidget {
  const RouteView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RiderCubit, RiderState>(builder: (context, state) {
      final cubit = context.read<RiderCubit>();
      final loaded = state.showTomorrow ? state.tomorrowLoaded : state.loaded;
      return Column(children: [
        RouteHeader(state: state, onSelectTomorrow: cubit.selectTomorrow),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: state.error != null && state.stops.isEmpty && !state.showTomorrow
                ? EmptyMessage(key: const ValueKey('error'), icon: Icons.error_outline, text: state.error!)
                : !loaded
                    ? const _RouteSkeleton(key: ValueKey('loading'))
                    : state.showTomorrow
                        ? _TomorrowList(key: const ValueKey('tomorrow'), state: state)
                        : TodayList(key: const ValueKey('today'), state: state),
          ),
        ),
      ]);
    });
  }
}

/// Grey pulsing cards shown while the route loads, instead of a bare spinner.
class _RouteSkeleton extends StatelessWidget {
  const _RouteSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 32),
      children: const [
        SkeletonBox(height: 60),
        SizedBox(height: 12),
        SkeletonBox(height: 220),
        SizedBox(height: 12),
        SkeletonBox(height: 220),
      ],
    );
  }
}

/// Tomorrow's planned stops: read only, so a reviewer can see a skip drop a stop.
class _TomorrowList extends StatelessWidget {
  final RiderState state;
  const _TomorrowList({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    if (state.tomorrowStops.isEmpty) {
      return EmptyMessage(
        icon: Icons.event_available,
        text: 'No stops planned for tomorrow yet.',
        subtitle: state.tomorrowText,
      );
    }
    return ListView(padding: const EdgeInsets.fromLTRB(12, 0, 12, 32), children: [
      LoadSummaryCard(stops: state.tomorrowStops),
      const SizedBox(height: 12),
      for (var i = 0; i < state.tomorrowStops.length; i++) ...[
        FadeSlideIn(
          delay: Duration(milliseconds: 60 * (i > 6 ? 6 : i)),
          child: StopCard(number: i + 1, stop: state.tomorrowStops[i], readOnly: true),
        ),
        const SizedBox(height: 12),
      ],
    ]);
  }
}
