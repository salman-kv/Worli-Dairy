import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/brand.dart';
import '../../../core/motion.dart';
import '../../../core/shimmer.dart';
import '../../../models/delivery.dart';
import '../../consumer/view/common.dart';
import '../../consumer/view/entrance.dart';
import '../cubit/rider_cubit.dart';
import '../cubit/rider_state.dart';
import 'deliver_sheet.dart';
import 'done_section.dart';
import 'load_summary_card.dart';
import 'not_delivered_sheet.dart';
import 'rider_links.dart';
import 'rider_style.dart';
import 'route_cards.dart';
import 'stop_card.dart';

/// The Route tab: today's route. A header, the navy progress card, the load
/// bar, then the open stops (or the missed ones after the lockout) and the
/// Done group.
class RouteTab extends StatelessWidget {
  final String name;
  final VoidCallback onOpenAccount;
  const RouteTab({super.key, required this.name, required this.onOpenAccount});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<RiderCubit, RiderState>(
          builder: (context, state) {
            final hasError = state.error != null && state.stops.isEmpty;
            return LoadSwitcher(
              loading: !hasError && !state.loaded,
              skeleton: const RouteSkeleton(),
              builder: (context) => hasError ? _error(context, state) : _content(context, state),
            );
          },
        ),
      ),
    );
  }

  Widget _error(BuildContext context, RiderState state) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                LoadingOrError(loading: false, error: state.error),
                FilledButton.icon(
                  onPressed: context.read<RiderCubit>().retry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Try again'),
                ),
              ]),
            ),
          ),
        ),
      );

  Widget _content(BuildContext context, RiderState state) {
    final cubit = context.read<RiderCubit>();
    final open = state.openStops;
    final windowOpen = state.windowOpen;
    // Before the lockout the open stops are the work; after it they are missed.
    final actionable = windowOpen ? open : <Stop>[];
    final missed = windowOpen ? <Stop>[] : open;

    var step = 0;
    Widget card(Widget child) => Padding(padding: const EdgeInsets.only(bottom: 14), child: enter(step++, child));

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
      children: [
        card(RiderHeader(name: name, day: state.day, onAvatarTap: onOpenAccount)),
        card(ProgressCard(state: state)),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          alignment: Alignment.topCenter,
          child: state.unsyncedIds.isEmpty
              ? const SizedBox(width: double.infinity)
              : Padding(padding: const EdgeInsets.only(bottom: 14), child: OfflineBar(count: state.unsyncedIds.length)),
        ),
        if (state.stops.isEmpty)
          card(const Card(
            child: CowEmpty(title: 'No stops today', text: 'Nothing is assigned to your route today. Enjoy the morning.'),
          ))
        else ...[
          card(LoadSummaryCard(stops: state.stops, checked: state.loadChecked, onCheckedChanged: cubit.setLoadChecked)),
          if (!windowOpen) card(ClosedBanner(text: state.closedText)),
          if (actionable.isNotEmpty) ...[
            _sectionHeader(context, state, actionable.length),
            for (final stop in state.stops)
              _StopSlot(
                isOpen: stop.record == null && windowOpen,
                // Cards ripple in one after another; the delay stops growing after 6.
                delay: Duration(milliseconds: 60 * actionable.indexWhere((s) => s.customerId == stop.customerId).clamp(0, 6).toInt()),
                child: _stopCard(context, cubit, state, actionable, stop),
              ),
          ],
          if (open.isEmpty)
            card(const Card(
              child: CowEmpty(title: 'All stops done', text: 'Every stop on your route is marked. Great work!'),
            )),
          if (missed.isNotEmpty) card(MissedSection(stops: missed, onAddReason: (s) => _notDelivered(context, cubit, s))),
          DoneSection(state: state),
        ],
      ],
    );
  }

  /// "Next stops" title with the reorder switch on its right.
  Widget _sectionHeader(BuildContext context, RiderState state, int count) {
    final cubit = context.read<RiderCubit>();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: [
        Expanded(
          child: Text(
            count == 1 ? '1 stop to deliver' : '$count stops to deliver',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        if (count > 1)
          TextButton.icon(
            onPressed: () {
              HapticFeedback.selectionClick();
              cubit.toggleReorder();
            },
            style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
            icon: Icon(state.reordering ? Icons.check : Icons.swap_vert),
            label: Text(state.reordering ? 'Done' : 'Reorder'),
          ),
      ]),
    );
  }

  Widget _stopCard(BuildContext context, RiderCubit cubit, RiderState state, List<Stop> open, Stop stop) {
    final i = open.indexWhere((s) => s.customerId == stop.customerId);
    return StopCard(
      key: ValueKey(stop.customerId),
      number: state.stops.indexOf(stop) + 1,
      stop: stop,
      isNext: i == 0,
      saving: state.saving.contains(stop.customerId),
      unsynced: state.isUnsynced(stop),
      reordering: state.reordering,
      onMoveUp: i > 0 ? () => _move(cubit, stop, up: true) : null,
      onMoveDown: i >= 0 && i < open.length - 1 ? () => _move(cubit, stop, up: false) : null,
      onNavigate: () => navigateToStop(context, stop),
      onCall: () => callCustomer(context, stop.customerId),
      onDelivered: () => _deliver(context, cubit, stop),
      onNotDelivered: () => _notDelivered(context, cubit, stop),
    );
  }

  void _move(RiderCubit cubit, Stop stop, {required bool up}) {
    HapticFeedback.mediumImpact();
    cubit.move(stop, up: up);
  }

  /// Delivered, then Confirm in the sheet: two taps. Buzzes once when saved.
  Future<void> _deliver(BuildContext context, RiderCubit cubit, Stop stop) async {
    final proof = await showDeliverSheet(context, stop);
    if (proof == null) return;
    HapticFeedback.mediumImpact();
    cubit.markDelivered(stop, proof);
  }

  Future<void> _notDelivered(BuildContext context, RiderCubit cubit, Stop stop) async {
    final reason = await showNotDeliveredSheet(context, stop);
    if (reason == null) return;
    HapticFeedback.mediumImpact();
    cubit.markNotDelivered(stop, reason);
  }
}

/// Holds a stop's place in the list. When the stop is marked, the card fades
/// and shrinks away (into the Done group below) instead of vanishing.
class _StopSlot extends StatelessWidget {
  final bool isOpen;
  final Widget child;
  final Duration delay;
  const _StopSlot({required this.isOpen, required this.child, required this.delay});

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      transitionBuilder: (child, animation) => SizeTransition(
        sizeFactor: animation,
        axisAlignment: -1,
        child: FadeTransition(opacity: animation, child: child),
      ),
      child: isOpen
          ? Padding(
              key: const ValueKey('open'),
              padding: const EdgeInsets.only(bottom: 14),
              child: FadeSlideIn(delay: delay, child: child),
            )
          : const SizedBox.shrink(key: ValueKey('done')),
    );
  }
}
