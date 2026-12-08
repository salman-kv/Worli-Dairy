import 'package:flutter/material.dart';

import 'rider_style.dart';

/// A friendly centred message with a big icon, for empty and error screens.
class EmptyMessage extends StatelessWidget {
  final IconData icon;
  final String text;
  final String? subtitle;
  const EmptyMessage({super.key, required this.icon, required this.text, this.subtitle});

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, shape: BoxShape.circle),
              child: Icon(icon, size: 56, color: RiderColors.warn),
            ),
            const SizedBox(height: 18),
            Text(text, textAlign: TextAlign.center, style: RiderText.title),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(subtitle!, textAlign: TextAlign.center, style: RiderText.small.copyWith(color: RiderColors.calm)),
            ],
          ]),
        ),
      );
}
