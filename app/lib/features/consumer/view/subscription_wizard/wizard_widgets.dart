import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/motion.dart';
import '../../../../core/theme.dart';

/// Runs a selection with a light tap of haptic feedback.
void pick(VoidCallback select) {
  HapticFeedback.selectionClick();
  select();
}

/// The big question, a short hint, then the step's content.
class StepLayout extends StatelessWidget {
  final String title;
  final String hint;
  final Widget child;
  const StepLayout({super.key, required this.title, required this.hint, required this.child});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: AppColors.ink)),
          const SizedBox(height: 4),
          Text(hint, style: const TextStyle(fontSize: 16, color: AppColors.muted, height: 1.3)),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }
}

/// A white card row with an icon, a title, a subtitle and a round tick on the
/// right. The chosen row gets a navy border. [footer] sits under the text.
class OptionRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;
  final Widget? footer;
  final Widget? below; // full-width content inside the card, e.g. a day picker

  const OptionRow({
    super.key,
    required this.icon,
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.footer,
    this.below,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18);
    return PressScale(
      child: Semantics(
        button: true,
        selected: selected,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: selected ? AppColors.navyLight.withValues(alpha: 0.55) : Colors.white,
            borderRadius: radius,
            border: Border.all(color: selected ? AppColors.navy : AppColors.line, width: selected ? 2 : 1.2),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: radius,
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(radius: 22, backgroundColor: selected ? AppColors.navy : AppColors.tile, child: Icon(icon, color: selected ? Colors.white : AppColors.navy)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: AppColors.ink)),
                              if (subtitle case final text?) Text(text, style: const TextStyle(fontSize: 15, color: AppColors.muted)),
                              if (footer != null) ...[const SizedBox(height: 6), footer!],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(selected ? Icons.check_circle : Icons.radio_button_unchecked, size: 28, color: selected ? AppColors.navy : AppColors.muted),
                      ],
                    ),
                    ?below,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A small rounded label such as "Save Rs 168" or "Best value".
class MiniTag extends StatelessWidget {
  final String text;
  final Color color;
  final Color background;
  const MiniTag(this.text, {super.key, required this.color, required this.background});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(20)),
      child: Text(text, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: color)),
    );
  }
}
