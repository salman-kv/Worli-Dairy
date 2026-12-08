import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/motion.dart';
import '../../../models/delivery.dart';
import '../cubit/rider_cubit.dart';
import '../cubit/rider_state.dart';
import 'deliver_sheet.dart';
import 'done_section.dart';
import 'empty_message.dart';
import 'load_summary_card.dart';
import 'not_delivered_sheet.dart';
import 'rider_style.dart';
import 'stop_card.dart';

/// Today's route: load bar, open stops (a stop slides away when it is marked),
/// then the Done section.
class TodayList extends StatelessWidget {
  final RiderState state;
  const TodayList({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    if (state.stops.isEmpty) {
      return const EmptyMessage(icon: Icons.coffee, text: 'No stops assigned for today. Enjoy the morning.');
    }
    final cubit = context.read<RiderCubit>();
    final open = state.openStops;
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 32),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: LoadSummaryCard(
                stops: state.stops,
                checked: state.loadChecked,
                onCheckedChanged: cubit.setLoadChecked,
              ),
            ),
            if (open.length > 1) ...[
              const SizedBox(width: 8),
              IconButton(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  cubit.toggleReorder();
                },
                tooltip: state.reordering ? 'Done reordering' : 'Reorder stops',
                isSelected: state.reordering,
                style: IconButton.styleFrom(
                  minimumSize: const Size(60, 60),
                  backgroundColor: state.reordering ? RiderColors.warn : RiderColors.raised,
                  foregroundColor: state.reordering ? const Color(0xFF1B1400) : null,
                ),
                icon: Icon(state.reordering ? Icons.check : Icons.swap_vert, size: 28),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        if (!state.windowOpen) ...[_ClosedBanner(text: state.closedText), const SizedBox(height: 12)],
        if (open.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: EmptyMessage(icon: Icons.celebration, text: 'All stops done. Great work!'),
          ),
        for (final stop in state.stops)
          _StopSlot(
            isOpen: stop.record == null,
            // Cards ripple in one after another; the delay stops growing after 6.
            delay: Duration(
              milliseconds: 60 * open.indexWhere((s) => s.customerId == stop.customerId).clamp(0, 6).toInt(),
            ),
            child: _stopCard(context, cubit, open, stop),
          ),
        DoneSection(state: state),
      ],
    );
  }

  Widget _stopCard(BuildContext context, RiderCubit cubit, List<Stop> open, Stop stop) {
    final i = open.indexWhere((s) => s.customerId == stop.customerId);
    return StopCard(
      key: ValueKey(stop.customerId),
      number: state.stops.indexOf(stop) + 1,
      stop: stop,
      canDeliver: state.windowOpen,
      missed: state.statusOf(stop) == DeliveryStatus.notDelivered,
      saving: state.saving.contains(stop.customerId),
      unsynced: state.isUnsynced(stop),
      reordering: state.reordering,
      onMoveUp: i > 0 ? () => _move(cubit, stop, up: true) : null,
      onMoveDown: i >= 0 && i < open.length - 1 ? () => _move(cubit, stop, up: false) : null,
      onNavigate: () => _navigate(context, stop.address),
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

/// Holds a stop's place in the list. When the stop is marked, the card fades
/// and shrinks away (into the Done section below) instead of vanishing.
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
              padding: const EdgeInsets.only(bottom: 12),
              child: FadeSlideIn(delay: delay, child: child),
            )
          : const SizedBox.shrink(key: ValueKey('done')),
    );
  }
}

/// Calm note shown after the delivery window closed. Explains what happens.
class _ClosedBanner extends StatelessWidget {
  final String text;
  const _ClosedBanner({required this.text});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: RiderColors.calm.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.info_outline, color: RiderColors.calm, size: 24),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(text, style: RiderText.small.copyWith(color: RiderColors.calm)),
              const SizedBox(height: 6),
              Text(
                RiderState.closedTip,
                style: RiderText.tiny.copyWith(color: RiderColors.calm.withValues(alpha: 0.8)),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
