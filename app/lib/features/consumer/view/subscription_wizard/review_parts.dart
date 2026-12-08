import 'package:flutter/material.dart';

import '../../../../core/format.dart';
import '../../../../core/theme.dart';
import '../../cubit/wizard_state.dart';

/// One tappable line of the review: "How often   Every day   >".
class ReviewRow extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;
  const ReviewRow({super.key, required this.label, required this.value, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            SizedBox(width: 92, child: Text(label, style: const TextStyle(fontSize: 15, color: AppColors.muted))),
            Expanded(child: Text(value, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.ink))),
            const Icon(Icons.chevron_right, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}

/// A date range, bottle count or delivery time as a small rounded chip.
class InfoChip extends StatelessWidget {
  final IconData icon;
  final String text;
  const InfoChip({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.line)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: AppColors.navy),
          const SizedBox(width: 6),
          Flexible(child: Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink))),
        ],
      ),
    );
  }
}

/// Subtotal, plan discount and the estimated total.
class PriceCard extends StatelessWidget {
  final WizardState state;
  const PriceCard({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final quote = state.quote!;
    final full = quote.bottles * state.product.price;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.line)),
      child: Column(
        children: [
          _line('Subtotal', rupees(full), sub: '${quote.bottles} bottles × ${rupees(state.product.price)}'),
          const SizedBox(height: 12),
          _line('Plan discount (${state.length!.discountPct}%)', '-${rupees(quote.save)}', color: AppColors.success),
          const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider()),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Estimated total', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: AppColors.ink)),
                    Text('Paid one delivery at a time', style: TextStyle(fontSize: 14, color: AppColors.muted)),
                  ],
                ),
              ),
              Text(rupees(full), style: const TextStyle(fontSize: 15, color: AppColors.muted, decoration: TextDecoration.lineThrough)),
              const SizedBox(width: 8),
              Text(rupees(quote.total), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.navy)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _line(String label, String amount, {String? sub, Color color = AppColors.ink}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 17, color: color)),
              if (sub != null) Text(sub, style: const TextStyle(fontSize: 14, color: AppColors.muted)),
            ],
          ),
        ),
        Text(amount, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: color)),
      ],
    );
  }
}
