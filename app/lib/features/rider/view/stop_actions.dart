import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'rider_style.dart';

/// The three buttons of a stop: a big Delivered button, with Navigate and
/// Not delivered side by side below it. All are at least 60 dp tall.
class StopActions extends StatelessWidget {
  final bool canDeliver;
  final bool missed;
  final bool saving;
  final VoidCallback? onNavigate;
  final VoidCallback? onDelivered;
  final VoidCallback? onNotDelivered;

  const StopActions({
    super.key,
    required this.canDeliver,
    required this.missed,
    required this.saving,
    this.onNavigate,
    this.onDelivered,
    this.onNotDelivered,
  });

  /// A light click when a big button is pressed; null stays null (disabled).
  VoidCallback? _tap(VoidCallback? action) {
    if (action == null) return null;
    return () {
      HapticFeedback.selectionClick();
      action();
    };
  }

  @override
  Widget build(BuildContext context) {
    const red = RiderColors.bad;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (missed) ...[
        const SizedBox(height: 10),
        const InfoStrip(icon: Icons.block, text: 'Not delivered (missed window)', color: RiderColors.bad),
      ],
      const SizedBox(height: 12),
      FilledButton.icon(
        onPressed: saving || !canDeliver ? null : _tap(onDelivered),
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(68),
          backgroundColor: RiderColors.done,
          foregroundColor: const Color(0xFF1B1400),
          disabledBackgroundColor: RiderColors.disabledFill,
          disabledForegroundColor: RiderColors.disabledText,
          textStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        ),
        icon: saving
            ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 3))
            : const Icon(Icons.check_circle, size: 30),
        label: Text(saving ? 'Saving...' : 'Delivered'),
      ),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(
          child: _SideButton(
            onPressed: onNavigate,
            icon: Icons.navigation,
            text: 'Navigate',
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SideButton(
            onPressed: saving ? null : _tap(onNotDelivered),
            icon: Icons.block,
            text: 'Not delivered',
            color: red,
          ),
        ),
      ]),
    ]);
  }
}

/// A secondary outlined button whose text may wrap to two lines at big text sizes.
class _SideButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final IconData icon;
  final String text;
  final Color color;
  const _SideButton({required this.onPressed, required this.icon, required this.text, required this.color});

  @override
  Widget build(BuildContext context) => OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(60),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          foregroundColor: color,
          disabledForegroundColor: RiderColors.disabledText,
          side: BorderSide(color: onPressed == null ? RiderColors.disabledText : color, width: 1.5),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 22),
          const SizedBox(width: 6),
          Flexible(child: Text(text, textAlign: TextAlign.center, maxLines: 2)),
        ]),
      );
}
