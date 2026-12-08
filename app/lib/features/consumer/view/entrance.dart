import 'package:flutter/material.dart';

import '../../../core/motion.dart';
import '../../../core/theme.dart';

/// Fades and lifts [child] in; later items start a little later (60 ms each,
/// capped so a long list never feels slow).
Widget enter(int index, Widget child) =>
    FadeSlideIn(delay: Duration(milliseconds: 60 * (index > 6 ? 6 : index)), child: child);

/// A white-pill selection (Daily / Alternate, amount, Current / Past) whose
/// colours fade when the choice changes. Ripple stays on top of the fill.
class AnimatedPill extends StatelessWidget {
  final String label;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;
  const AnimatedPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    return Semantics(
      button: true,
      selected: selected,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        constraints: const BoxConstraints(minHeight: 48),
        decoration: BoxDecoration(
          color: selected ? AppColors.navy : Colors.white,
          borderRadius: radius,
          border: Border.all(color: selected ? AppColors.navy : AppColors.line, width: 1.2),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 6, vertical: compact ? 10 : 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 200),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: compact ? 15 : 16,
                      fontWeight: FontWeight.w600,
                      color: selected ? Colors.white : AppColors.ink,
                    ),
                    child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 200),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 13, color: selected ? Colors.white70 : AppColors.muted),
                      child: FittedBox(fit: BoxFit.scaleDown, child: Text(subtitle!)),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Cross-fades to new content when [switchKey] changes, and grows or shrinks
/// smoothly to the new height. Used for the calendar and the wallet statement.
class FadeSwitch extends StatelessWidget {
  final Object switchKey;
  final Widget child;
  const FadeSwitch({super.key, required this.switchKey, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        layoutBuilder: (current, previous) => Stack(
          alignment: Alignment.topCenter,
          children: [...previous, ?current],
        ),
        child: SizedBox(key: ValueKey(switchKey), width: double.infinity, child: child),
      ),
    );
  }
}

/// Like [enter], but with a key so the entrance plays again when [id] changes.
class FadeSlideInKeyed extends StatelessWidget {
  final String id;
  final int index;
  final Widget child;
  const FadeSlideInKeyed({super.key, required this.id, this.index = 0, required this.child});

  @override
  Widget build(BuildContext context) => KeyedSubtree(key: ValueKey(id), child: enter(index, child));
}
