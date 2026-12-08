import 'package:flutter/material.dart';

import '../../../core/brand.dart';
import '../../../core/theme.dart';

/// Small building blocks shared by the consumer screens.

void showMsg(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// A spinner while [loading], otherwise a tidy error message with an icon.
/// (The tabs show a skeleton while loading; the spinner is for plain screens.)
class LoadingOrError extends StatelessWidget {
  final bool loading;
  final String? error;
  const LoadingOrError({super.key, required this.loading, this.error});

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: const BoxDecoration(color: AppColors.navyLight, shape: BoxShape.circle),
              child: Icon(Icons.cloud_off, size: 40, color: AppColors.navy.withValues(alpha: 0.7)),
            ),
            const SizedBox(height: 16),
            Text(
              error ?? 'Something went wrong. Check your connection and try again.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, height: 1.4, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

/// A coloured message box with an icon and an optional button.
class InfoBanner extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  final Color background;
  final String? actionLabel;
  final VoidCallback? onAction;

  const InfoBanner({
    super.key,
    required this.icon,
    required this.text,
    this.color = AppColors.navy,
    this.background = AppColors.navyLight,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 12),
              Expanded(child: Text(text, style: const TextStyle(fontSize: 15, height: 1.35, color: AppColors.ink))),
            ],
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: onAction,
                style: FilledButton.styleFrom(
                  backgroundColor: color,
                  minimumSize: const Size(0, 44),
                ),
                child: Text(actionLabel!),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Warns that the balance covers fewer than 2 days.
class LowBalanceBanner extends StatelessWidget {
  final int daysCovered;
  final VoidCallback? onRecharge;
  const LowBalanceBanner({super.key, required this.daysCovered, this.onRecharge});

  @override
  Widget build(BuildContext context) {
    final covered = daysCovered == 0
        ? 'Your balance does not cover a full day of milk.'
        : 'Your balance covers only $daysCovered ${daysCovered == 1 ? 'day' : 'days'} of milk.';
    return InfoBanner(
      icon: Icons.account_balance_wallet_outlined,
      color: AppColors.red,
      background: AppColors.redLight,
      text: '$covered Recharge so your deliveries do not stop.',
      actionLabel: onRecharge == null ? null : 'Recharge',
      onAction: onRecharge,
    );
  }
}

/// A friendly empty state with an icon, text and an optional button.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  final String? buttonLabel;
  final VoidCallback? onPressed;

  const EmptyState({super.key, required this.icon, required this.title, required this.text, this.buttonLabel, this.onPressed});

  // The icon is kept so old call sites still compile; the resting cow is the picture now.
  @override
  Widget build(BuildContext context) =>
      CowEmpty(title: title, text: text, buttonLabel: buttonLabel, onPressed: onPressed);
}

/// A section heading above a group of cards.
class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 10),
        child: Row(
          children: [
            Expanded(child: Text(text, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
            ?trailing,
          ],
        ),
      );
}

/// A rounded +/- quantity picker.
class QtyStepper extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;
  final int max;
  const QtyStepper({super.key, required this.value, required this.onChanged, this.max = 20});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.outlined(onPressed: value > 1 ? () => onChanged(value - 1) : null, icon: const Icon(Icons.remove)),
        SizedBox(width: 48, child: Text('$value', textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700))),
        IconButton.outlined(onPressed: value < max ? () => onChanged(value + 1) : null, icon: const Icon(Icons.add)),
      ],
    );
  }
}

/// A small empty message with an icon, for short lists inside a screen.
class EmptyHint extends StatelessWidget {
  final IconData icon;
  final String text;
  const EmptyHint({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.navyLight.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Icon(icon, color: AppColors.navy),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: const TextStyle(color: AppColors.muted, fontSize: 15, height: 1.35))),
        ],
      ),
    );
  }
}
