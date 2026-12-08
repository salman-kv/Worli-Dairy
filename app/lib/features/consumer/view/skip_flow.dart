import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/ist_time.dart';
import '../../../core/order_rules.dart';
import '../cutoff_text.dart';
import 'common.dart';

/// "Skip tomorrow". Before the cutoff it skips tomorrow. After the cutoff the
/// dairy has already packed tomorrow's order, so we explain that and offer to
/// skip the day after tomorrow instead.
///
/// [skip] does the real work for one day id and returns an error message or null.
Future<void> skipTomorrowFlow(
  BuildContext context, {
  required DateTime now,
  required DairySettings settings,
  required Future<String?> Function(String day) skip,
}) async {
  var day = IstTime.tomorrowId(now);

  if (tomorrowLocked(now, settings)) {
    final next = dayAfterTomorrowId(now);
    final at = clock(settings.cutoffHour, settings.cutoffMinute);
    final skipNext = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tomorrow is already packed'),
        content: Text(
          'Orders close at $at, and the dairy has already packed tomorrow\'s delivery, '
          'so ${prettyDay(day)} cannot be skipped now.\n\n'
          'Would you like to skip ${prettyDay(next)} instead?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep my delivery')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            child: Text('Skip ${prettyDay(next)}'),
          ),
        ],
      ),
    );
    if (skipNext != true) return;
    day = next;
  }

  final error = await skip(day);
  if (!context.mounted) return;
  showMsg(context, error ?? '${prettyDay(day)} is skipped. You can undo this on the Plans tab.');
}
