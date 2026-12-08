import 'package:flutter/material.dart';

/// Colours and text sizes that stay readable in the dark, at arm's length.
class RiderColors {
  static const done = Color(0xFF7BD389); // delivered / synced
  static const warn = Color(0xFFFFC857); // waiting, instructions
  static const calm = Color(0xFFB9C4D6); // neutral info, not alarming
  static const disabledFill = Color(0xFF2A312C); // disabled button background
  static const disabledText = Color(0xFFB7C0B9); // disabled text, still readable
}

class RiderText {
  static const title = TextStyle(fontSize: 22, fontWeight: FontWeight.w800);
  static const body = TextStyle(fontSize: 18, fontWeight: FontWeight.w600);
  static const small = TextStyle(fontSize: 16, fontWeight: FontWeight.w600);
  static const tiny = TextStyle(fontSize: 14, fontWeight: FontWeight.w600);
}

/// A rounded coloured strip with an icon and a line of text.
/// With [filled] it is solid with black text (the delivery instructions),
/// which is the easiest thing to read in the dark.
class InfoStrip extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  final bool filled;
  const InfoStrip({super.key, required this.icon, required this.text, required this.color, this.filled = false});

  @override
  Widget build(BuildContext context) {
    final fore = filled ? Colors.black : color;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: filled ? color : color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(12),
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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
