import '../../core/format.dart';
import '../../core/ist_time.dart';
import '../../core/order_rules.dart';

/// Plain-language sentences about the nightly order cutoff, so every screen
/// tells the customer the same thing.

/// Is tomorrow already packed (cutoff has passed)?
bool tomorrowLocked(DateTime now, DairySettings s) =>
    !OrderRules.canEditDay(now, IstTime.parseDay(IstTime.tomorrowId(now)), s);

/// Day id of the day after tomorrow.
String dayAfterTomorrowId(DateTime now) => IstTime.dayId(IstTime.addDays(IstTime.dayOf(now), 2));

/// The first day a change can still take effect, as a day id.
String firstEditableId(DateTime now, DairySettings s) => IstTime.dayId(OrderRules.firstEditableDay(now, s));

/// The banner on the home screen.
String cutoffMessage(DateTime now, DairySettings s) {
  final from = prettyDay(dayAfterTomorrowId(now));
  if (tomorrowLocked(now, s)) return 'Tomorrow is locked. Changes now apply from $from.';
  final at = clock(s.cutoffHour, s.cutoffMinute);
  return 'Changes for tomorrow close at $at tonight; after that they apply from $from.';
}

/// Tells the customer when a change they are about to make starts.
String appliesText(DateTime now, DairySettings s) {
  final first = firstEditableId(now, s);
  if (!tomorrowLocked(now, s)) return 'This starts tomorrow, ${prettyDay(first)}.';
  return 'Tomorrow is already packed, so this starts from ${prettyDay(first)}.';
}
