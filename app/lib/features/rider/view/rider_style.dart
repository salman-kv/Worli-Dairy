import 'package:flutter/material.dart';

/// Colours and text sizes that stay readable in the dark, at arm's length.
class RiderColors {
  static const done = Color(0xFF7BD389); // delivered / synced
  static const warn = Color(0xFFFFC857); // waiting, instructions
}

class RiderText {
  static const title = TextStyle(fontSize: 22, fontWeight: FontWeight.w800);
  static const body = TextStyle(fontSize: 18, fontWeight: FontWeight.w600);
  static const small = TextStyle(fontSize: 16, fontWeight: FontWeight.w600);
}

/// A rounded coloured strip with an icon and a line of text.
class InfoStrip extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  const InfoStrip({super.key, required this.icon, required this.text, required this.color});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color, width: 1.5),
        ),
        child: Row(children: [
          Icon(icon, color: color, size: 26),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: RiderText.body.copyWith(color: color))),
        ]),
      );
}
