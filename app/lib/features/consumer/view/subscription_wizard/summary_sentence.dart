import 'package:flutter/material.dart';

import '../../../../core/theme.dart';
import '../../cubit/wizard_options.dart';
import '../../cubit/wizard_state.dart';
import '../entrance.dart';

/// "I'd like 1 bottle of Milk every day for 1 month, starting Fri, 11 Dec,
/// delivered to Home." Chosen parts are bold and underlined; parts still to
/// fill are empty boxes, and the box for the current step is outlined in gold.
class SummarySentence extends StatelessWidget {
  final WizardState state;
  final double fontSize;
  const SummarySentence({super.key, required this.state, this.fontSize = 16});

  @override
  Widget build(BuildContext context) {
    return FadeSwitch(
      switchKey: '${state.sentence}|${state.step}',
      child: Text.rich(
        TextSpan(
          style: TextStyle(fontSize: fontSize, color: AppColors.muted, height: 1.5),
          children: [for (final part in state.sentenceParts) _span(part)],
        ),
      ),
    );
  }

  InlineSpan _span(SentencePart part) {
    switch (part.kind) {
      case PartKind.plain:
        return TextSpan(text: part.text);
      case PartKind.value:
        return TextSpan(
          text: part.text,
          style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink, decoration: TextDecoration.underline, decorationColor: AppColors.gold, decorationThickness: 2),
        );
      case PartKind.empty:
        final current = part.step == state.step;
        return WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Container(
            width: 56,
            height: 22,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              color: current ? AppColors.goldLight : AppColors.tile,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: current ? AppColors.gold : AppColors.line, width: current ? 1.8 : 1),
            ),
          ),
        );
    }
  }
}
