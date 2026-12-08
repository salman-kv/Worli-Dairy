import 'package:flutter_test/flutter_test.dart';
import 'package:worli_dairy/core/ist_time.dart';
import 'package:worli_dairy/core/order_rules.dart';

/// Builds a real instant from an IST wall-clock time.
DateTime ist(int y, int mo, int d, int h, int mi) =>
    IstTime.instantAt(DateTime.utc(y, mo, d), h, mi);

void main() {
  const settings = DairySettings();
  final dec9 = DateTime.utc(2026, 12, 9);
  final dec10 = DateTime.utc(2026, 12, 10);
  final dec11 = DateTime.utc(2026, 12, 11);

  group('order cutoff (8 PM IST)', () {
    test('7:59 PM: tomorrow is still editable', () {
      final now = ist(2026, 12, 8, 19, 59);
      expect(OrderRules.firstEditableDay(now, settings), dec9);
      expect(OrderRules.canEditDay(now, dec9, settings), isTrue);
    });

    test('8:05 PM: tomorrow is locked, changes apply from day after', () {
      final now = ist(2026, 12, 8, 20, 5);
      expect(OrderRules.firstEditableDay(now, settings), dec10);
      expect(OrderRules.canEditDay(now, dec9, settings), isFalse);
      expect(OrderRules.canEditDay(now, dec10, settings), isTrue);
    });

    test('exactly 8:00 PM counts as after the cutoff', () {
      final now = ist(2026, 12, 8, 20, 0);
      expect(OrderRules.firstEditableDay(now, settings), dec10);
    });

    test('uses IST, not UTC: 7 PM UTC is already 12:30 AM IST next day', () {
      final now = DateTime.utc(2026, 12, 8, 19, 0); // 00:30 IST on Dec 9
      expect(OrderRules.firstEditableDay(now, settings), dec10);
    });

    test('custom cutoff from admin settings is respected', () {
      const late = DairySettings(cutoffHour: 21);
      final now = ist(2026, 12, 8, 20, 30);
      expect(OrderRules.firstEditableDay(now, late), dec9);
    });
  });

  group('rider lockout (7 AM IST)', () {
    test('6:59 AM: rider can mark delivered', () {
      expect(OrderRules.canMarkDelivered(ist(2026, 12, 9, 6, 59), dec9, settings), isTrue);
    });

    test('7:00 AM: locked', () {
      expect(OrderRules.canMarkDelivered(ist(2026, 12, 9, 7, 0), dec9, settings), isFalse);
    });

    test('7:20 AM sync of an offline action is rejected', () {
      expect(OrderRules.canMarkDelivered(ist(2026, 12, 9, 7, 20), dec9, settings), isFalse);
    });

    test('cannot mark a stop of another day', () {
      expect(OrderRules.canMarkDelivered(ist(2026, 12, 9, 6, 0), dec10, settings), isFalse);
    });

    test('custom lockout from admin settings is respected', () {
      const later = DairySettings(lockoutHour: 8);
      expect(OrderRules.canMarkDelivered(ist(2026, 12, 9, 7, 30), dec9, later), isTrue);
    });
  });

  test('IST day id', () {
    expect(IstTime.dayId(dec11), '2026-12-11');
  });
}
