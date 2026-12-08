import 'package:flutter/material.dart';

import '../../../core/brand.dart';

/// Colours that stay readable in the dark navy theme, at arm's length.
class RiderColors {
  static const done = Color(0xFF7BD389); // delivered / synced
  static const warn = Color(0xFFF1C363); // pending, waiting, instructions (brand gold)
  static const bad = Color(0xFFFF8A72); // not delivered
  static const calm = Color(0xFFC3CBEA); // neutral info, not alarming
  static const raised = Color(0xFF222C6B); // chips and buttons sitting on a card
  static const disabledFill = Color(0xFF262E63); // disabled button background
  static const disabledText = Color(0xFFB9C0DE); // disabled text, still readable
}

/// Text sizes used across the rider screens.
class RiderText {
  static const title = TextStyle(fontSize: 22, fontWeight: FontWeight.w800);
  static const body = TextStyle(fontSize: 18, fontWeight: FontWeight.w600);
  static const small = TextStyle(fontSize: 16, fontWeight: FontWeight.w600);
  static const tiny = TextStyle(fontSize: 14, fontWeight: FontWeight.w600);
}

/// A rounded coloured strip with an icon and a line of text.
/// With [filled] it is solid with dark text (the delivery instructions),
/// which is the easiest thing to read in the dark.
class InfoStrip extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  final bool filled;
  const InfoStrip({super.key, required this.icon, required this.text, required this.color, this.filled = false});

  @override
  Widget build(BuildContext context) {
    final fore = filled ? const Color(0xFF1B1400) : color;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: filled ? color : color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Row(children: [
        Icon(icon, color: fore, size: 26),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: RiderText.body.copyWith(color: fore, fontWeight: filled ? FontWeight.w800 : null))),
      ]),
    );
  }
}

/// A small rounded chip: optional icon and a short text, tinted with [color].
class Pill extends StatelessWidget {
  final IconData? icon;
  final String text;
  final Color color;
  const Pill({super.key, this.icon, required this.text, required this.color});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.6)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 16, color: color), const SizedBox(width: 4)],
          Flexible(child: Text(text, style: RiderText.tiny.copyWith(color: color, fontWeight: FontWeight.w800))),
        ]),
      );
}

/// The brand logo on a white rounded plate, so the navy logo shows on dark.
class LogoPlate extends StatelessWidget {
  final double height;
  const LogoPlate({super.key, this.height = 34});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
        child: BrandLogo(height: height),
      );
}

/// The status of a stop: pending (gold), delivered (green) or not delivered (red).
class StatusChip extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color color;
  const StatusChip({super.key, required this.text, required this.icon, required this.color});

  const StatusChip.pending({super.key, this.text = 'Pending'})
      : icon = Icons.schedule,
        color = RiderColors.warn;
  const StatusChip.delivered({super.key, this.text = 'Delivered'})
      : icon = Icons.check_circle,
        color = RiderColors.done;
  const StatusChip.notDelivered({super.key, this.text = 'Not delivered'})
      : icon = Icons.cancel,
        color = RiderColors.bad;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 6),
          Text(text, style: RiderText.small.copyWith(color: color, fontWeight: FontWeight.w800)),
        ]),
      );
}
