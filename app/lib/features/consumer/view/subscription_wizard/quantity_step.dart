import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/motion.dart';
import '../../../../core/theme.dart';
import '../../cubit/subscription_wizard_cubit.dart';
import '../../cubit/wizard_state.dart';
import '../entrance.dart';
import 'wizard_widgets.dart';

/// Step 2: how many bottles each time, with a big stepper and 1/2/3 shortcuts.
class QuantityStep extends StatelessWidget {
  final WizardState state;
  const QuantityStep({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SubscriptionWizardCubit>();
    final qty = state.qty;
    return StepLayout(
      title: 'How many bottles each time?',
      hint: 'The same number comes every delivery.',
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 12),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: AppColors.line)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _round(Icons.remove, qty > 1 ? () => pick(() => cubit.setQty(qty - 1)) : null),
                Expanded(
                  child: Column(
                    children: [
                      CountUp(value: qty, format: (v) => '$v', style: const TextStyle(fontSize: 54, fontWeight: FontWeight.w700, color: AppColors.navy, height: 1.1)),
                      Text('${state.product.unit} each delivery', textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, color: AppColors.muted)),
                    ],
                  ),
                ),
                _round(Icons.add, qty < WizardState.maxQty ? () => pick(() => cubit.setQty(qty + 1)) : null),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              for (final n in [1, 2, 3]) ...[
                if (n > 1) const SizedBox(width: 10),
                Expanded(child: AnimatedPill(label: '$n ${n == 1 ? 'bottle' : 'bottles'}', selected: qty == n, onTap: () => pick(() => cubit.setQty(n)))),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _round(IconData icon, VoidCallback? onTap) => IconButton.filled(
        onPressed: onTap,
        icon: Icon(icon, size: 30),
        style: IconButton.styleFrom(minimumSize: const Size(60, 60), backgroundColor: AppColors.navy, disabledBackgroundColor: AppColors.tile),
      );
}
