import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/motion.dart';
import '../../../core/theme.dart';
import '../cubit/plans_cubit.dart';
import '../cutoff_text.dart';

/// The sticky bottom bar: "Add once" for the first editable day, and "Subscribe".
class ProductActionBar extends StatelessWidget {
  final PlansState state;
  final bool busy;
  final VoidCallback onAddOnce;
  final VoidCallback onSubscribe;
  const ProductActionBar({super.key, required this.state, required this.busy, required this.onAddOnce, required this.onSubscribe});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final day = prettyDay(firstEditableId(now, state.settings));
    return Material(
      color: const Color(0xF7FFFFFF),
      elevation: 8,
      shadowColor: const Color(0x33111B50),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Add once is for $day. ${cutoffMessage(now, state.settings)}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, height: 1.3, color: AppColors.muted),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: PressScale(
                      child: OutlinedButton.icon(
                        onPressed: busy ? null : onAddOnce,
                        icon: const Icon(Icons.add_circle_outline),
                        label: const Text('Add once'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PressScale(
                      child: FilledButton.icon(
                        onPressed: onSubscribe,
                        icon: const Icon(Icons.repeat),
                        label: const Text('Subscribe'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
