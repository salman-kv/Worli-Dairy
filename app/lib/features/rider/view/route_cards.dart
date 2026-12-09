import 'package:flutter/material.dart';

import '../../../core/brand.dart';
import '../../../core/format.dart';
import '../../../core/ist_time.dart';
import '../../../core/motion.dart';
import '../../../core/theme.dart';
import '../cubit/rider_state.dart';
import 'rider_style.dart';

/// White card at the top of every rider tab: the logo, an initial avatar and
/// a greeting with today's date. Same shape as the consumer Home header.
class RiderHeader extends StatelessWidget {
  final String name;
  final String day;
  final VoidCallback? onAvatarTap;
  const RiderHeader({super.key, required this.name, required this.day, this.onAvatarTap});

  static String greeting(DateTime now) {
    final hour = IstTime.toIst(now).hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final first = name.trim().split(' ').first;
    // One slim row, so the first stop is visible without scrolling.
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 14, 10),
        child: Row(children: [
          const BrandLogo(height: 38),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                '${greeting(DateTime.now())}, $first',
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600, color: AppColors.ink),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(prettyDay(day), style: RiderText.tiny),
            ]),
          ),
          Semantics(
            button: true,
            label: 'Account',
            child: InkResponse(onTap: onAvatarTap, radius: 28, child: RiderAvatar(name: name)),
          ),
        ]),
      ),
    );
  }
}

/// The navy progress card, in the style of the admin "Delivered today" card:
/// how many stops are delivered, a bar, the pending and missed counts and
/// the time left before the 7 AM lockout.
class ProgressCard extends StatelessWidget {
  final RiderState state;
  const ProgressCard({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final total = state.stops.length;
    final delivered = state.deliveredCount;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF1B2A6B), Color(0xFF0F1646)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text("TODAY'S ROUTE", style: TextStyle(color: Colors.white70, fontSize: 12.5, letterSpacing: 1.6, fontWeight: FontWeight.w600)),
        Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          CountUp(
            value: delivered,
            format: (v) => '$v',
            style: const TextStyle(color: Colors.white, fontSize: 38, fontWeight: FontWeight.w700, height: 1.2),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              total == 0 ? 'no stops today' : 'of $total ${total == 1 ? 'stop' : 'stops'} delivered',
              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w500),
            ),
          ),
        ]),
        const SizedBox(height: 8),
        AnimatedBar(value: total == 0 ? 0 : delivered / total, color: AppColors.gold, background: Colors.white24, height: 10),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          _Chip(icon: Icons.schedule, text: '${state.pendingCount} pending'),
          _Chip(
            icon: Icons.block,
            text: '${state.notDeliveredCount} not delivered',
            background: state.notDeliveredCount > 0 ? const Color(0xFFFFB4A6) : null,
            foreground: state.notDeliveredCount > 0 ? const Color(0xFF5A1409) : null,
          ),
          Semantics(label: state.windowText, child: _clock()),
        ]),
        if (state.finishedBeforeLockout) ...[
          const SizedBox(height: 14),
          Row(children: [
            const Icon(Icons.emoji_events, color: AppColors.gold, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Route finished at ${prettyTime(state.finishedAt!).split(', ').last}, before the lockout.',
                style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500),
              ),
            ),
          ]),
        ],
      ]),
    );
  }

  Widget _clock() {
    if (!state.windowOpen) {
      return _Chip(icon: Icons.lock_clock, text: 'Closed at ${state.lockoutClock}');
    }
    final urgent = state.urgent;
    return _Chip(
      icon: Icons.timer_outlined,
      text: '${state.countdownText} · till ${state.lockoutClock}',
      background: urgent ? const Color(0xFFFFB4A6) : AppColors.gold,
      foreground: urgent ? const Color(0xFF5A1409) : const Color(0xFF1B1400),
    );
  }
}

/// A translucent chip that sits on the navy card.
class _Chip extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color? background;
  final Color? foreground;
  const _Chip({required this.icon, required this.text, this.background, this.foreground});

  @override
  Widget build(BuildContext context) {
    final fore = foreground ?? Colors.white;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: background ?? Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 16, color: fore),
        const SizedBox(width: 6),
        Flexible(child: Text(text, style: TextStyle(color: fore, fontSize: 14, fontWeight: FontWeight.w700))),
      ]),
    );
  }
}

/// Slim amber bar shown while some deliveries are saved on the phone only.
class OfflineBar extends StatelessWidget {
  final int count;
  const OfflineBar({super.key, required this.count});

  @override
  Widget build(BuildContext context) => InfoStrip(
        icon: Icons.cloud_off,
        text: '$count saved on this phone, will sync automatically',
        trailing: const PulsingDot(),
      );
}

/// Calm note shown after the delivery window closed. Explains what happens.
class ClosedBanner extends StatelessWidget {
  final String text;
  const ClosedBanner({super.key, required this.text});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.navyLight, borderRadius: BorderRadius.circular(16)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.info_outline, color: AppColors.navy, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(text, style: RiderText.small.copyWith(height: 1.35)),
              const SizedBox(height: 6),
              Text(RiderState.closedTip, style: RiderText.tiny),
            ]),
          ),
        ]),
      );
}
