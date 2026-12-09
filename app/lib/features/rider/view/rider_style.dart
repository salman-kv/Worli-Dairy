import 'package:flutter/material.dart';

import '../../../core/shimmer.dart';
import '../../../core/theme.dart';

/// Status colours for the rider screens. They are the same brand colours the
/// consumer and admin apps use, so the three roles look like one product.
class RiderColors {
  static const done = AppColors.success;
  static const doneLight = AppColors.successLight;
  static const warn = AppColors.rust; // text and icons on cream
  static const warnLight = AppColors.goldLight;
  static const bad = AppColors.red;
  static const badLight = AppColors.redLight;
  static const calm = AppColors.muted;
  static const calmLight = AppColors.navyLight;
}

/// Text sizes used across the rider screens. A little larger than the
/// consumer app because they are read at arm's length, outdoors.
class RiderText {
  static const title = TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 22, fontWeight: FontWeight.w600, color: AppColors.ink);
  static const body = TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 17, fontWeight: FontWeight.w500, color: AppColors.ink);
  static const small = TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 15, fontWeight: FontWeight.w500, color: AppColors.ink);
  static const tiny = TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.muted);
}

/// A rounded tinted box with an icon and a line of text: the delivery
/// instructions, the offline note, the GPS line.
class InfoStrip extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color; // icon and border colour
  final Color background;
  final Widget? trailing;
  const InfoStrip({
    super.key,
    required this.icon,
    required this.text,
    this.color = RiderColors.warn,
    this.background = RiderColors.warnLight,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: RiderText.body.copyWith(fontWeight: FontWeight.w600))),
        if (trailing != null) ...[const SizedBox(width: 10), trailing!],
      ]),
    );
  }
}

/// A small rounded chip: optional icon and a short text.
class Pill extends StatelessWidget {
  final IconData? icon;
  final String text;
  final Color color;
  final Color background;
  const Pill({super.key, this.icon, required this.text, required this.color, required this.background});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 16, color: color), const SizedBox(width: 5)],
        Flexible(child: Text(text, style: RiderText.tiny.copyWith(color: color, fontWeight: FontWeight.w700))),
      ]),
    );
  }
}

/// A small dot that gently pulses, used for "waiting to sync".
class PulsingDot extends StatefulWidget {
  final Color color;
  final double size;
  const PulsingDot({super.key, this.color = RiderColors.warn, this.size = 12});

  @override
  State<PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<PulsingDot> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 0.35, end: 1.0).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut)),
      child: ScaleTransition(
        scale: Tween(begin: 0.8, end: 1.15).animate(_controller),
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
        ),
      ),
    );
  }
}

/// The status of a stop: pending (gold), delivered (green) or not delivered (red).
class StatusChip extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color color;
  final Color background;
  const StatusChip({super.key, required this.text, required this.icon, required this.color, required this.background});

  const StatusChip.delivered({super.key, this.text = 'Delivered'})
      : icon = Icons.check_circle,
        color = RiderColors.done,
        background = RiderColors.doneLight;
  const StatusChip.notDelivered({super.key, this.text = 'Not delivered'})
      : icon = Icons.cancel,
        color = RiderColors.bad,
        background = RiderColors.badLight;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 5),
          Text(text, style: RiderText.tiny.copyWith(color: color, fontWeight: FontWeight.w700)),
        ]),
      );
}

/// A white card with a bold title, used for the Done and Missed groups.
/// A tappable header folds the list away.
class GroupCard extends StatefulWidget {
  final String title;
  final IconData icon;
  final Color color;
  final List<Widget> children;
  final bool startOpen;
  const GroupCard({
    super.key,
    required this.title,
    required this.icon,
    required this.color,
    required this.children,
    this.startOpen = true,
  });

  @override
  State<GroupCard> createState() => _GroupCardState();
}

class _GroupCardState extends State<GroupCard> {
  late bool _open = widget.startOpen;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        InkWell(
          onTap: () => setState(() => _open = !_open),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(children: [
                Icon(widget.icon, color: widget.color, size: 24),
                const SizedBox(width: 12),
                Expanded(child: Text(widget.title, style: RiderText.body.copyWith(fontWeight: FontWeight.w600))),
                Icon(_open ? Icons.expand_less : Icons.expand_more, size: 28, color: AppColors.muted),
              ]),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.topCenter,
          child: !_open
              ? const SizedBox(width: double.infinity)
              : Column(children: [
                  const Divider(),
                  ...widget.children,
                ]),
        ),
      ]),
    );
  }
}

/// The shape of the route screen (progress card, load bar and a stop card)
/// in light shimmer, shown while the route loads.
class RouteSkeleton extends StatelessWidget {
  const RouteSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading route',
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
        children: const [
          ShimmerCard(
            child: Row(children: [
              ShimmerCircle(size: 44),
              SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [ShimmerBox(width: 170, height: 22), SizedBox(height: 8), ShimmerLine(width: 110)])),
            ]),
          ),
          SizedBox(height: 16),
          ShimmerCard(child: ShimmerBox(height: 130, radius: 16)),
          SizedBox(height: 16),
          StopCardSkeleton(),
        ],
      ),
    );
  }
}

/// A stop card in shimmer: number, customer, address, item chips and buttons.
class StopCardSkeleton extends StatelessWidget {
  const StopCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const ShimmerCard(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [ShimmerCircle(size: 40), SizedBox(width: 12), ShimmerBox(width: 160, height: 24), Spacer(), ShimmerBox(width: 44, height: 18)]),
            SizedBox(height: 12),
            ShimmerLine(height: 16),
            SizedBox(height: 14),
            Row(children: [ShimmerBox(width: 130, height: 36, radius: 12), SizedBox(width: 6), ShimmerBox(width: 100, height: 36, radius: 12)]),
            SizedBox(height: 16),
            ShimmerBox(height: 62, radius: 16),
            SizedBox(height: 10),
            Row(children: [
              Expanded(child: ShimmerBox(height: 60, radius: 16)),
              SizedBox(width: 8),
              Expanded(child: ShimmerBox(height: 60, radius: 16)),
              SizedBox(width: 8),
              Expanded(child: ShimmerBox(height: 60, radius: 16)),
            ]),
          ],
        ),
      );
}

/// The first letter of the rider's name in a pale navy circle, as in the
/// consumer Home header.
class RiderAvatar extends StatelessWidget {
  final String name;
  final double radius;
  const RiderAvatar({super.key, required this.name, this.radius = 20});

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.navyLight,
      child: Text(initial, style: TextStyle(fontSize: radius * 0.9, fontWeight: FontWeight.w600, color: AppColors.navy)),
    );
  }
}
