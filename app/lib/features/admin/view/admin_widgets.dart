import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../../core/theme.dart';

/// Buttons inside rows and dialogs must not stretch to full width
/// (the app theme makes buttons full width by default).
final ButtonStyle compactFilled = FilledButton.styleFrom(minimumSize: const Size(0, 46));
final ButtonStyle compactOutlined = OutlinedButton.styleFrom(minimumSize: const Size(0, 46));

/// Keeps page content in a centred column up to 1000 px wide.
class ContentColumn extends StatelessWidget {
  final Widget child;
  const ContentColumn({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1000), child: child),
      );
}

/// Page title, a short explanation, and an optional action on the right.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? action;
  const SectionHeader({super.key, required this.title, this.subtitle, this.action});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: AppColors.ink)),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(subtitle!, style: text.bodyMedium?.copyWith(color: AppColors.muted)),
                  ),
              ],
            ),
          ),
          if (action != null) Padding(padding: const EdgeInsets.only(left: 12), child: action),
        ],
      ),
    );
  }
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) => const Center(child: CircularProgressIndicator());
}

/// Friendly empty list message.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String text;
  const EmptyState({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 56, color: AppColors.muted.withValues(alpha: 0.6)),
              const SizedBox(height: 12),
              Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, color: AppColors.muted)),
            ],
          ),
        ),
      );
}

class ErrorView extends StatelessWidget {
  final String message;
  const ErrorView(this.message, {super.key});

  @override
  Widget build(BuildContext context) => EmptyState(icon: Icons.cloud_off, text: message);
}

/// A small coloured label such as "LOCKED" or "Live".
class Pill extends StatelessWidget {
  final String text;
  final Color color;
  final Color background;
  const Pill(this.text, {super.key, required this.color, required this.background});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(20)),
        child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12)),
      );
}

/// A white rounded card with standard padding.
class InfoCard extends StatelessWidget {
  final Widget child;
  final Color? color;
  const InfoCard({super.key, required this.child, this.color});

  @override
  Widget build(BuildContext context) => Card(
        color: color,
        child: Padding(padding: const EdgeInsets.all(16), child: child),
      );
}

String friendlyError(Object e) {
  if (e is ArgumentError) return '${e.message}';
  if (e is FirebaseException && e.code == 'permission-denied') {
    return 'You do not have permission to do that.';
  }
  return 'Something went wrong. Check your connection and try again.';
}

/// Runs [action], shows [success] in a SnackBar, or a clear error message.
/// Returns true if it worked.
Future<bool> guarded(BuildContext context, Future<void> Function() action, {String? success}) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await action();
    if (success != null) messenger.showSnackBar(SnackBar(content: Text(success)));
    return true;
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(friendlyError(e)), backgroundColor: AppColors.red));
    return false;
  }
}
