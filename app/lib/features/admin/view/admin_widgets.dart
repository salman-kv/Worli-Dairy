import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../../core/motion.dart';
import '../../../core/theme.dart';
import 'admin_loading.dart';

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

/// Dark amber used for "open" and warning text on cream backgrounds.
const warnInk = Color(0xFF8A6100);

/// Page title (24, semi-bold), a muted explanation, and an optional action.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? action;
  const SectionHeader({super.key, required this.title, this.subtitle, this.action});

  @override
  Widget build(BuildContext context) {
    final texts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: AppColors.ink)),
        if (subtitle != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(subtitle!, style: const TextStyle(fontSize: 15, height: 1.35, color: AppColors.muted)),
          ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 18, top: 4),
      child: LayoutBuilder(builder: (context, c) {
        if (action == null) return texts;
        // On a phone the action sits under the text instead of squeezing it.
        if (c.maxWidth < 520) {
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [texts, const SizedBox(height: 12), action!]);
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [Expanded(child: texts), Padding(padding: const EdgeInsets.only(left: 12), child: action)],
        );
      }),
    );
  }
}

/// A smaller heading placed above a group of cards.
class SubHeading extends StatelessWidget {
  final String text;
  const SubHeading(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 12),
        child: Text(text, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.ink)),
      );
}

/// Shown while a page loads: shimmering grey shapes that hint at the layout.
class LoadingView extends StatelessWidget {
  final AdminLayout layout;
  const LoadingView({super.key, this.layout = AdminLayout.list});

  @override
  Widget build(BuildContext context) => AdminSkeleton(layout: layout);
}

/// Soft navy tint shown when the mouse is over a tappable card (web).
final Color hoverTint = AppColors.navy.withValues(alpha: 0.05);

/// Friendly empty list message, with an optional hint about what to do next.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String text;
  final String? hint;
  const EmptyState({super.key, required this.icon, required this.text, this.hint});

  @override
  Widget build(BuildContext context) => Center(
        child: FadeSlideIn(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: const BoxDecoration(color: AppColors.navyLight, shape: BoxShape.circle),
                  child: Icon(icon, size: 40, color: AppColors.navy.withValues(alpha: 0.7)),
                ),
                const SizedBox(height: 14),
                Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, height: 1.4, color: AppColors.muted)),
                if (hint != null) ...[
                  const SizedBox(height: 6),
                  Text(hint!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, height: 1.4, color: AppColors.muted)),
                ],
              ],
            ),
          ),
        ),
      );
}

/// A page that could not load: a cloud icon and the reason.
class ErrorView extends StatelessWidget {
  final String message;
  const ErrorView(this.message, {super.key});

  @override
  Widget build(BuildContext context) => EmptyState(icon: Icons.cloud_off, text: message);
}

/// A small coloured status chip such as "LOCKED" or "Live".
/// Ready-made looks: [Pill.good] (live), [Pill.off], [Pill.bad], [Pill.warn], [Pill.info].
class Pill extends StatelessWidget {
  final String text;
  final Color color;
  final Color background;
  const Pill(this.text, {super.key, required this.color, required this.background});
  const Pill.good(this.text, {super.key}) : color = AppColors.success, background = AppColors.successLight;
  const Pill.off(this.text, {super.key}) : color = AppColors.muted, background = AppColors.tile;
  const Pill.bad(this.text, {super.key}) : color = AppColors.red, background = AppColors.redLight;
  const Pill.warn(this.text, {super.key}) : color = warnInk, background = AppColors.goldLight;
  const Pill.info(this.text, {super.key}) : color = AppColors.navy, background = AppColors.navyLight;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(20)),
        child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12.5)),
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
        child: Padding(padding: const EdgeInsets.all(18), child: child),
      );
}

/// A round pale-navy circle holding an icon (used on cards and list rows).
class IconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color background;
  const IconBadge(this.icon, {super.key, this.color = AppColors.navy, this.background = AppColors.navyLight});

  @override
  Widget build(BuildContext context) => Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: background, shape: BoxShape.circle),
        child: Icon(icon, size: 22, color: color),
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
