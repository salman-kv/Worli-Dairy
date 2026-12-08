import '../../../models/subscription.dart';

/// The "How often?" choices of the subscription wizard.
enum Cadence {
  everyDay('Every day', 'Delivered fresh every morning', Frequency.daily, 2, []),
  weekdays('Weekdays', 'Monday to Friday, like office days', Frequency.weekdays, 2, [1, 2, 3, 4, 5]),
  weekends('Weekends', 'Saturday and Sunday only', Frequency.weekdays, 2, [6, 7]),
  every2('Every 2 days', 'One day on, one day off', Frequency.interval, 2, []),
  every3('Every 3 days', 'One day on, two days off', Frequency.interval, 3, []),
  every4('Every 4 days', 'One day on, three days off', Frequency.interval, 4, []),
  custom('Custom plan', 'Pick your own days of the week', Frequency.weekdays, 2, []);

  final String title;
  final String hint;
  final Frequency frequency;
  final int everyDays;
  final List<int> days; // fixed weekdays; Custom uses the customer's own

  const Cadence(this.title, this.hint, this.frequency, this.everyDays, this.days);
}

/// "For how long?": a plan length and the discount it earns.
class PlanLength {
  final int days;
  final int discountPct;
  final String label;
  final bool bestValue;

  const PlanLength(this.days, this.discountPct, this.label, {this.bestValue = false});

  String get title => '$label ($days days)';

  static const options = [
    PlanLength(28, 10, '1 month'),
    PlanLength(84, 15, '3 months'),
    PlanLength(168, 20, '6 months', bestValue: true),
  ];
}

/// What a plan costs for the choices made so far.
class PlanQuote {
  final int deliveries;
  final int bottles;
  final int unitPrice; // after the plan discount
  final int total;
  final int save;

  const PlanQuote({required this.deliveries, required this.bottles, required this.unitPrice, required this.total, required this.save});
}

enum PartKind { plain, value, empty }

/// One piece of the live sentence "I'd like 1 bottle of ... every day for ...".
/// [step] is the wizard step that fills it (-1 for plain words).
class SentencePart {
  final String text;
  final PartKind kind;
  final int step;

  const SentencePart.plain(this.text)
      : kind = PartKind.plain,
        step = -1;
  const SentencePart.value(this.text, this.step) : kind = PartKind.value;
  const SentencePart.empty(this.step)
      : text = '',
        kind = PartKind.empty;
}
