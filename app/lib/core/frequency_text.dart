import '../models/subscription.dart';

const _dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// "every day", "every 3 days", "weekdays", "weekends" or "Mon, Wed, Fri".
/// Lower case so it fits inside a sentence; see [capitalised] for a title.
String frequencyLabel(Subscription s) => switch (s.frequency) {
      Frequency.daily => 'every day',
      Frequency.alternate => 'every 2 days',
      Frequency.interval => 'every ${s.everyDays} days',
      Frequency.weekdays => weekdaysLabel(s.weekdays),
    };

/// Names a set of weekdays (1 = Monday ... 7 = Sunday).
String weekdaysLabel(List<int> days) {
  final sorted = ({...days}.toList()..sort());
  return switch (sorted.join(',')) {
    '1,2,3,4,5,6,7' => 'every day',
    '1,2,3,4,5' => 'weekdays',
    '6,7' => 'weekends',
    _ => sorted.map((d) => _dayNames[d - 1]).join(', '),
  };
}

String capitalised(String text) => text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
