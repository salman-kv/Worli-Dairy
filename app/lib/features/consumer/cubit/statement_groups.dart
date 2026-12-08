import '../../../core/ist_time.dart';
import '../../../models/money.dart';

/// Statement lines that happened on the same IST day.
class StatementGroup {
  final String day; // day id, e.g. "2026-12-07"
  final List<LedgerEntry> entries;
  const StatementGroup(this.day, this.entries);
}

/// Groups lines (newest first) under their IST day, keeping the order.
List<StatementGroup> groupByDay(List<LedgerEntry> entries) {
  final groups = <StatementGroup>[];
  for (final e in entries) {
    final day = IstTime.dayId(IstTime.dayOf(e.at));
    if (groups.isNotEmpty && groups.last.day == day) {
      groups.last.entries.add(e);
    } else {
      groups.add(StatementGroup(day, [e]));
    }
  }
  return groups;
}

/// The delivery day written inside a ledger note like "Delivery 2026-12-07", or null.
String? dayInNote(String note) => RegExp(r'\d{4}-\d{2}-\d{2}').firstMatch(note)?.group(0);
