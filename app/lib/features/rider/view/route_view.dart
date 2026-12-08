import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../models/delivery.dart';
import '../cubit/rider_cubit.dart';
import '../cubit/rider_state.dart';
import 'deliver_sheet.dart';
import 'done_section.dart';
import 'load_summary_card.dart';
import 'not_delivered_sheet.dart';
import 'rider_style.dart';
import 'route_header.dart';
import 'stop_card.dart';

/// The body of the rider screen: header, then today's route or tomorrow's preview.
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
          child: state.error != null && state.stops.isEmpty && !state.showTomorrow
              ? _Message(icon: Icons.error_outline, text: state.error!)
              : !loaded
                  ? const Center(child: CircularProgressIndicator())
                  : state.showTomorrow
                      ? _TomorrowList(state: state)
                      : _TodayList(state: state),
        ),
      ]);
    });
  }
}

class _TodayList extends StatelessWidget {
  final RiderState state;
  const _TodayList({required this.state});

  @override
  Widget build(BuildContext context) {
    if (state.stops.isEmpty) {
      return const _Message(icon: Icons.local_shipping_outlined, text: 'No stops on your route today.');
    }
    final cubit = context.read<RiderCubit>();
    final open = state.openStops;
    return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 32), children: [
      if (!state.loadChecked) ...[
        LoadSummaryCard(stops: state.stops, onChecked: () => cubit.setLoadChecked(true)),
        const SizedBox(height: 12),
      ],
      Row(children: [
        if (state.loadChecked)
          TextButton.icon(
            onPressed: () => cubit.setLoadChecked(false),
            style: TextButton.styleFrom(minimumSize: const Size(0, 52), textStyle: RiderText.small),
            icon: const Icon(Icons.inventory_2),
            label: const Text('Load list'),
          ),
        const Spacer(),
        if (open.length > 1)
          FilterChip(
            selected: state.reordering,
            onSelected: (_) => cubit.toggleReorder(),
            label: const Text('Reorder'),
            labelStyle: RiderText.small,
            avatar: const Icon(Icons.swap_vert),
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          ),
      ]),
      if (open.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 20),
          child: _Message(icon: Icons.celebration, text: 'All stops done. Great work!'),
        ),
      for (var i = 0; i < open.length; i++) ...[
        _stopCard(context, cubit, open, i),
        const SizedBox(height: 12),
      ],
      DoneSection(state: state),
    ]);
  }

  Widget _stopCard(BuildContext context, RiderCubit cubit, List<Stop> open, int i) {
    final stop = open[i];
    final missed = state.statusOf(stop) == DeliveryStatus.notDelivered;
    return StopCard(
      number: state.stops.indexOf(stop) + 1,
      stop: stop,
      canDeliver: state.windowOpen,
      lockedText: 'Locked at ${state.lockoutClock}',
      missed: missed,
      saving: state.saving.contains(stop.customerId),
      unsynced: state.isUnsynced(stop),
      reordering: state.reordering,
      onMoveUp: i > 0 ? () => cubit.move(stop, up: true) : null,
      onMoveDown: i < open.length - 1 ? () => cubit.move(stop, up: false) : null,
      onNavigate: () => _navigate(context, stop.address),
      onDelivered: () async {
        final proof = await showDeliverSheet(context, stop);
        if (proof != null) cubit.markDelivered(stop, proof);
      },
      onNotDelivered: () async {
        final reason = await showNotDeliveredSheet(context, stop);
        if (reason != null) cubit.markNotDelivered(stop, reason);
      },
    );
  }

  /// Opens the address in Google Maps (or the phone's default maps app).
  Future<void> _navigate(BuildContext context, String address) async {
    final messenger = ScaffoldMessenger.of(context);
    final uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(address)}');
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {}
    messenger.showSnackBar(const SnackBar(content: Text('Could not open maps. Check your connection.')));
  }
}

/// Tomorrow's planned stops: read only, so a reviewer can see a skip drop a stop.
class _TomorrowList extends StatelessWidget {
  final RiderState state;
  const _TomorrowList({required this.state});

  @override
  Widget build(BuildContext context) {
    if (state.tomorrowStops.isEmpty) {
      return const _Message(icon: Icons.event_available, text: 'No stops planned for tomorrow.');
    }
    return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 32), children: [
      LoadSummaryCard(stops: state.tomorrowStops),
      const SizedBox(height: 12),
      for (var i = 0; i < state.tomorrowStops.length; i++) ...[
        StopCard(number: i + 1, stop: state.tomorrowStops[i], readOnly: true),
        const SizedBox(height: 12),
      ],
    ]);
  }
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Message({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 64, color: RiderColors.warn),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center, style: RiderText.title),
          ]),
        ),
      );
}
