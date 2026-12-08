import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme.dart';

/// Wiggles its child sideways each time [trigger] changes (used for errors).
class ShakeOnChange extends StatefulWidget {
  final int trigger;
  final Widget child;
  const ShakeOnChange({super.key, required this.trigger, required this.child});

  @override
  State<ShakeOnChange> createState() => _ShakeOnChangeState();
}

class _ShakeOnChangeState extends State<ShakeOnChange> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 420));

  @override
  void didUpdateWidget(ShakeOnChange old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger) _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      // Three quick swings that fade out as the animation ends.
      builder: (context, child) => Transform.translate(
        offset: Offset(math.sin(_controller.value * math.pi * 6) * 9 * (1 - _controller.value), 0),
        child: child,
      ),
    );
  }
}

/// The logo fades in while growing from a slightly smaller size.
class LogoIntro extends StatelessWidget {
  final Widget child;
  const LogoIntro({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.scale(scale: 0.85 + 0.15 * t, child: child),
      ),
      child: child,
    );
  }
}

/// A red message that slides open under a field and closes when [text] is null.
class InlineError extends StatelessWidget {
  final String? text;
  const InlineError(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      alignment: Alignment.topLeft,
      child: text == null
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.error_outline, size: 20, color: AppColors.red),
                const SizedBox(width: 8),
                Expanded(child: Text(text!, style: const TextStyle(color: AppColors.red, fontSize: 15, height: 1.3))),
              ]),
            ),
    );
  }
}
