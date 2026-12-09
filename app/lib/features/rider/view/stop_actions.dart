import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/shimmer.dart';
import '../../../core/theme.dart';
import 'rider_style.dart';

/// The buttons of a stop: one big green Delivered button, and under it
/// Navigate, Call and Not delivered side by side. All are 60 dp or taller.
class StopActions extends StatelessWidget {
  final bool saving;
  final VoidCallback? onNavigate;
  final VoidCallback? onCall;
  final VoidCallback? onDelivered;
  final VoidCallback? onNotDelivered;

  const StopActions({
    super.key,
    required this.saving,
    this.onNavigate,
    this.onCall,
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
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 14),
      FilledButton(
        onPressed: saving ? null : _tap(onDelivered),
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(64),
          backgroundColor: RiderColors.done,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.line,
          disabledForegroundColor: AppColors.muted,
          textStyle: const TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 20, fontWeight: FontWeight.w700),
        ),
        child: BusyLabel(busy: saving, label: 'Delivered', busyLabel: 'Saving...', icon: Icons.check_circle, iconSize: 28),
      ),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: _SideButton(onPressed: _tap(onNavigate), icon: Icons.navigation_outlined, text: 'Navigate', color: AppColors.navy)),
        const SizedBox(width: 8),
        Expanded(child: _SideButton(onPressed: _tap(onCall), icon: Icons.call_outlined, text: 'Call', color: AppColors.navy)),
        const SizedBox(width: 8),
        Expanded(
          child: _SideButton(
            onPressed: saving ? null : _tap(onNotDelivered),
            icon: Icons.block,
            text: 'Not delivered',
            color: RiderColors.bad,
          ),
        ),
      ]),
    ]);
  }
}

/// A secondary outlined button: icon above a short label.
class _SideButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final IconData icon;
  final String text;
  final Color color;
  const _SideButton({required this.onPressed, required this.icon, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(64),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        foregroundColor: color,
        disabledForegroundColor: AppColors.muted,
        side: BorderSide(color: enabled ? color.withValues(alpha: 0.55) : AppColors.line, width: 1.3),
      ),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, size: 24),
        const SizedBox(height: 3),
        FittedBox(fit: BoxFit.scaleDown, child: Text(text, maxLines: 1, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700))),
      ]),
    );
  }
}
