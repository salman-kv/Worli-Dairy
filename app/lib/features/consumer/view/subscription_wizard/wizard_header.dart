import 'package:flutter/material.dart';

import '../../../../core/theme.dart';
import '../../cubit/wizard_state.dart';

const _stepIcons = [
  Icons.calendar_view_week,
  Icons.local_drink_outlined,
  Icons.savings_outlined,
  Icons.event_available,
  Icons.home_outlined,
  Icons.receipt_long_outlined,
];

/// A soft sky-and-hill banner: the numbered progress line on top, the resting
/// cow and a big round icon for the current step below.
class WizardHeader extends StatelessWidget {
  final int step;
  final int reached;
  const WizardHeader({super.key, required this.step, required this.reached});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      height: 150,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFC9DDF2), Color(0xFFE3EFD2)]),
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      child: Stack(
        children: [
          Positioned(
            left: -30,
            right: -30,
            bottom: -34,
            child: Container(height: 80, decoration: const BoxDecoration(color: Color(0xFFC3DDA3), borderRadius: BorderRadius.all(Radius.elliptical(400, 60)))),
          ),
          Positioned(left: 14, bottom: 8, child: Image.asset('assets/images/cow_rest.png', height: 78)),
          Positioned(right: 24, bottom: 14, child: _badge()),
          Positioned(left: 12, right: 12, top: 12, child: _progress()),
        ],
      ),
    );
  }

  Widget _badge() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: FadeTransition(opacity: animation, child: child)),
      child: Container(
        key: ValueKey(step),
        width: 76,
        height: 76,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.gold, width: 3),
          boxShadow: const [BoxShadow(color: Color(0x22111B50), blurRadius: 12, offset: Offset(0, 4))],
        ),
        child: Icon(_stepIcons[step], size: 40, color: AppColors.navy),
      ),
    );
  }

  Widget _progress() {
    return Row(
      children: [
        for (var i = 0; i <= WizardState.lastStep; i++) ...[
          if (i > 0) Expanded(child: _line(i - 1 < reached && i - 1 != step)),
          _Dot(index: i, current: i == step, done: i < reached && i != step),
        ],
      ],
    );
  }

  Widget _line(bool done) => AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        height: 3,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(color: done ? AppColors.success : Colors.white, borderRadius: BorderRadius.circular(2)),
      );
}

class _Dot extends StatelessWidget {
  final int index;
  final bool current;
  final bool done;
  const _Dot({required this.index, required this.current, required this.done});

  @override
  Widget build(BuildContext context) {
    final Widget icon = current
        ? const Icon(Icons.edit_outlined, key: ValueKey('now'), size: 18, color: AppColors.navy)
        : done
            ? const Icon(Icons.check, key: ValueKey('done'), size: 18, color: Colors.white)
            : Text('${index + 1}', key: const ValueKey('todo'), style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.muted));
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? AppColors.success : Colors.white,
        border: Border.all(color: current ? AppColors.navy : Colors.transparent, width: 2.5),
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
        child: icon,
      ),
    );
  }
}
